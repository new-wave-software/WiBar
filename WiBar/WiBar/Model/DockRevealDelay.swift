/// How long the pointer must rest on the screen edge before a hidden Dock
/// slides in. Like `MinimizeEffect` this is a system-wide Dock preference,
/// not a WiBar one: WiBar keeps no copy of the choice.
enum DockRevealDelay: String, CaseIterable, Sendable {
    /// The key is absent and the Dock uses its built-in short delay.
    case systemDefault
    case none
    case halfSecond
    case oneSecond
    case twoSeconds
    case threeSeconds

    /// The Dock's preferences domain and the key holding the delay.
    static let dockDomain = "com.apple.dock"
    static let dockKey = "autohide-delay"

    /// The seconds the Dock stores; nil removes the key.
    var seconds: Double? {
        switch self {
        case .systemDefault: nil
        case .none: 0
        case .halfSecond: 0.5
        case .oneSecond: 1
        case .twoSeconds: 2
        case .threeSeconds: 3
        }
    }

    /// Decodes the Dock's stored value. Unset is the system default; a value
    /// written by hand that is not one of the presets shows as the nearest.
    init(dockValue: Double?) {
        guard let dockValue, dockValue.isFinite else {
            self = .systemDefault
            return
        }
        let presets = Self.allCases.compactMap { preset in
            preset.seconds.map { (preset, abs($0 - dockValue)) }
        }
        self = presets.min { $0.1 < $1.1 }?.0 ?? .systemDefault
    }
}
