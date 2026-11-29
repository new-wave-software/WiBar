import Foundation
import CoreGraphics

/// Pure logic behind pin clicks that must end with a window on the clicked
/// screen: where to place a moved window, and which window a watch produced.
/// Cocoa coordinates throughout.
enum PinLaunch {
    /// Frame of `size` centered in `visibleFrame`, size unchanged. Oversized
    /// windows keep their left and top edges inside so the title bar stays
    /// reachable.
    static func placement(size: CGSize, in visibleFrame: CGRect) -> CGRect {
        let x = max(min(visibleFrame.midX - size.width / 2,
                        visibleFrame.maxX - size.width),
                    visibleFrame.minX)
        let y = min(max(visibleFrame.midY - size.height / 2,
                        visibleFrame.minY),
                    visibleFrame.maxY - size.height)
        return CGRect(x: x, y: y, width: size.width, height: size.height)
    }

    /// The window that appeared during a watch: first ID in `after` missing
    /// from `before`; nil when none (windows may also have closed mid-watch).
    ///
    /// `claimed` holds IDs another in-flight request has already taken. Two
    /// quick clicks on the same pin capture the same `before` baseline, so
    /// without this both would claim the first new window and the second
    /// window would be left wherever the app opened it.
    static func newWindowID(before: Set<UInt32>, after: [UInt32],
                            claimed: Set<UInt32> = []) -> UInt32? {
        after.first { !before.contains($0) && !claimed.contains($0) }
    }
}
