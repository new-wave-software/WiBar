/// Where the start-menu trigger lives, chosen in Settings. Raw values match
/// the picker order: 1 = off, 2 = macOS menu bar icon, 3 = button in the bar.
enum StartMenuMode: Int, CaseIterable, Sendable {
    case off = 1
    case menuBar = 2
    case bar = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "startMenuMode"

    /// Effective mode from stored raw values (0 = never written). Before this
    /// setting existed, a legacy position of left/right meant a visible bar
    /// button and off meant the user explicitly hid it; those carry over.
    /// A fresh install (no legacy value either) defaults to the bar button.
    static func resolve(storedRaw: Int, legacyPositionRaw: Int) -> StartMenuMode {
        if let stored = StartMenuMode(rawValue: storedRaw) { return stored }
        switch StartMenuPosition(rawValue: legacyPositionRaw) {
        case .left, .right: return .bar
        case .off: return .off
        case nil: return .bar
        }
    }
}
