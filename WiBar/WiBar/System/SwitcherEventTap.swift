import CoreGraphics
import Foundation
import os

/// Active keyboard event tap for the window switcher and the tiling
/// shortcuts. Runs on its own thread so AX work on the main thread never
/// delays typing; it only consults a `SwitcherKeyMachine` and a
/// `TileKeyMachine` under a lock and forwards actions to the main thread.
/// An active tap needs only the Accessibility permission.
nonisolated final class SwitcherEventTap: @unchecked Sendable {
    private struct State {
        var machine: SwitcherKeyMachine
        /// Off: the switcher machine only serves shortcut recording.
        var switcherEnabled = true
        var tiles = TileKeyMachine()
        var lastHeartbeat: TimeInterval = 0
        var hasEntries = false
    }

    /// The main thread counts as hung once its heartbeat is this stale; the
    /// shortcut then goes to the system instead of a switcher that can't answer.
    private static let heartbeatTimeout: TimeInterval = 0.5

    private let state = OSAllocatedUnfairLock(initialState: State(machine: SwitcherKeyMachine(hotkey: SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command]))))
    private let onAction: @MainActor @Sendable (SwitcherAction) -> Void
    private let onTileAction: @MainActor @Sendable (TileKeyAction) -> Void
    /// The tap's port. Locked because the tap thread re-enables it while
    /// stop() on the main thread may be invalidating it.
    private let port = OSAllocatedUnfairLock<CFMachPort?>(uncheckedState: nil)
    // Set by the tap thread before start() returns; cleared in stop().
    private var runLoop: CFRunLoop?

    init(onAction: @escaping @MainActor @Sendable (SwitcherAction) -> Void,
         onTileAction: @escaping @MainActor @Sendable (TileKeyAction) -> Void = { _ in }) {
        self.onAction = onAction
        self.onTileAction = onTileAction
    }

    deinit {
        stop()
    }

    var isRunning: Bool { port.withLockUnchecked { $0 != nil } }

    /// Install the tap; false when the system refused it (no Accessibility).
    @discardableResult
    func start(hotkey: SwitcherHotkey) -> Bool {
        guard !isRunning else {
            setHotkey(hotkey)
            return true
        }
        state.withLock { $0.machine = SwitcherKeyMachine(hotkey: hotkey) }
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
        guard let tapPort = CGEvent.tapCreate(
            tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: { _, type, event, refcon in
                guard let refcon else { return Unmanaged.passUnretained(event) }
                return Unmanaged<SwitcherEventTap>.fromOpaque(refcon).takeUnretainedValue()
                    .handle(type: type, event: event)
            },
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else { return false }
        port.withLockUnchecked { $0 = tapPort }
        // CF types aren't Sendable; both are handed to the tap thread once and
        // not touched here again until stop().
        nonisolated(unsafe) let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tapPort, 0)
        nonisolated(unsafe) let threadPort = tapPort
        let ready = DispatchSemaphore(value: 0)
        let thread = Thread { [self] in
            runLoop = CFRunLoopGetCurrent()
            CFRunLoopAddSource(runLoop, source, .commonModes)
            CGEvent.tapEnable(tap: threadPort, enable: true)
            ready.signal()
            CFRunLoopRun()
        }
        thread.name = "WiBar.SwitcherEventTap"
        thread.qualityOfService = .userInteractive
        thread.start()
        ready.wait()
        return true
    }

    func stop() {
        guard let stopped = port.withLockUnchecked({ current -> CFMachPort? in
            defer { current = nil }
            return current
        }) else { return }
        CGEvent.tapEnable(tap: stopped, enable: false)
        if let runLoop { CFRunLoopStop(runLoop) }
        CFMachPortInvalidate(stopped)
        runLoop = nil
        state.withLock {
            $0.machine.reset()
            $0.tiles.reset()
        }
    }

    /// Off leaves the tap to the tiling shortcuts (and shortcut recording).
    func setSwitcherEnabled(_ enabled: Bool) {
        state.withLock {
            if !enabled { $0.machine.reset() }
            $0.switcherEnabled = enabled
        }
    }

    func setTileBindings(_ bindings: [TileBinding]) {
        state.withLock { $0.tiles.bindings = bindings }
    }

    /// While the slot picker is open, plain Esc closes it.
    func setTilePickerOpen(_ open: Bool) {
        state.withLock { $0.tiles.pickerOpen = open }
    }

    func setHotkey(_ hotkey: SwitcherHotkey) {
        state.withLock {
            $0.machine.reset()
            $0.machine.hotkey = hotkey
        }
    }

    /// Capture the next key combination for Settings instead of acting on it;
    /// it arrives as `.recorded` / `.recordingCancelled`.
    func startRecording() {
        state.withLock { $0.machine.startRecording() }
    }

    func cancelRecording() {
        state.withLock { $0.machine.cancelRecording() }
    }

    /// Called from a main-thread timer; proves the main thread can still serve a session.
    func heartbeat() {
        let now = ProcessInfo.processInfo.systemUptime
        state.withLock { $0.lastHeartbeat = now }
    }

    func setHasEntries(_ hasEntries: Bool) {
        state.withLock { $0.hasEntries = hasEntries }
    }

    /// The controller ended the session itself (mouse click on a tile).
    func reset() {
        state.withLock { $0.machine.reset() }
    }

    private func handle(type: CGEventType, event: CGEvent) -> Unmanaged<CGEvent>? {
        let pass = Unmanaged.passUnretained(event)
        let keyEvent: SwitcherKeyEvent
        switch type {
        case .tapDisabledByTimeout, .tapDisabledByUserInput:
            port.withLockUnchecked { if let tap = $0 { CGEvent.tapEnable(tap: tap, enable: true) } }
            // The modifier may have been released while the tap was off;
            // replay the current modifier state so a session can't get stuck.
            keyEvent = .flagsChanged(Self.flags(CGEventSource.flagsState(.combinedSessionState)))
        case .keyDown:
            keyEvent = .keyDown(keyCode: Self.keyCode(event), flags: Self.flags(event.flags),
                                isRepeat: event.getIntegerValueField(.keyboardEventAutorepeat) != 0)
        case .keyUp:
            keyEvent = .keyUp(keyCode: Self.keyCode(event))
        case .flagsChanged:
            keyEvent = .flagsChanged(Self.flags(event.flags))
        default:
            return pass
        }
        let now = ProcessInfo.processInfo.systemUptime
        let (swallow, action, tileAction) = state.withLock {
            state -> (Bool, SwitcherAction?, TileKeyAction?) in
            let responsive = now - state.lastHeartbeat < Self.heartbeatTimeout
            // A recording or an open switcher session owns the keyboard.
            if !state.machine.isRecording && !state.machine.isActive {
                let tile = state.tiles.handle(keyEvent, mainThreadResponsive: responsive)
                if tile.swallow { return (true, nil, tile.action) }
            }
            guard state.switcherEnabled || state.machine.isRecording else { return (false, nil, nil) }
            let result = state.machine.handle(keyEvent, mainThreadResponsive: responsive,
                                              hasEntries: state.hasEntries)
            return (result.swallow, result.action, nil)
        }
        if let tileAction {
            let onTileAction = self.onTileAction
            DispatchQueue.main.async {
                MainActor.assumeIsolated { onTileAction(tileAction) }
            }
        }
        if let action {
            let onAction = self.onAction
            DispatchQueue.main.async {
                MainActor.assumeIsolated { onAction(action) }
            }
        }
        return swallow ? nil : pass
    }

    private static func keyCode(_ event: CGEvent) -> UInt16 {
        UInt16(truncatingIfNeeded: event.getIntegerValueField(.keyboardEventKeycode))
    }

    private static func flags(_ cg: CGEventFlags) -> SwitcherFlags {
        var flags: SwitcherFlags = []
        if cg.contains(.maskCommand) { flags.insert(.command) }
        if cg.contains(.maskAlternate) { flags.insert(.option) }
        if cg.contains(.maskControl) { flags.insert(.control) }
        if cg.contains(.maskShift) { flags.insert(.shift) }
        return flags
    }
}
