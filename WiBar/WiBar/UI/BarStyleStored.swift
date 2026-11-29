import Foundation

extension BarStyle {
    /// The style currently stored in UserDefaults. Unset falls back to the
    /// default (Classic); a stored raw 0 is an explicit Liquid Glass choice
    /// and still decodes to it.
    static var stored: BarStyle {
        guard let raw = UserDefaults.standard.object(forKey: storageKey) as? Int,
              let style = BarStyle(rawValue: raw) else { return .default }
        return style
    }
}
