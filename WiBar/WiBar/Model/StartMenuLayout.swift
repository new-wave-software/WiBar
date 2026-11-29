import CoreGraphics

/// Column widths for the start menu, and the width the menu asks for on a
/// given display. The menu is four columns wide by design; on a display too
/// narrow for the preferred layout the fixed columns scale down together
/// rather than pushing the last column off the screen.
enum StartMenuLayout {
    /// Width the menu uses whenever the display allows it.
    static let preferredWidth: CGFloat = 880

    struct Columns: Equatable, Sendable {
        var apps: CGFloat
        var places: CGFloat
        var noWindows: CGFloat
    }

    /// Column widths at `preferredWidth`; the open-apps column takes the rest.
    static let preferredColumns = Columns(apps: 264, places: 192, noWindows: 180)
    /// Below these the columns stop shrinking and their content truncates.
    static let minimumColumns = Columns(apps: 160, places: 120, noWindows: 120)

    /// The menu's width on a display offering `available` points. A
    /// non-positive value means "unknown" and yields the preferred width.
    static func width(available: CGFloat) -> CGFloat {
        guard available > 0 else { return preferredWidth }
        return min(preferredWidth, available)
    }

    /// Fixed column widths for a menu of `width`, scaled proportionally from
    /// the preferred layout and floored per column.
    static func columns(forWidth width: CGFloat) -> Columns {
        let scale = max(0, min(1, width / preferredWidth))
        return Columns(
            apps: max(minimumColumns.apps, preferredColumns.apps * scale),
            places: max(minimumColumns.places, preferredColumns.places * scale),
            noWindows: max(minimumColumns.noWindows, preferredColumns.noWindows * scale))
    }
}
