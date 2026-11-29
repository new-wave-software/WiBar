/// Whether the Dock hides itself until the pointer reaches its screen edge:
/// the "Automatically hide and show the Dock" switch in System Settings.
/// A system-wide Dock preference, not a WiBar one; WiBar keeps no copy.
enum DockAutoHide {
    /// The Dock's preferences domain and the key holding the switch.
    static let dockDomain = "com.apple.dock"
    static let dockKey = "autohide"

    /// What the Dock does when the key was never written.
    static let systemDefault = false

    /// Decodes the Dock's stored value; unset falls back to the default.
    static func isOn(dockValue: Bool?) -> Bool {
        dockValue ?? systemDefault
    }
}
