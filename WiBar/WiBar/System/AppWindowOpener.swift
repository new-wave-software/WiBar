import AppKit
import ApplicationServices

/// Ensures a pin click ends with a window of the app on the clicked screen.
/// Not running → launch; running → press the app's plain-⌘N menu item via AX;
/// the resulting window is moved onto the screen when it opens elsewhere.
/// Every failure degrades one step: new window → move an existing window
/// here → plain activation (the old behavior). An app parked as unresponsive
/// (`AXCooldowns`) skips straight to activation, and one that stops answering
/// here is parked for the refresh loop too.
@MainActor
enum AppWindowOpener {
    private static var cooldowns: AXCooldowns { .shared }

    /// Window IDs an in-flight request has taken. Two clicks on the same pin
    /// capture the same "windows before" baseline, so without a claim they
    /// would both adopt the first window that appears and the second new
    /// window would stay wherever the app put it.
    private static var claimed: Set<UInt32> = []

    static func openWindow(for pin: TaskbarPin, on screen: NSScreen) {
        guard let app = NSRunningApplication
            .runningApplications(withBundleIdentifier: pin.bundleID)
            .first(where: { !$0.isTerminated }) else {
            launch(pin, on: screen)
            return
        }
        let pid = app.processIdentifier
        let ax = AXUIElement.application(pid: pid)
        guard cooldowns.allows(pid: pid), let before = windowIDs(of: ax, pid: pid).map(Set.init) else {
            app.activate()
            return
        }
        // NSScreen is not Sendable and the display may be unplugged while we
        // wait, so carry the display ID and re-resolve at placement time.
        let targetID = screen.displayID
        app.activate()
        let pressed = pressNewWindowMenuItem(ax, pid: pid)
        Task {
            // No ⌘N item → zero timeout skips straight to the fallback.
            let newID = await watchForNewWindow(ax, pid: pid, before: before,
                                                timeout: pressed ? .seconds(3) : .zero)
            defer { if let newID { claimed.remove(newID) } }
            // The display may have been unplugged during the wait; with no
            // screen to place onto, degrade to plain activation.
            guard let screen = NSScreen.screens
                .first(where: { $0.displayID == targetID }) else {
                app.activate()
                return
            }
            finish(app: app, ax: ax, newID: newID, screen: screen)
        }
    }

    /// Puts a window of the pinned app on the screen with this display id.
    /// With the screen gone (unplugged mid-click), degrade to the plain
    /// launch/activate the button used to do.
    static func openWindow(for pin: TaskbarPin, onScreenID screenID: UInt32) {
        guard let screen = NSScreen.screens.first(where: { $0.displayID == screenID }) else {
            NSWorkspace.shared.openApplication(
                at: URL(fileURLWithPath: pin.path),
                configuration: NSWorkspace.OpenConfiguration())
            return
        }
        openWindow(for: pin, on: screen)
    }

    /// Cold launch: window placement is all that's left to guarantee. A launch
    /// failure or a windowless app degrades to doing nothing (old behavior).
    private static func launch(_ pin: TaskbarPin, on screen: NSScreen) {
        // The completion runs off the main actor; NSScreen is not Sendable,
        // so carry the display ID across and re-resolve (the screen may also
        // have been unplugged while the app was launching).
        let targetID = screen.displayID
        NSWorkspace.shared.openApplication(
            at: URL(fileURLWithPath: pin.path),
            configuration: NSWorkspace.OpenConfiguration()) { app, _ in
            guard let pid = app?.processIdentifier else { return }
            Task { @MainActor in
                let ax = AXUIElement.application(pid: pid)
                guard let id = await watchForNewWindow(ax, pid: pid, before: [],
                                                       timeout: .seconds(10))
                else { return }
                defer { claimed.remove(id) }
                // The screen resolved before the wait may be gone by now.
                guard let screen = NSScreen.screens
                    .first(where: { $0.displayID == targetID }),
                      let window = windowElement(id, of: ax, pid: pid)
                else { return }
                moveIfNeeded(window, pid: pid, to: screen)
            }
        }
    }

    /// The app's current window IDs in AX order, or nil when it does not answer.
    private static func windowIDs(of app: AXUIElement, pid: pid_t) -> [UInt32]? {
        let result = app.windowElementsResult()
        cooldowns.note(result.error, pid: pid)
        return result.value?.compactMap(\.windowID)
    }

    /// The window element with this ID, or nil when the app is parked, does
    /// not answer, or no longer lists it.
    private static func windowElement(_ id: UInt32, of app: AXUIElement,
                                      pid: pid_t) -> AXUIElement? {
        guard cooldowns.allows(pid: pid) else { return nil }
        let result = app.windowElementsResult()
        cooldowns.note(result.error, pid: pid)
        return result.value?.first { $0.windowID == id }
    }

    /// Presses the first enabled menu item whose key equivalent is plain ⌘N.
    /// Matching by shortcut, not title, is localization-independent. The menu
    /// walk is many small requests, so it stops at the first timeout.
    private static func pressNewWindowMenuItem(_ app: AXUIElement, pid: pid_t) -> Bool {
        var reader = AXReader()
        defer { cooldowns.note(reader.outcome, pid: pid) }
        guard let menuBar: AXUIElement = reader.value(kAXMenuBarAttribute, of: app) else { return false }
        let barItems: [AXUIElement] = reader.value(kAXChildrenAttribute, of: menuBar) ?? []
        for barItem in barItems {
            let menus: [AXUIElement] = reader.value(kAXChildrenAttribute, of: barItem) ?? []
            for menu in menus {
                let items: [AXUIElement] = reader.value(kAXChildrenAttribute, of: menu) ?? []
                for item in items {
                    guard let cmdChar: String = reader.value(kAXMenuItemCmdCharAttribute, of: item),
                          cmdChar == "N",
                          let modifiers: Int = reader.value(kAXMenuItemCmdModifiersAttribute, of: item),
                          modifiers == 0,
                          let enabled: Bool = reader.value(kAXEnabledAttribute, of: item),
                          enabled else { continue }
                    let pressed = item.perform(kAXPressAction)
                    cooldowns.note(pressed, pid: pid)
                    return pressed == .success
                }
            }
        }
        return false
    }

    /// Polls the app's AX windows every 100 ms for an ID absent from `before`
    /// and not already claimed by another in-flight request. A match is claimed
    /// here; the caller releases it when the request finishes. A poll that
    /// times out parks the app, and polling resumes only once the cooldown
    /// has passed — a launching app may answer later, but asking a hung one
    /// ten times a second would stall the main actor for most of the wait.
    private static func watchForNewWindow(_ app: AXUIElement, pid: pid_t, before: Set<UInt32>,
                                          timeout: Duration) async -> UInt32? {
        let deadline = ContinuousClock.now + timeout
        while ContinuousClock.now < deadline {
            if cooldowns.allows(pid: pid),
               let after = windowIDs(of: app, pid: pid),
               let id = PinLaunch.newWindowID(before: before, after: after, claimed: claimed) {
                claimed.insert(id)
                return id
            }
            try? await Task.sleep(for: .milliseconds(100))
        }
        return nil
    }

    private static func finish(app: NSRunningApplication, ax: AXUIElement,
                               newID: UInt32?, screen: NSScreen) {
        let pid = app.processIdentifier
        if let newID, let window = windowElement(newID, of: ax, pid: pid) {
            moveIfNeeded(window, pid: pid, to: screen)
            return
        }
        // Fallback: bring an existing window here instead — unless the app is
        // (now) parked, in which case activation is all that is left.
        guard cooldowns.allows(pid: pid) else {
            app.activate()
            return
        }
        var reader = AXReader()
        let focused: AXUIElement? = reader.value(kAXFocusedWindowAttribute, of: ax)
        let window = focused ?? (reader.timedOut ? nil : windowElement(of: ax, pid: pid))
        cooldowns.note(reader.outcome, pid: pid)
        guard let window else {
            app.activate()
            return
        }
        if cooldowns.note(window.set(kAXMinimizedAttribute, to: kCFBooleanFalse), pid: pid) {
            app.activate()
            return
        }
        moveIfNeeded(window, pid: pid, to: screen)
        if cooldowns.allows(pid: pid) {
            cooldowns.note(window.perform(kAXRaiseAction), pid: pid)
        }
        app.activate()
    }

    /// Any window of the app, or nil when it has none or does not answer.
    private static func windowElement(of app: AXUIElement, pid: pid_t) -> AXUIElement? {
        let result = app.windowElementsResult()
        cooldowns.note(result.error, pid: pid)
        return result.value?.first
    }

    /// Moves `window` onto `screen` (centered in its visible frame, size kept)
    /// unless its top-left corner already attributes it to that screen.
    private static func moveIfNeeded(_ window: AXUIElement, pid: pid_t, to screen: NSScreen) {
        var reader = AXReader()
        defer { cooldowns.note(reader.outcome, pid: pid) }
        guard let primaryHeight = NSScreen.screens.first?.frame.height,
              let targetID = screen.displayID,
              let position = reader.point(kAXPositionAttribute, of: window),
              let size = reader.size(kAXSizeAttribute, of: window) else { return }
        let cocoaFrame = CGRect(origin: position, size: size)
            .flippedToCocoa(primaryScreenHeight: primaryHeight)
        guard cocoaFrame.isUsableWindowFrame else { return }
        let screens = NSScreen.screens.compactMap { s in
            s.displayID.map { ScreenInfo(id: $0, frame: s.frame) }
        }
        guard WindowMerge.screenID(for: cocoaFrame, screens: screens) != targetID else { return }
        let target = PinLaunch.placement(size: cocoaFrame.size, in: screen.visibleFrame)
        // The flip is its own inverse: the same helper converts Cocoa back to
        // AX top-left coordinates.
        let origin = target.flippedToCocoa(primaryScreenHeight: primaryHeight).origin
        cooldowns.note(window.set(kAXPositionAttribute, to: origin), pid: pid)
    }
}
