import AppKit
import ApplicationServices

/// AX-backed actions on other apps' windows. Every AX failure degrades gracefully:
/// worst case we just activate the owning app. An app parked as unresponsive
/// (`AXCooldowns`) is not messaged at all, and one that stops answering here
/// is parked for the refresh loop too.
@MainActor
enum WindowActions {
    private static var cooldowns: AXCooldowns { .shared }

    /// The AX element for a tracked window; nil when the app is parked, does
    /// not answer, or no longer lists the window.
    private static func axWindow(for window: TrackedWindow) -> AXUIElement? {
        guard cooldowns.allows(pid: window.pid) else { return nil }
        let result = AXUIElement.application(pid: window.pid).windowElementsResult()
        cooldowns.note(result.error, pid: window.pid)
        return result.value?.first { $0.windowID == window.id }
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
    /// list, still marked focused, for the whole minimize animation — so the
    /// decision is made on the window's live minimized flag. Otherwise a
    /// second click soon after the first would minimize the already
    /// minimized window again and appear to do nothing.
    static func toggle(_ window: TrackedWindow) {
        guard let ax = axWindow(for: window) else {
            activateApp(window)
            return
        }
        guard let minimized = liveMinimized(ax, window) else {
            activateApp(window)
            return
        }
        if minimized || !window.isFocused {
            focus(ax, window, minimized: minimized)
        } else {
            timedOut(ax.set(kAXMinimizedAttribute, to: kCFBooleanTrue), window)
        }
    }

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

    private static func focus(_ ax: AXUIElement, _ window: TrackedWindow, minimized: Bool) {
        if minimized,
           timedOut(ax.set(kAXMinimizedAttribute, to: kCFBooleanFalse), window) {
            activateApp(window)
            return
        }
        // Raise alone leaves the app's main/focused window unchanged, and
        // activating an app that is already frontmost does nothing, so a
        // window restored from the Dock would never read as focused and the
        // next click would focus it again instead of minimizing it.
        if timedOut(ax.set(kAXMainAttribute, to: kCFBooleanTrue), window) {
            activateApp(window)
            return
        }
        timedOut(ax.perform(kAXRaiseAction), window)
        activateApp(window)
    }

    static func minimize(_ window: TrackedWindow) {
        guard let ax = axWindow(for: window) else { return }
        timedOut(ax.set(kAXMinimizedAttribute, to: kCFBooleanTrue), window)
    }

    /// Live minimized flag for callers outside this file; false when it
    /// cannot be read.
    static func isMinimizedNow(_ window: TrackedWindow) -> Bool {
        guard let ax = axWindow(for: window) else { return false }
        return liveMinimized(ax, window) ?? false
    }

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
