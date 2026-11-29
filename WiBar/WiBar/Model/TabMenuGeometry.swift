import CoreGraphics

/// Pure frame math for a window tab's right-click menu (Cocoa coordinates).
///
/// The menu floats just above the bar with its leading edge under the cursor,
/// and is pulled back onto the display when the click is near a side edge or
/// the menu is taller than the space above the bar.
enum TabMenuGeometry {
    /// Gap between the bar's top edge and the menu.
    static let gap: CGFloat = 6
    /// Smallest distance kept between the menu and the display's side edges.
    static let edgeMargin: CGFloat = 4

    /// `topLimit` is the highest Cocoa y the menu may reach: the display's
    /// visible top edge, so the menu stays clear of the menu bar.
    static func frame(size: CGSize, cursorX: CGFloat, barTop: CGFloat,
                      screenFrame: CGRect, topLimit: CGFloat) -> CGRect {
        let minX = screenFrame.minX + edgeMargin
        let maxX = max(minX, screenFrame.maxX - edgeMargin - size.width)
        let x = min(max(cursorX, minX), maxX)
        let y = max(screenFrame.minY, min(barTop + gap, topLimit - size.height))
        return CGRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
    }
}
