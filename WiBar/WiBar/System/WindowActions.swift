import AppKit
import ApplicationServices

/// AX-backed actions on other apps' windows. Every AX failure degrades gracefully:
/// worst case we just activate the owning app. An app parked as unresponsive
/// (`AXCooldowns`) is not messaged at all, and one that stops answering here
/// is parked for the refresh loop too.
@MainActor
enum WindowActions {
    private static var cooldowns: AXCooldowns { .shared }

    /// Where `minimize` looks up what lies under a window; set at startup.
    static weak var tracker: WindowTracker?
    static weak var source: SystemWindowSource?

    /// A minimized window may still be reachable through its original
    /// element even when the app no longer lists it in AXWindows.
    private static func axWindow(for window: TrackedWindow) -> AXUIElement? {
        guard cooldowns.allows(pid: window.pid) else { return nil }
        let result = AXUIElement.application(pid: window.pid).windowElementsResult()
        guard !cooldowns.note(result.error, pid: window.pid) else { return nil }
        var reader = AXReader()
        if let match = result.value?.first(where: { reader.windowID(of: $0) == window.id }) {
            return match
        }
        guard !cooldowns.note(reader.outcome, pid: window.pid), window.isMinimized else { return nil }
        return source?.cachedElement(for: window)
    }

    /// Reports one request's outcome; true when the app timed out, in which
    /// case any follow-up request would block for another full timeout.
    @discardableResult
    private static func timedOut(_ error: AXError, _ window: TrackedWindow) -> Bool {
        cooldowns.note(error, pid: window.pid)
    }

    private static func activateApp(_ window: TrackedWindow) {
        guard let app = NSRunningApplication(processIdentifier: window.pid) else { return }
        if app.isHidden { app.unhide() }
        app.activate()
    }

    /// A plain click on a window's tab: minimizes the window that has focus,
    /// brings any other one forward.
    ///
    /// The tracked state lags the real one — a window stays in the on-screen
    /// list, still marked focused, for the whole minimize animation, and one
    /// that was just restored is not marked focused until the next refresh —
    /// so the decision is made on the window's live minimized flag and live
    /// focus. Otherwise a second click soon after the first would repeat
    /// what the first one did and appear to do nothing.
    static func toggle(_ window: TrackedWindow) {
        afterAnimations(of: [window]) { toggleNow(window) }
    }

    private static func toggleNow(_ window: TrackedWindow) {
        guard let ax = axWindow(for: window),
              let minimized = liveMinimized(ax, window) else {
            activateApp(window)
            return
        }
        if minimized {
            focus(ax, window, minimized: true)
            return
        }
        guard let focused = liveFocused(ax, window) else {
            activateApp(window)
            return
        }
        if focused {
            minimize([window], focusedID: window.id)
        } else {
            focus(ax, window, minimized: false)
        }
    }

    /// Runs a click's action now — or, while an app of one of `windows` is
    /// still playing a minimize or restore the taskbar started and cannot
    /// answer, as soon as that is over, so a quick second click is carried
    /// out rather than lost. Only the latest click is kept.
    static func afterAnimations(of windows: [TrackedWindow],
                                _ action: @escaping @MainActor () -> Void) {
        deferredClick?.cancel()
        deferredClick = nil
        let pids = Set(windows.map(\.pid))
        let handOff = pendingMinimize.flatMap { $0.pids.isDisjoint(with: pids) ? nil : $0.task }
        guard handOff != nil || animationRemaining(in: pids) != nil else {
            action()
            return
        }
        deferredClick = Task { @MainActor in
            // A minimize that is still handing the focus over has not sent
            // its windows away yet: a click acting now would find them on
            // screen and focus one, only for it to be minimized a moment
            // later. Wait for the minimize to start, then for its animation.
            await handOff?.value
            if let wait = animationRemaining(in: pids) {
                // A beat longer than the pause: the restored window is made
                // main when the pause ends, and the click must see that.
                try? await Task.sleep(for: .seconds(wait) + deferredClickSettle)
            }
            guard !Task.isCancelled else { return }
            deferredClick = nil
            action()
        }
    }

    private static func animationRemaining(in pids: Set<pid_t>) -> TimeInterval? {
        pids.compactMap { cooldowns.animationRemaining(pid: $0) }.max()
    }

    private static var deferredClick: Task<Void, Never>?
    private static let deferredClickSettle = Duration.milliseconds(50)

    /// The minimize that is between handing the focus over and sending its
    /// windows away (see `minimize`), with the apps those windows belong to.
    private static var pendingMinimize: (id: Int, pids: Set<pid_t>, task: Task<Void, Never>)?
    private static var minimizeCount = 0

    static func focus(_ window: TrackedWindow) {
        guard let ax = axWindow(for: window),
              let minimized = liveMinimized(ax, window) else {
            activateApp(window)
            return
        }
        focus(ax, window, minimized: minimized)
    }

    /// Whether the window is minimized right now, falling back to the tracked
    /// state when the app does not expose the attribute; nil when the app
    /// timed out and must not be messaged again.
    private static func liveMinimized(_ ax: AXUIElement, _ window: TrackedWindow) -> Bool? {
        let live: AXResult<Bool> = ax.read(kAXMinimizedAttribute)
        if timedOut(live.error, window) { return nil }
        return live.value ?? window.isMinimized
    }

    /// Whether the window has focus right now: its app is frontmost and
    /// names it as its focused window. Nil when the app timed out and must
    /// not be messaged again.
    private static func liveFocused(_ ax: AXUIElement, _ window: TrackedWindow) -> Bool? {
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == window.pid else {
            return false
        }
        let focused: AXResult<AXUIElement> = AXUIElement.application(pid: window.pid)
            .read(kAXFocusedWindowAttribute)
        if timedOut(focused.error, window) { return nil }
        return focused.value.map { CFEqual($0, ax) } ?? false
    }

    /// True when the window is on screen and has focus right now, for
    /// callers outside this file; false when that cannot be read.
    static func hasFocusNow(_ window: TrackedWindow) -> Bool {
        guard let ax = axWindow(for: window), liveMinimized(ax, window) == false else { return false }
        return liveFocused(ax, window) ?? false
    }

    private static func focus(_ ax: AXUIElement, _ window: TrackedWindow, minimized: Bool) {
        if minimized {
            let restored = ax.set(kAXMinimizedAttribute, to: kCFBooleanFalse)
            if timedOut(restored, window) {
                activateApp(window)
                return
            }
            if restored == .success {
                // The app answers nothing while the window animates out of
                // the Dock, and a request to make the window main sent
                // before the animation is accepted and then forgotten: the
                // window would come back on top without its app's focus, and
                // the next click would focus it instead of minimizing it.
                // So the app is left alone for the animation and the window
                // is made main once it is over. The restore itself already
                // puts the window in front.
                let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
                switch RestoreActivation.timing(restoring: window, frontPID: front,
                                                windows: tracker?.windows ?? []) {
                case .now:
                    activateApp(window)
                    animationStarted(in: [window.pid]) { settleRestored(window) }
                case .afterAnimation:
                    // Activated now, a background app would bring its
                    // current main window forward too — another one, over
                    // what the user was looking at.
                    animationStarted(in: [window.pid]) { focusRestored(window, ifFrontIsStill: front) }
                }
                return
            }
        }
        // Raise alone leaves the app's main/focused window unchanged, and
        // activating an app that is already frontmost does nothing, so the
        // window would never read as focused and the next click would focus
        // it again instead of minimizing it.
        if timedOut(ax.set(kAXMainAttribute, to: kCFBooleanTrue), window) {
            activateApp(window)
            return
        }
        timedOut(ax.perform(kAXRaiseAction), window)
        activateApp(window)
    }

    /// After a restore animation: makes the window its app's main window
    /// unless it already is, or the user has moved on to another app.
    private static func settleRestored(_ window: TrackedWindow) {
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier == window.pid,
              let ax = axWindow(for: window) else { return }
        let main: AXResult<Bool> = ax.read(kAXMainAttribute)
        if timedOut(main.error, window) || main.value == true { return }
        timedOut(ax.set(kAXMainAttribute, to: kCFBooleanTrue), window)
    }

    /// After the restore animation of a background app's window: focuses it
    /// the way a click on a window on screen does, main window first and
    /// the app after — unless the user has gone on to yet another app.
    private static func focusRestored(_ window: TrackedWindow, ifFrontIsStill front: pid_t?) {
        let frontNow = NSWorkspace.shared.frontmostApplication?.processIdentifier
        guard frontNow == front || frontNow == window.pid else { return }
        guard let ax = axWindow(for: window) else {
            activateApp(window)
            return
        }
        focus(ax, window, minimized: false)
    }

    /// The apps in `pids` were just told to minimize or restore a window.
    /// They answer nothing until the animation ends, so they are skipped
    /// until then rather than left to time out (which would stall the bars
    /// and park the app); after that `settle` runs and the bars catch up.
    private static func animationStarted(in pids: Set<pid_t>,
                                         then settle: @escaping @MainActor () -> Void = {}) {
        guard !pids.isEmpty else { return }
        pids.forEach { cooldowns.noteAnimating(pid: $0) }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(AXBackoff.animationPause))
            settle()
            refreshBars?()
        }
    }

    /// Refreshes the tracker and everything derived from it; set at startup.
    static var refreshBars: (@MainActor () -> Void)?

    static func minimize(_ window: TrackedWindow) {
        minimize([window])
    }

    /// Minimizes `windows` together. When one of them has focus, focus goes
    /// to the window underneath (`MinimizeSuccessor`) first. `focusedID`
    /// names the window known to have focus right now, overriding the
    /// tracked flags, which lag.
    ///
    /// An app that is active when its key window is minimized raises another
    /// of its own windows once the animation ends, over whatever app was
    /// really next in line. It settles that the moment the minimize is
    /// requested, so activating the other app afterwards is too late: the
    /// successor is focused first, and the minimize waits until the app has
    /// lost its active state.
    static func minimize(_ windows: [TrackedWindow], focusedID: UInt32? = nil) {
        var windows = windows
        if let focusedID {
            for index in windows.indices {
                windows[index].isFocused = windows[index].id == focusedID
            }
        }
        guard let leaving = windows.first(where: \.isFocused),
              let tracker,
              let successor = MinimizeSuccessor.window(after: windows,
                                                       stackingOrder: tracker.stackingOrder,
                                                       windows: tracker.windows)
        else {
            setMinimized(windows)
            return
        }
        focus(successor)
        minimizeCount += 1
        let id = minimizeCount
        let task = Task { @MainActor [windows] in
            await waitUntilInactive(pid: leaving.pid)
            setMinimized(windows)
            if pendingMinimize?.id == id { pendingMinimize = nil }
        }
        // Clicks on these apps' tabs wait for the windows to go
        // (`afterAnimations`) rather than act on a window that is about to.
        pendingMinimize = (id, Set(windows.map(\.pid)), task)
    }

    /// Every window is looked up before the first one is told to go: an app
    /// stops answering as soon as one of its windows starts to animate.
    private static func setMinimized(_ windows: [TrackedWindow]) {
        let targets = windows.compactMap { window in axWindow(for: window).map { (window, $0) } }
        var animating: Set<pid_t> = []
        for (window, ax) in targets where cooldowns.allows(pid: window.pid) {
            let error = ax.set(kAXMinimizedAttribute, to: kCFBooleanTrue)
            if !timedOut(error, window), error == .success { animating.insert(window.pid) }
        }
        animationStarted(in: animating)
    }

    /// Returns once the app is no longer the active one, plus a beat for the
    /// app itself to process the change; gives up after `handOffTimeout` so a
    /// refused activation still ends in a minimized window.
    private static func waitUntilInactive(pid: pid_t) async {
        let deadline = ContinuousClock.now + handOffTimeout
        while ContinuousClock.now < deadline,
              NSRunningApplication(processIdentifier: pid)?.isActive == true {
            try? await Task.sleep(for: .milliseconds(10))
        }
        try? await Task.sleep(for: handOffSettle)
    }

    private static let handOffTimeout = Duration.milliseconds(300)
    private static let handOffSettle = Duration.milliseconds(30)

    static func close(_ window: TrackedWindow) {
        guard let ax = axWindow(for: window) else { return }
        let button: AXResult<AXUIElement> = ax.read(kAXCloseButtonAttribute)
        timedOut(button.error, window)
        guard let closeButton = button.value else { return }
        timedOut(closeButton.perform(kAXPressAction), window)
    }

    static func quitApp(_ window: TrackedWindow) {
        quitApp(pid: window.pid)
    }

    static func quitApp(pid: pid_t) {
        NSRunningApplication(processIdentifier: pid)?.terminate()
    }

    /// Moves the window to another display, keeping its relative position and
    /// proportional size. Focus is left untouched; the bars pick the window up
    /// on the next refresh. A tracked frame that could not be read (stored as
    /// `.null`) is refreshed from AX first, and the move is abandoned rather
    /// than sending a zero-sized frame to the app.
    static func move(_ window: TrackedWindow, to screen: NSScreen) {
        guard let targetID = screen.displayID, targetID != window.screenID,
              let sourceScreen = NSScreen.screens.first(where: { $0.displayID == window.screenID })
        else { return }
        let source = ScreenInfo(id: window.screenID, frame: sourceScreen.frame,
                                visibleFrame: sourceScreen.visibleFrame)
        let target = ScreenInfo(id: targetID, frame: screen.frame,
                                visibleFrame: screen.visibleFrame)
        let current = window.frame.isUsableWindowFrame ? window.frame : liveFrame(of: window)
        guard let current,
              let frame = WindowMove.movedFrame(for: current, from: source, to: target)
        else { return }
        setFrame(window, to: frame)
    }

    /// The window's frame as AX reports it right now, in Cocoa coordinates;
    /// nil when it cannot be read or is not a usable window frame.
    static func liveFrame(of window: TrackedWindow) -> CGRect? {
        guard let ax = axWindow(for: window),
              let primaryHeight = NSScreen.screens.first?.frame.height
        else { return nil }
        return liveFrame(of: ax, window, primaryHeight: primaryHeight)
    }

    private static func liveFrame(of ax: AXUIElement, _ window: TrackedWindow,
                                  primaryHeight: CGFloat) -> CGRect? {
        let position = ax.readPoint(kAXPositionAttribute)
        guard !timedOut(position.error, window), let origin = position.value else { return nil }
        let size = ax.readSize(kAXSizeAttribute)
        timedOut(size.error, window)
        guard let size = size.value else { return nil }
        let frame = CGRect(origin: origin, size: size)
            .flippedToCocoa(primaryScreenHeight: primaryHeight)
        return frame.isUsableWindowFrame ? frame : nil
    }

    /// Outcome of `setFrame`. `unreachable` means the app never saw the
    /// write (parked, timed out, or not listing the window), as opposed to
    /// `refused`, where it answered and declined.
    enum FrameWrite {
        case applied, refused, unreachable
    }

    /// Moves/resizes a window via AX. `frame` is Cocoa coordinates; AX wants
    /// a top-left origin, so flip at this boundary (the flip is its own
    /// inverse).
    ///
    /// The two writes are separate AX messages and an app may accept one and
    /// refuse the other, so a move that lands without its resize is undone:
    /// a window left at the destination with the wrong size is worse than one
    /// that did not move at all.
    @discardableResult
    static func setFrame(_ window: TrackedWindow, to frame: CGRect) -> FrameWrite {
        guard frame.isUsableWindowFrame,
              let primaryHeight = NSScreen.screens.first?.frame.height else { return .refused }
        guard let ax = axWindow(for: window) else { return .unreachable }
        let previous = liveFrame(of: ax, window, primaryHeight: primaryHeight)
        let result = write(frame, to: ax, window, primaryHeight: primaryHeight)
        if result.timedOut { return .unreachable }
        if result.position && result.size { return .applied }
        if result.position, let previous {
            _ = write(previous, to: ax, window, primaryHeight: primaryHeight)
        }
        return .refused
    }

    /// Both writes, unless the first one times out: an app that has stopped
    /// answering gets no second message.
    private static func write(_ frame: CGRect, to ax: AXUIElement, _ window: TrackedWindow,
                              primaryHeight: CGFloat) -> (position: Bool, size: Bool, timedOut: Bool) {
        let axFrame = frame.flippedToCocoa(primaryScreenHeight: primaryHeight)
        let position = ax.set(kAXPositionAttribute, to: axFrame.origin)
        if timedOut(position, window) { return (false, false, true) }
        let size = ax.set(kAXSizeAttribute, to: axFrame.size)
        timedOut(size, window)
        return (position == .success, size == .success, false)
    }
}
