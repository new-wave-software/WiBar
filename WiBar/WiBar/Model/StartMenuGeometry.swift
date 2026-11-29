import CoreGraphics

/// Pure frame math for the start-menu popup (Cocoa coordinates).
///
/// Every frame is clamped to the display: the menu grows with its content, and
/// a long app list on a short display would otherwise run off the top edge (or
/// past the screen's side) where none of it can be reached. The view scrolls
/// whatever does not fit in the height it is given.
enum StartMenuGeometry {
    /// Menu frame above the bar. Classic: flush on the bar's top edge,
    /// pinned to the screen edge. Liquid Glass: floating `startMenuGap`
    /// above the island, pinned to the island's leading/trailing edge.
    ///
    /// `topLimit` is the highest Cocoa y the menu may reach — the screen's
    /// visible top edge, so the menu stays clear of the menu bar. It defaults
    /// to the screen's own top edge. `barLift` is how far the bar is raised
    /// above the screen's bottom edge (a bar sitting on top of the Dock).
    static func frame(size: CGSize, screenFrame: CGRect, barHeight: CGFloat,
                      position: StartMenuPosition, style: BarStyle,
                      topLimit: CGFloat? = nil, barLift: CGFloat = 0) -> CGRect {
        let y = screenFrame.minY + barLift + style.bottomInset + barHeight + style.startMenuGap
        let size = clamped(size, in: screenFrame, from: y,
                           topLimit: topLimit ?? screenFrame.maxY,
                           horizontalInset: style.horizontalInset)
        let x = position == .right
            ? screenFrame.maxX - style.horizontalInset - size.width
            : screenFrame.minX + style.horizontalInset
        return CGRect(origin: CGPoint(x: x, y: y), size: size)
    }

    /// Menu-bar mode: the menu hangs down from `topY`, its leading edge on the
    /// status icon, and is pulled back onto the display when the icon sits too
    /// close to the right edge or the content is taller than the screen.
    static func menuBarFrame(size: CGSize, screenFrame: CGRect,
                             topY: CGFloat, iconMinX: CGFloat) -> CGRect {
        let size = clamped(size, in: screenFrame, from: screenFrame.minY,
                           topLimit: topY, horizontalInset: 0)
        let x = min(max(iconMinX, screenFrame.minX), screenFrame.maxX - size.width)
        return CGRect(x: x, y: topY - size.height, width: size.width, height: size.height)
    }

    /// The largest size a menu anchored at `bottomY` may take.
    static func availableSize(screenFrame: CGRect, bottomY: CGFloat,
                              topLimit: CGFloat, horizontalInset: CGFloat) -> CGSize {
        CGSize(width: max(0, screenFrame.width - 2 * horizontalInset),
               height: max(0, topLimit - bottomY))
    }

    private static func clamped(_ size: CGSize, in screenFrame: CGRect, from bottomY: CGFloat,
                                topLimit: CGFloat, horizontalInset: CGFloat) -> CGSize {
        let limit = availableSize(screenFrame: screenFrame, bottomY: bottomY,
                                  topLimit: topLimit, horizontalInset: horizontalInset)
        return CGSize(width: min(size.width, limit.width),
                      height: min(size.height, limit.height))
    }
}
