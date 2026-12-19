import Foundation

/// Decides when the app of a window coming back from the Dock is activated.
///
/// Activating an app brings its main window forward. While a window is still
/// on its way out of the Dock the app's main window is another one — so
/// activating a background app at that point lifts one of its other windows
/// over whatever the user was looking at, when only the restored window was
/// asked for. Such an app is activated after the animation, once the restored
/// window can be made its main one.
enum RestoreActivation: Equatable {
    /// Activate at once: nothing else of the app can come forward.
    case now
    /// Activate once the window is out of the Dock.
    case afterAnimation

    /// `frontPID` is the frontmost app; `windows` the tracked windows.
    static func timing(restoring window: TrackedWindow, frontPID: pid_t?,
                       windows: [TrackedWindow]) -> RestoreActivation {
        // An app that is already in front has nothing left to bring forward.
        guard frontPID != window.pid else { return .now }
        let hasOthersOnScreen = windows.contains {
            $0.pid == window.pid && $0.id != window.id && !$0.isMinimized
        }
        return hasOthersOnScreen ? .afterAnimation : .now
    }
}
