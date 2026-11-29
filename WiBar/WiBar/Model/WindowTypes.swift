import Foundation
import CoreGraphics

/// A physical display. `id` is the CGDirectDisplayID. `frame` is in Cocoa coordinates.
/// `visibleFrame` is the frame minus menu bar and Dock — where zoomed windows land.
struct ScreenInfo: Equatable, Hashable, Sendable {
    var id: UInt32
    var frame: CGRect
    var visibleFrame: CGRect

    init(id: UInt32, frame: CGRect, visibleFrame: CGRect? = nil) {
        self.id = id
        self.frame = frame
        self.visibleFrame = visibleFrame ?? frame
    }
}

/// A running app with regular activation policy.
struct AppInfo: Equatable, Sendable {
    var bundleID: String?
    var name: String
    /// App-level hidden state (⌘H or launched hidden). Hidden apps' windows
    /// are absent from the CG on-screen list without being AX-minimized.
    var isHidden: Bool = false
}

/// One entry from CGWindowListCopyWindowInfo. `frame` already flipped to Cocoa coordinates.
struct CGWindowInfo: Equatable, Sendable {
    var windowID: UInt32
    var pid: pid_t
    var frame: CGRect
    var layer: Int
}

/// One window from an app's AX tree. `windowID` is nil when _AXUIElementGetWindow failed.
/// `frame` already flipped to Cocoa coordinates; `.null` when position or size
/// could not be read.
struct AXWindowInfo: Equatable, Sendable {
    var windowID: UInt32?
    var pid: pid_t
    var title: String
    var frame: CGRect
    var isMinimized: Bool
    /// kAXSubroleAttribute, nil when the read failed. Transient popups
    /// (e.g. Chrome's tab hover preview card) report "AXUnknown".
    var subrole: String? = nil
    /// The `AXFullScreen` attribute: true while the window occupies its own
    /// fullscreen Space (green button, browser video fullscreen). False when
    /// the read failed.
    var isFullScreen: Bool = false
}

/// Everything WindowMerge needs, captured at one instant.
struct WindowSnapshot: Sendable {
    var cgWindows: [CGWindowInfo]
    var axWindows: [AXWindowInfo]
    var screens: [ScreenInfo]
    var apps: [pid_t: AppInfo]
    var focusedWindowID: UInt32?
    /// Dock badge labels keyed by bundle ID (e.g. "com.tinyspeck.slackmacgap": "4").
    var badges: [String: String] = [:]
    /// Pids positively confirmed to own no windows at all — the AX window list
    /// was read successfully and came back empty, and the app has no CG window.
    /// An app whose AX tree could not be read (or that was skipped while
    /// unresponsive) is deliberately absent. Only this set may feed destructive
    /// actions such as the start menu's "Close all".
    var windowlessPIDs: Set<pid_t> = []
    /// Pids whose AX tree was skipped (parked after a timeout) or read only
    /// partly this snapshot. Their AX-only windows — minimized ones above all —
    /// are missing from `axWindows` without being gone, so the merge keeps
    /// what it knew about them instead of dropping their tabs.
    var staleAXPIDs: Set<pid_t> = []
}

/// A window as shown on a bar. `id` is the CGWindowID.
struct TrackedWindow: Identifiable, Equatable, Sendable {
    var id: UInt32
    var pid: pid_t
    var bundleID: String?
    var appName: String
    var title: String
    var frame: CGRect
    var screenID: UInt32
    var isMinimized: Bool
    var isFocused: Bool
    /// Raw Dock badge label of the owning app, nil when unbadged.
    var badge: String? = nil
    /// The window fills its display: either AX reports native fullscreen or
    /// its frame covers the screen's full frame (menu bar area included),
    /// which a merely maximized window never does. Always false when minimized.
    var isFullScreen: Bool = false
}
