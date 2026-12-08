import Foundation

extension BarStyle {
    /// The style currently stored in UserDefaults. Unset falls back to the
    /// default.
    static var stored: BarStyle {
        guard let raw = UserDefaults.standard.object(forKey: storageKey) as? Int,
              let style = BarStyle(rawValue: raw) else { return .default }
        return style
    }
}
