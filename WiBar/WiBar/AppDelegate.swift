import AppKit
import SwiftUI
import ApplicationServices

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var tracker: WindowTracker?
    private var barController: BarController?
    private var monitor: WindowEventMonitor?
    private var enforcer: MaximizeEnforcer?
    private var maximizeGuardObserver: (any NSObjectProtocol)?
    private var lastMaximizeGuardDisabled = false
    private var permissionWindow: NSWindow?
    private var permissionTimer: Timer?
    private var appearanceObserver: (any NSObjectProtocol)?
    private var lastAppearance = AppearanceMode.auto
    private var groupingObserver: (any NSObjectProtocol)?
    private var lastGroupsByApp = WindowGrouping.alwaysByAppDefault
    private var switcherTap: SwitcherEventTap?
    private var switcherController: SwitcherController?
    private var switcherHeartbeat: Timer?
    private var switcherObserver: (any NSObjectProtocol)?
    /// Held while the tap runs: App Nap would coalesce the heartbeat timer and
    /// make the tap hand ⌘Tab to the system while no WiBar window is visible.
    private var switcherActivity: (any NSObjectProtocol)?
    private var lastSwitcherSettings: (enabled: Bool, hotkey: SwitcherHotkey, tiles: [TileBinding])?
    private var tileHotkeyController: TileHotkeyController?
    private var switcherRecordingObservers: [any NSObjectProtocol] = []

    private static var storedGroupsByApp: Bool {
        UserDefaults.standard.object(forKey: WindowGrouping.alwaysByAppStorageKey) as? Bool
            ?? WindowGrouping.alwaysByAppDefault
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests host this app; don't start bars or prompt for permission there.
        guard NSClassFromString("XCTestCase") == nil,
              ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil,
              ProcessInfo.processInfo.environment["XCTestSessionIdentifier"] == nil else { return }
        lastAppearance = AppearanceMode.stored
        lastAppearance.apply()
        appearanceObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, AppearanceMode.stored != self.lastAppearance else { return }
                self.lastAppearance = AppearanceMode.stored
                self.lastAppearance.apply()
                // Existing bar panels don't reliably restyle their material on an
                // NSApp.appearance change; recreate them like a height change does.
                self.barController?.rebuild()
            }
        }
        lastGroupsByApp = Self.storedGroupsByApp
        groupingObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                let stored = Self.storedGroupsByApp
                guard let self, stored != self.lastGroupsByApp else { return }
                self.lastGroupsByApp = stored
                self.tracker?.groupsByApp = stored
            }
        }
        lastMaximizeGuardDisabled = UserDefaults.standard.bool(forKey: MaximizeGuard.disabledStorageKey)
        maximizeGuardObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                let stored = UserDefaults.standard.bool(forKey: MaximizeGuard.disabledStorageKey)
                guard let self, stored != self.lastMaximizeGuardDisabled else { return }
                self.lastMaximizeGuardDisabled = stored
                if !stored { self.refreshAndEnforce() }
            }
        }
        if AXIsProcessTrusted() {
            start()
        } else {
            requestPermission()
        }
    }

    private func start() {
        LaunchAtLogin.applyDefaultOnce()
        DockPreferences.applyDefaultsOnce()
        let source = SystemWindowSource(cooldowns: .shared)
        let tracker = WindowTracker(source: source)
        tracker.groupsByApp = lastGroupsByApp
        let barController = BarController(tracker: tracker)
        let monitor = WindowEventMonitor(
            onChange: { [weak self] in
                guard AXIsProcessTrusted() else {
                    self?.handlePermissionRevoked()
                    return
                }
                self?.refreshAndEnforce()
            },
            onScreensChanged: { [weak self] in
                self?.barController?.rebuild()
                self?.refreshAndEnforce()
            })
        self.tracker = tracker
        WindowActions.tracker = tracker
        WindowActions.source = source
        WindowActions.refreshBars = { [weak self] in self?.refreshAndEnforce() }
        self.barController = barController
        self.monitor = monitor
        self.enforcer = MaximizeEnforcer()
        startSwitcher(tracker: tracker)

        // rebuild() before the first refresh so barTops exists for the
        // first enforcement pass; rebuild() does not read tracker windows.
        barController.rebuild()
        refreshAndEnforce()
        monitor.start()
    }

    /// Refresh the tracker, drop the bar on any display showing a fullscreen
    /// window, then push maximized windows off any visible bar.
    private func refreshAndEnforce() {
        guard let tracker else { return }
        tracker.refresh()
        // Before enforcing: a Dock that grew or shrank moves the bar's wings.
        barController?.syncDockFrame()
        barController?.setFullScreenScreens(FullScreenHide.hiddenScreens(windows: tracker.windows))
        if let barController, let enforcer {
            enforcer.enforce(windows: tracker.windows, barTops: barController.barTops)
        }
        if let barController {
            TileManager.shared.reconcile(windows: tracker.windows,
                                         barTops: barController.permanentBarTops)
        }
    }

    private func handlePermissionRevoked() {
        stopSwitcher()
        monitor?.stop()
        monitor = nil
        barController?.teardown()
        barController = nil
        tracker = nil
        enforcer = nil
        requestPermission()
    }

    // MARK: - Window switcher

    /// What the event tap listens for: the switcher's shortcut and the tiling
    /// shortcuts (empty when those are off).
    private static var storedSwitcherSettings: (enabled: Bool, hotkey: SwitcherHotkey, tiles: [TileBinding]) {
        let defaults = UserDefaults.standard
        let enabled = defaults.object(forKey: WindowSwitcher.enabledStorageKey) as? Bool
            ?? WindowSwitcher.enabledDefault
        let shortcut = SwitcherShortcut.stored(rawValue: defaults.integer(forKey: SwitcherShortcut.storageKey))
        let hotkey = shortcut.hotkey(
            storedKeyCode: defaults.object(forKey: SwitcherHotkey.keyCodeStorageKey) as? Int ?? -1,
            storedModifiers: defaults.integer(forKey: SwitcherHotkey.modifiersStorageKey))
        let tilesEnabled = defaults.object(forKey: TileHotkeys.enabledStorageKey) as? Bool
            ?? TileHotkeys.enabledDefault
        let tiles = tilesEnabled
            ? TileHotkeys.bindings(stored: TileHotkeys.decode(defaults.data(forKey: TileHotkeys.storageKey) ?? Data()),
                                   switcher: enabled ? hotkey : nil)
            : []
        return (enabled, hotkey, tiles)
    }

    private func startSwitcher(tracker: WindowTracker) {
        let controller = SwitcherController(tracker: tracker)
        let tileController = TileHotkeyController(tracker: tracker)
        let tap = SwitcherEventTap(onAction: { [weak self] action in
            switch action {
            case .recorded(let hotkey): SwitcherRecording.post(hotkey)
            case .recordingCancelled: SwitcherRecording.post(nil)
            default: self?.switcherController?.handle(action)
            }
        }, onTileAction: { [weak self] action in
            self?.tileHotkeyController?.handle(action)
        })
        controller.onMouseCommit = { tap.reset() }
        tileController.onPickerVisibilityChange = { tap.setTilePickerOpen($0) }
        switcherController = controller
        tileHotkeyController = tileController
        switcherTap = tap
        // The tap passes the shortcut through to the system unless this keeps
        // proving the main thread is alive; .common so menus and drags don't
        // starve it.
        let heartbeat = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let tap = self.switcherTap, let controller = self.switcherController else { return }
                tap.heartbeat()
                tap.setHasEntries(controller.hasEntries)
            }
        }
        RunLoop.main.add(heartbeat, forMode: .common)
        switcherHeartbeat = heartbeat
        switcherObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.applySwitcherSettings() }
        }
        // Settings' shortcut recorder captures through the tap, ahead of the
        // system, so combinations macOS itself uses can be recorded too.
        switcherRecordingObservers = [
            NotificationCenter.default.addObserver(forName: SwitcherRecording.start, object: nil,
                                                   queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let tap = self?.switcherTap, tap.isRunning else {
                        SwitcherRecording.post(nil)
                        return
                    }
                    self?.switcherController?.handle(.cancel)
                    tap.startRecording()
                }
            },
            NotificationCenter.default.addObserver(forName: SwitcherRecording.cancel, object: nil,
                                                   queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.switcherTap?.cancelRecording() }
            },
        ]
        lastSwitcherSettings = nil
        applySwitcherSettings()
    }

    /// Start, retarget or stop the tap to match Settings. With the switcher
    /// and the tiling shortcuts both off the tap stops entirely; with only
    /// the switcher off it keeps running but hands ⌘Tab back to the system.
    private func applySwitcherSettings() {
        guard let tap = switcherTap else { return }
        let stored = Self.storedSwitcherSettings
        if let last = lastSwitcherSettings, last == stored { return }
        lastSwitcherSettings = stored
        // Any change resets the tap's session, so close the overlay with it.
        switcherController?.handle(.cancel)
        if stored.tiles.isEmpty { tileHotkeyController?.closePicker() }
        tap.setSwitcherEnabled(stored.enabled)
        tap.setTileBindings(stored.tiles)
        if stored.enabled || !stored.tiles.isEmpty {
            tap.start(hotkey: stored.hotkey)
            if switcherActivity == nil {
                switcherActivity = ProcessInfo.processInfo.beginActivity(
                    options: [.userInitiatedAllowingIdleSystemSleep, .latencyCritical],
                    reason: "Window switcher keyboard shortcut")
            }
        } else {
            tap.stop()
            endSwitcherActivity()
        }
    }

    private func stopSwitcher() {
        switcherHeartbeat?.invalidate()
        switcherHeartbeat = nil
        if let switcherObserver { NotificationCenter.default.removeObserver(switcherObserver) }
        switcherObserver = nil
        switcherRecordingObservers.forEach { NotificationCenter.default.removeObserver($0) }
        switcherRecordingObservers = []
        switcherTap?.stop()
        switcherTap = nil
        endSwitcherActivity()
        switcherController?.handle(.cancel)
        switcherController = nil
        tileHotkeyController?.closePicker()
        tileHotkeyController = nil
        lastSwitcherSettings = nil
    }

    private func endSwitcherActivity() {
        if let switcherActivity { ProcessInfo.processInfo.endActivity(switcherActivity) }
        switcherActivity = nil
    }

    private func requestPermission() {
        showPermissionWindow()
        // `self` is bound here, outside the Task: a `[weak self]` capture is a
        // mutable variable, and reading it from concurrently-executing code is
        // an error in the Swift 6 language mode.
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                guard AXIsProcessTrusted() else { return }
                self.permissionTimer?.invalidate()
                self.permissionTimer = nil
                self.permissionWindow?.close()
                self.permissionWindow = nil
                self.start()
            }
        }
    }

    private func showPermissionWindow() {
        if permissionWindow != nil { return }
        let hosting = NSHostingView(rootView: PermissionView())
        // Never let SwiftUI drive the window's size via constraints: on macOS 26 the
        // resulting resize/update-constraints loop trips AppKit's guard and crashes.
        hosting.sizingOptions = []
        let size = hosting.fittingSize
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                              styleMask: [.titled, .closable],
                              backing: .buffered,
                              defer: false)
        window.title = "WiBar"
        window.contentView = hosting
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        permissionWindow = window
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        guard (notification.object as? NSWindow) === permissionWindow else { return }
        permissionTimer?.invalidate()
        permissionTimer = nil
        permissionWindow = nil
        // The poll timer closes this window itself once permission is granted;
        // only a close while still untrusted means the user gave up.
        if !AXIsProcessTrusted() {
            NSApp.terminate(nil)
        }
    }
}
