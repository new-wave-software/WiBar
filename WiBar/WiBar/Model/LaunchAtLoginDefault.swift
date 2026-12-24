/// Launch at login is on by default: WiBar registers itself as a login item
/// the first time it starts on a fresh install. An existing install keeps
/// whatever the user has (it may have turned the option off), and once the
/// default has been applied, later changes in Settings are never overridden.
enum LaunchAtLoginDefault {
    /// The WiBar preference recording that the default was applied.
    static let appliedStorageKey = "launchAtLoginDefaultApplied"

    /// Whether to register the login item now. `existingInstall` is true when
    /// an earlier WiBar already ran (it recorded `DockDefaults.appliedStorageKey`).
    static func shouldEnable(alreadyApplied: Bool, existingInstall: Bool, isEnabled: Bool) -> Bool {
        !alreadyApplied && !existingInstall && !isEnabled
    }
}
