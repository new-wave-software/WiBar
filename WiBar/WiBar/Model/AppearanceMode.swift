/// App-wide appearance chosen in Settings. Raw values match the picker order:
/// 1 = follow the system, 2 = force light, 3 = force dark.
enum AppearanceMode: Int, CaseIterable, Sendable {
    case auto = 1
    case light = 2
    case dark = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "appearanceMode"
}
