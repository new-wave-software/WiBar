import Foundation

/// Which displays should drop their bar because a fullscreen window is
/// showing on them. Pure logic; BarController orders the panels out.
enum FullScreenHide {
    static func hiddenScreens(windows: [TrackedWindow]) -> Set<UInt32> {
        Set(windows.filter { $0.isFullScreen && !$0.isMinimized }.map(\.screenID))
    }
}
