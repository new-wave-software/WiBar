import CoreGraphics

/// Derives the Dock's height from screen geometry. The Dock reserves space
/// only on the display it currently occupies, and only while visible; with the
/// Dock at the bottom that reserved space is the gap between a screen's frame
/// and its visible frame (the menu bar only affects the top edge).
enum DockMetrics {
    /// Largest bottom gap across screens, or nil when no screen has one
    /// (Dock hidden or pinned to a side).
    static func dockHeight(screens: [(frame: CGRect, visibleFrame: CGRect)]) -> CGFloat? {
        let gap = screens.map { $0.visibleFrame.minY - $0.frame.minY }.max() ?? 0
        return gap > 0 ? gap : nil
    }
}
