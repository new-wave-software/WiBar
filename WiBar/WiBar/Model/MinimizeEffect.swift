/// The animation the Dock plays when a window is minimized. This is a
/// system-wide Dock preference, not a WiBar one: the raw values are the
/// strings the Dock itself stores, and WiBar keeps no copy of the choice.
enum MinimizeEffect: String, CaseIterable, Sendable {
    case genie
    case scale
    /// Undocumented but long-standing third effect; listed so a Dock already
    /// set to it shows up correctly in the picker.
    case suck

    /// The Dock's preferences domain and the key holding the effect.
    static let dockDomain = "com.apple.dock"
    static let dockKey = "mineffect"

    /// What the Dock uses when the key was never written.
    static let systemDefault = MinimizeEffect.genie

    /// Decodes the Dock's stored value; unset or unrecognised values fall
    /// back to the system default, as the Dock itself does.
    init(dockValue: String?) {
        self = dockValue.flatMap(MinimizeEffect.init(rawValue:)) ?? .systemDefault
    }
}
