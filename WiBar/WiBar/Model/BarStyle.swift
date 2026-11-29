import CoreGraphics

/// Visual style of the bar and start menu chosen in Settings. Raw values are
/// persisted — a stored 0 is an explicit Liquid Glass choice, so readers must
/// treat an *unset* key (not raw 0) as the default.
enum BarStyle: Int, CaseIterable, Sendable {
    case liquidGlass = 0
    case classic = 1

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "barStyle"
    /// Value used when the key is unset.
    static let `default` = BarStyle.classic

    /// Gap between the bar island and the screen's left/right edges.
    var horizontalInset: CGFloat { self == .liquidGlass ? 8 : 0 }

    /// Gap between the bar island and the screen's bottom edge.
    var bottomInset: CGFloat { self == .liquidGlass ? 6 : 0 }

    /// Corner radius of the bar's background shape; 12 keeps the 6 pt tab
    /// radius roughly concentric.
    var cornerRadius: CGFloat { self == .liquidGlass ? 12 : 0 }

    /// Gap between the bar's top edge and the start-menu panel.
    var startMenuGap: CGFloat { self == .liquidGlass ? 8 : 0 }
}
