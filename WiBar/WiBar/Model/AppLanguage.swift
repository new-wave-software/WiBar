/// UI language chosen in Settings. Raw 0 = follow the system so an unset
/// UserDefaults integer decodes to it.
enum AppLanguage: Int, CaseIterable, Sendable {
    case system = 0
    case english = 1
    case japanese = 2

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "appLanguage"

    /// Language every string actually renders in once "System" is resolved.
    enum Resolved: Sendable {
        case english
        case japanese
    }

    /// Resolves a stored raw value against the system's preferred languages
    /// (e.g. `Locale.preferredLanguages`). Unknown raw values and non-Japanese
    /// systems fall back to English.
    static func resolve(storedRaw: Int, preferredLanguageCodes: [String]) -> Resolved {
        switch AppLanguage(rawValue: storedRaw) ?? .system {
        case .english:
            return .english
        case .japanese:
            return .japanese
        case .system:
            let first = preferredLanguageCodes.first ?? "en"
            return first == "ja" || first.hasPrefix("ja-") ? .japanese : .english
        }
    }
}
