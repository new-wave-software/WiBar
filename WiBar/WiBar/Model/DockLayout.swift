import CoreGraphics

/// How the bar shares the screen's bottom edge with a Dock showing there,
/// chosen in Settings. A stored raw 0 is an explicit Cover choice, so readers
/// must treat an *unset* key (not raw 0) as the default — see `resolve`.
///
/// The other layouts only apply to a display whose bottom edge the Dock
/// permanently occupies (it reserves space there). A hidden Dock, a Dock on a
/// side, or a display without the Dock leaves the bar where it always was.
enum DockLayout: Int, CaseIterable, Sendable {
    /// The bar covers the Dock.
    case cover = 0
    /// The bar sits directly above the Dock's reserved strip.
    case above = 1
    /// The bar splits into two wings in the space left and right of the Dock.
    /// The wings take the Dock's height, so the three read as one strip, and
    /// stack their tabs in rows when that height allows (`BarRows`).
    case around = 2
    /// The bar stays on the bottom edge like `cover`, but the Dock is drawn
    /// in front of it.
    case behind = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "dockLayoutMode"
    /// Value used when the key is unset.
    static let `default` = DockLayout.behind

    /// The layout for a stored raw value; nil (unset) or unknown is the default.
    static func resolve(storedRaw: Int?) -> DockLayout {
        storedRaw.flatMap(DockLayout.init(rawValue:)) ?? .default
    }

    /// Whether the bar's window sits just below the Dock's level, so the
    /// Dock (also one that slides in from hiding) appears in front of it.
    /// Only `cover` puts the bar over the Dock.
    var barIsBelowDock: Bool { self != .cover }

    /// Whether the bar moves out of the way of a Dock reserving the bottom
    /// edge, rather than sharing that edge with it.
    private var avoidsDock: Bool { self == .above || self == .around }

    /// Space kept between the Dock's icon strip and each wing; covers the
    /// Dock's own background, which extends a little past its icons.
    static let wingGap: CGFloat = 10
    /// Narrowest a wing may get before `around` falls back to `above`.
    static let minimumWingWidth: CGFloat = 220
    /// Most a glass wing may be shorter than the space the Dock reserves: the
    /// measured strip height is trusted only within this margin.
    static let maximumWingShortfall: CGFloat = 12

    /// Vertical band of a wing inside the `reserved` space, so it lines up
    /// with the Dock. Classic is a flush slab filling the reserved space;
    /// a glass island takes the Dock strip's own height, centered in it.
    static func wingBand(reserved: CGFloat, dockHeight: CGFloat,
                         style: BarStyle) -> (bottomInset: CGFloat, height: CGFloat) {
        guard style == .liquidGlass else { return (0, reserved) }
        let lowest = max(reserved - maximumWingShortfall, reserved / 2)
        let height = min(max(dockHeight, lowest), reserved).rounded()
        return (((reserved - height) / 2).rounded(.down), height)
    }

    /// Corner radius of a wing `height` tall: glass follows the Dock's own
    /// generously rounded plate, classic stays square.
    static func wingCornerRadius(height: CGFloat, style: BarStyle) -> CGFloat {
        guard style == .liquidGlass else { return style.cornerRadius }
        return max(style.cornerRadius, (height * 0.35).rounded())
    }

    /// Where the bar goes on one display. `dockFrame` is the Dock's icon
    /// strip in Cocoa coordinates, when known; only `around` needs it.
    func placement(screenFrame: CGRect, visibleFrame: CGRect,
                   dockFrame: CGRect?, style: BarStyle) -> BarPlacement {
        let reserved = visibleFrame.minY - screenFrame.minY
        guard avoidsDock, reserved > 0 else { return .single(lift: 0) }
        guard self == .around, let dockFrame,
              // The strip must be this display's: inside its width and
              // inside the space reserved along its bottom edge.
              (screenFrame.minX...screenFrame.maxX).contains(dockFrame.midX),
              dockFrame.maxY > screenFrame.minY, dockFrame.minY < visibleFrame.minY
        else { return .single(lift: reserved) }
        let leadingMaxX = dockFrame.minX - Self.wingGap
        let trailingMinX = dockFrame.maxX + Self.wingGap
        let leadingWidth = leadingMaxX - (screenFrame.minX + style.horizontalInset)
        let trailingWidth = (screenFrame.maxX - style.horizontalInset) - trailingMinX
        guard min(leadingWidth, trailingWidth) >= Self.minimumWingWidth else {
            return .single(lift: reserved)
        }
        let band = Self.wingBand(reserved: reserved, dockHeight: dockFrame.height, style: style)
        return .wings(leadingMaxX: leadingMaxX, trailingMinX: trailingMinX,
                      bottomInset: band.bottomInset, height: band.height)
    }
}

/// The bar's resolved position on one display.
enum BarPlacement: Equatable, Sendable {
    /// One full-width bar, raised `lift` points above the screen's bottom
    /// edge (0 = on the edge itself).
    case single(lift: CGFloat)
    /// Two bars on the bottom edge: one ending at `leadingMaxX`, one
    /// starting at `trailingMinX`, the Dock between them. Both are `height`
    /// tall and sit `bottomInset` above the edge, matching the Dock rather
    /// than the bar size picked in Settings.
    case wings(leadingMaxX: CGFloat, trailingMinX: CGFloat,
               bottomInset: CGFloat, height: CGFloat)

    /// How far the bar is raised above the screen's bottom edge.
    var lift: CGFloat {
        if case .single(let lift) = self { return lift }
        return 0
    }

    /// The fully visible frame of each bar panel, leading first. `height` is
    /// the bar size picked in Settings; wings ignore it for the Dock's.
    func revealedFrames(screenFrame: CGRect, height: CGFloat, style: BarStyle) -> [CGRect] {
        let full = BarAutoHide.revealedFrame(screenFrame: screenFrame, height: height,
                                             style: style, lift: lift)
        guard case .wings(let leadingMaxX, let trailingMinX, let bottomInset, let wingHeight) = self
        else { return [full] }
        let y = screenFrame.minY + bottomInset
        return [
            CGRect(x: full.minX, y: y, width: leadingMaxX - full.minX, height: wingHeight),
            CGRect(x: trailingMinX, y: y, width: full.maxX - trailingMinX, height: wingHeight),
        ]
    }
}

/// How many rows of tabs a bar stacks. Only a bar as tall as the Dock (the
/// wings around it) has room for more than one.
enum BarRows {
    static let maximum = 3
    /// Shortest a row may be: the tab height of the compact bar. Low enough
    /// that a glass wing beside a default-size Dock still gets two rows.
    static let minimumHeight: CGFloat = 19
    /// Gap between two rows.
    static let spacing: CGFloat = 2
    /// Padding above the first and below the last row of a multi-row bar.
    static let verticalPadding: CGFloat = 3

    /// Rows that fit in a bar `height` tall, between 1 and `maximum`.
    static func count(height: CGFloat) -> Int {
        let fitting = Int((height - 2 * verticalPadding + spacing) / (minimumHeight + spacing))
        return min(maximum, max(1, fitting))
    }
}

/// Which part of a display's item row one bar panel draws.
enum BarSegment: Equatable, Sendable {
    /// The only bar on its display: everything.
    case whole
    /// Left wing: the first items. Both wings carry both panel widths, so
    /// each can work out where the row is cut without asking the other.
    case leading(width: CGFloat, trailingWidth: CGFloat)
    /// Right wing: what the left wing did not take, then the overflow menu.
    case trailing(width: CGFloat, leadingWidth: CGFloat)
}
