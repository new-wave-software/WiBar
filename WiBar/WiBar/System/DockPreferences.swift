import Foundation

/// Reads and writes the Dock's own preferences WiBar exposes: the minimize
/// effect, automatic hiding and the delay before a hidden Dock slides in. The Dock only
/// picks up an external change on launch, so a write restarts it (launchd
/// brings it straight back; the screen's Dock flickers once).
@MainActor
enum DockPreferences {
    static var minimizeEffect: MinimizeEffect {
        let value = CFPreferencesCopyAppValue(MinimizeEffect.dockKey as CFString,
                                              MinimizeEffect.dockDomain as CFString)
        return MinimizeEffect(dockValue: value as? String)
    }

    /// Stores the effect and restarts the Dock. No-op when it is already set,
    /// so re-selecting the current value never flickers the Dock.
    static func setMinimizeEffect(_ effect: MinimizeEffect) {
        guard effect != minimizeEffect else { return }
        let domain = MinimizeEffect.dockDomain as CFString
        CFPreferencesSetAppValue(MinimizeEffect.dockKey as CFString,
                                 effect.rawValue as CFString, domain)
        guard CFPreferencesAppSynchronize(domain) else { return }
        restartDock()
    }

    static var autoHide: Bool {
        let value = CFPreferencesCopyAppValue(DockAutoHide.dockKey as CFString,
                                              DockAutoHide.dockDomain as CFString)
        return DockAutoHide.isOn(dockValue: (value as? NSNumber)?.boolValue)
    }

    /// Stores the switch and restarts the Dock. No-op when it is already set.
    static func setAutoHide(_ hides: Bool) {
        guard hides != autoHide else { return }
        let domain = DockAutoHide.dockDomain as CFString
        CFPreferencesSetAppValue(DockAutoHide.dockKey as CFString,
                                 hides ? kCFBooleanTrue : kCFBooleanFalse, domain)
        guard CFPreferencesAppSynchronize(domain) else { return }
        restartDock()
    }

    static var revealDelay: DockRevealDelay {
        let value = CFPreferencesCopyAppValue(DockRevealDelay.dockKey as CFString,
                                              DockRevealDelay.dockDomain as CFString)
        return DockRevealDelay(dockValue: (value as? NSNumber)?.doubleValue)
    }

    /// Stores the delay (or removes the key for the system default) and
    /// restarts the Dock. No-op when it is already set.
    static func setRevealDelay(_ delay: DockRevealDelay) {
        guard delay != revealDelay else { return }
        let domain = DockRevealDelay.dockDomain as CFString
        CFPreferencesSetAppValue(DockRevealDelay.dockKey as CFString,
                                 delay.seconds.map { $0 as CFNumber }, domain)
        guard CFPreferencesAppSynchronize(domain) else { return }
        restartDock()
    }

    /// Applies `DockDefaults` the first time WiBar starts, with at most one
    /// Dock restart, and records that it did so it never overrides the user.
    static func applyDefaultsOnce() {
        let defaults = UserDefaults.standard
        let domain = DockAutoHide.dockDomain as CFString
        let storedAutoHide = CFPreferencesCopyAppValue(DockAutoHide.dockKey as CFString, domain)
        let storedDelay = CFPreferencesCopyAppValue(DockRevealDelay.dockKey as CFString, domain)
        let changes = DockDefaults.changes(
            alreadyApplied: defaults.bool(forKey: DockDefaults.appliedStorageKey),
            dockAutoHide: (storedAutoHide as? NSNumber)?.boolValue,
            dockDelay: (storedDelay as? NSNumber)?.doubleValue)
        defaults.set(true, forKey: DockDefaults.appliedStorageKey)
        guard !changes.isEmpty else { return }
        if let hides = changes.autoHide {
            CFPreferencesSetAppValue(DockAutoHide.dockKey as CFString,
                                     hides ? kCFBooleanTrue : kCFBooleanFalse, domain)
        }
        if let seconds = changes.revealDelaySeconds {
            CFPreferencesSetAppValue(DockRevealDelay.dockKey as CFString, seconds as CFNumber, domain)
        }
        guard CFPreferencesAppSynchronize(domain) else { return }
        restartDock()
    }

    /// Puts automatic hiding and the reveal delay back on `DockDefaults`
    /// ("Reset All Settings"), with at most one Dock restart.
    static func resetToDefaults() {
        let needsAutoHide = autoHide != DockDefaults.autoHide
        let needsDelay = revealDelay != DockDefaults.revealDelay
        guard needsAutoHide || needsDelay else { return }
        let domain = DockAutoHide.dockDomain as CFString
        if needsAutoHide {
            CFPreferencesSetAppValue(DockAutoHide.dockKey as CFString,
                                     DockDefaults.autoHide ? kCFBooleanTrue : kCFBooleanFalse, domain)
        }
        if needsDelay {
            CFPreferencesSetAppValue(DockRevealDelay.dockKey as CFString,
                                     DockDefaults.revealDelay.seconds.map { $0 as CFNumber }, domain)
        }
        guard CFPreferencesAppSynchronize(domain) else { return }
        restartDock()
    }

    private static func restartDock() {
        let killall = Process()
        killall.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        killall.arguments = ["Dock"]
        try? killall.run()
    }
}
