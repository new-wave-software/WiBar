import AppKit
import ApplicationServices

/// Watches the system for anything that should refresh the bars:
/// app lifecycle, per-app AX window events, Space switches, screen changes,
/// plus a fallback timer because AX events are unreliable for some apps.
@MainActor
final class WindowEventMonitor {
    private let onChange: @MainActor () -> Void
    private let onScreensChanged: @MainActor () -> Void
    private let debouncer: Debouncer
    private var axObservers: [pid_t: AXObserver] = [:]
    private var notificationTokens: [any NSObjectProtocol] = []
    private var fallbackTimer: Timer?

    private static let axNotifications: [String] = [
        kAXWindowCreatedNotification,
        kAXUIElementDestroyedNotification,
        kAXWindowMiniaturizedNotification,
        kAXWindowDeminiaturizedNotification,
        kAXTitleChangedNotification,
        kAXWindowMovedNotification,
        kAXWindowResizedNotification,
        kAXFocusedWindowChangedNotification,
    ]

    init(onChange: @escaping @MainActor () -> Void,
         onScreensChanged: @escaping @MainActor () -> Void) {
        self.onChange = onChange
        self.onScreensChanged = onScreensChanged
        self.debouncer = Debouncer(delay: 0.1) {
            Task { @MainActor in onChange() }
        }
    }

    func start() {
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.didLaunchApplicationNotification) { [weak self] note in
            if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                self?.attachAXObserver(to: app)
            }
            self?.debouncer.trigger()
        }
        observe(workspace, NSWorkspace.didTerminateApplicationNotification) { [weak self] note in
            if let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication {
                self?.detachAXObserver(pid: app.processIdentifier)
            }
            self?.debouncer.trigger()
        }
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { [weak self] _ in
            self?.debouncer.trigger()
        }
        observe(workspace, NSWorkspace.activeSpaceDidChangeNotification) { [weak self] _ in
            self?.debouncer.trigger()
        }
        observe(NotificationCenter.default,
                NSApplication.didChangeScreenParametersNotification) { [weak self] _ in
            self?.onScreensChanged()
        }

        for app in NSWorkspace.shared.runningApplications where app.activationPolicy == .regular {
            attachAXObserver(to: app)
        }

        // Bind `self` before the Task: the `[weak self]` capture is a mutable
        // variable, which concurrently-executing code may not read.
        fallbackTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in self.debouncer.trigger() }
        }
        fallbackTimer?.tolerance = 0.3
    }

    func stop() {
        notificationTokens.forEach { NotificationCenter.default.removeObserver($0) }
        notificationTokens.forEach { NSWorkspace.shared.notificationCenter.removeObserver($0) }
        notificationTokens.removeAll()
        for pid in Array(axObservers.keys) { detachAXObserver(pid: pid) }
        fallbackTimer?.invalidate()
        fallbackTimer = nil
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         handler: @escaping @MainActor (Notification) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { note in
            MainActor.assumeIsolated { handler(note) }
        }
        notificationTokens.append(token)
    }

    private func attachAXObserver(to app: NSRunningApplication) {
        let pid = app.processIdentifier
        guard axObservers[pid] == nil else { return }

        var observer: AXObserver?
        let callback: AXObserverCallback = { _, _, _, refcon in
            guard let refcon else { return }
            let monitor = Unmanaged<WindowEventMonitor>.fromOpaque(refcon).takeUnretainedValue()
            Task { @MainActor in monitor.debouncer.trigger() }
        }
        guard AXObserverCreate(pid, callback, &observer) == .success, let observer else { return }

        let appElement = AXUIElement.application(pid: pid)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for name in Self.axNotifications {
            AXObserverAddNotification(observer, appElement, name as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
        axObservers[pid] = observer
    }

    private func detachAXObserver(pid: pid_t) {
        guard let observer = axObservers.removeValue(forKey: pid) else { return }
        CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
    }
}
