/// Start-menu button placement chosen in Settings. Raw values match the
/// picker order: 1 = hidden, 2 = leading edge, 3 = trailing edge.
enum StartMenuPosition: Int, CaseIterable, Sendable {
    case off = 1
    case left = 2
    case right = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "startMenuPosition"

    /// The bar edge for the in-bar button. Visibility is StartMenuMode's job
    /// now, so a stored off/unset/unknown value falls back to the left edge.
    static func effectiveBarEdge(rawValue: Int) -> StartMenuPosition {
        StartMenuPosition(rawValue: rawValue) == .right ? .right : .left
    }
}
