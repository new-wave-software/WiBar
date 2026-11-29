import CoreGraphics

/// Dock-style auto-hide mode chosen in Settings. Raw 0 = off so an unset
/// UserDefaults integer (0) decodes to the default.
enum BarAutoHide: Int, CaseIterable, Sendable {
    case off = 0
    case secondaryDisplays = 1
    case allDisplays = 2

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "barAutoHideMode"

    /// Height of the strip left visible while the bar is hidden.
    static let hiddenStripHeight: CGFloat = 2

    /// Start-menu "Hide WiBar" toggle: any active auto-hide mode turns off
    /// (bar shown everywhere); off turns on for every display.
    func toggledAllDisplays() -> BarAutoHide {
        self == .off ? .allDisplays : .off
    }

    /// Whether the bar on a given screen auto-hides in this mode.
    func hides(isPrimary: Bool) -> Bool {
        switch self {
        case .off: false
        case .secondaryDisplays: !isPrimary
        case .allDisplays: true
        }
    }

    /// Bar frame when fully visible. Classic: pinned flush to the screen's
    /// bottom edge, full width. Liquid Glass: a floating island inset from
    /// the side and bottom edges. `lift` raises the bar above the screen's
    /// bottom edge, to clear a Dock it sits on top of.
    static func revealedFrame(screenFrame: CGRect, height: CGFloat,
                              style: BarStyle, lift: CGFloat = 0) -> CGRect {
        CGRect(x: screenFrame.minX + style.horizontalInset,
               y: screenFrame.minY + lift + style.bottomInset,
               width: screenFrame.width - 2 * style.horizontalInset,
               height: height)
    }

    /// Bar frame when hidden: shifted below the screen edge so only
    /// `hiddenStripHeight` of the bar's top remains visible, regardless of
    /// the style's bottom inset.
    static func hiddenFrame(screenFrame: CGRect, height: CGFloat,
                            style: BarStyle) -> CGRect {
        hiddenFrame(for: revealedFrame(screenFrame: screenFrame, height: height, style: style),
                    style: style, lifted: false)
    }

    /// Hidden counterpart of any revealed bar frame (a full bar or one wing).
    /// A bar on the screen's bottom edge slides below it. A lifted bar has
    /// the Dock underneath, so it cannot slide anywhere: its panel shrinks to
    /// the strip instead, resting on the edge it was lifted to.
    /// `bottomInset` is the gap under the revealed frame when it is not the
    /// style's own (a wing lined up with the Dock).
    static func hiddenFrame(for revealed: CGRect, style: BarStyle, lifted: Bool,
                            bottomInset: CGFloat? = nil) -> CGRect {
        guard lifted else {
            return revealed.offsetBy(
                dx: 0, dy: -(revealed.height + (bottomInset ?? style.bottomInset) - hiddenStripHeight))
        }
        return CGRect(x: revealed.minX, y: revealed.minY - style.bottomInset,
                      width: revealed.width, height: hiddenStripHeight)
    }
}
