import AppKit

extension AppearanceMode {
    /// The mode currently stored in UserDefaults (Auto when unset or unknown).
    static var stored: AppearanceMode {
        AppearanceMode(rawValue: UserDefaults.standard.integer(forKey: storageKey)) ?? .auto
    }

    /// Applies this mode app-wide via `NSApp.appearance`; every window,
    /// including the bar panels, inherits it.
    @MainActor
    func apply() {
        NSApp.appearance = switch self {
        case .auto: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
}
