import CoreGraphics

/// Visual style of the bar and start menu chosen in Settings. Raw values are
/// persisted; readers go through `default` for an unset key.
enum BarStyle: Int, CaseIterable, Sendable {
    case liquidGlass = 0
    case classic = 1

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "barStyle"
    /// Value used when the key is unset.
    static let `default` = BarStyle.liquidGlass

    /// Gap between the bar island and the screen's left/right edges.
    var horizontalInset: CGFloat { self == .liquidGlass ? 8 : 0 }

    /// Gap between the bar island and the screen's bottom edge.
    var bottomInset: CGFloat { self == .liquidGlass ? 3 : 0 }

    /// Corner radius of the bar's background shape; 12 keeps the 6 pt tab
    /// radius roughly concentric.
    var cornerRadius: CGFloat { self == .liquidGlass ? 12 : 0 }

    /// Corner radius of a whole (unsplit) bar `height` tall: the glass island
    /// is a capsule, classic keeps its own radius.
    func barCornerRadius(height: CGFloat) -> CGFloat {
        self == .liquidGlass ? height / 2 : cornerRadius
    }

    /// Corner radius of a tab's and a bar button's highlight. Glass asks for
    /// more than any tab is tall, which the shape clamps to a pill that stays
    /// concentric with the capsule around it.
    var tabCornerRadius: CGFloat { self == .liquidGlass ? 100 : 6 }

    /// Widest a window tab grows; glass keeps its pills short.
    var tabMaxWidth: CGFloat { self == .liquidGlass ? 150 : 220 }

    /// Gap between the bar's top edge and the start-menu panel.
    var startMenuGap: CGFloat { self == .liquidGlass ? 8 : 0 }
}
