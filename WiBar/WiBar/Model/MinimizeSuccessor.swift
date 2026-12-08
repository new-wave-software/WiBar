import Foundation

/// Picks the window that takes focus when the focused window is minimized.
///
/// Left alone, macOS hands focus to another window of the same app and
/// raises it over whatever was actually underneath. The taskbar instead
/// reveals what the minimized window was covering: the topmost remaining
/// window on its display, or on any display when that one is left empty.
enum MinimizeSuccessor {
    /// The window to focus before `minimizing` goes away, nil when macOS's
    /// own choice is already right: none of the windows has focus, nothing
    /// else is on screen, or the next window down belongs to the same app.
    /// `stackingOrder` is front-to-back window IDs (CG order).
    static func window(after minimizing: [TrackedWindow], stackingOrder: [UInt32],
                       windows: [TrackedWindow]) -> TrackedWindow? {
        guard let focused = minimizing.first(where: \.isFocused) else { return nil }
        let leaving = Set(minimizing.map(\.id))
        let byID = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let remaining = stackingOrder.compactMap { byID[$0] }
            .filter { !leaving.contains($0.id) && !$0.isMinimized }
        guard let next = remaining.first(where: { $0.screenID == focused.screenID }) ?? remaining.first,
              next.pid != focused.pid else { return nil }
        return next
    }
}
