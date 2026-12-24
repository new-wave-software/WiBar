import Foundation
import ServiceManagement

/// Applies `LaunchAtLoginDefault` through `SMAppService`.
enum LaunchAtLogin {
    /// Registers the login item on a fresh install's first start and records
    /// that it did. Call before `DockPreferences.applyDefaultsOnce()`, which
    /// writes the marker this reads to tell an existing install.
    static func applyDefaultOnce() {
        let defaults = UserDefaults.standard
        let enable = LaunchAtLoginDefault.shouldEnable(
            alreadyApplied: defaults.bool(forKey: LaunchAtLoginDefault.appliedStorageKey),
            existingInstall: defaults.object(forKey: DockDefaults.appliedStorageKey) != nil,
            isEnabled: SMAppService.mainApp.status == .enabled)
        defaults.set(true, forKey: LaunchAtLoginDefault.appliedStorageKey)
        guard enable else { return }
        // Failure just leaves the option off; the Settings toggle shows the real state.
        try? SMAppService.mainApp.register()
    }
}
