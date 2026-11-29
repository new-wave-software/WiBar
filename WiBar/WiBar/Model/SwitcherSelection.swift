import CoreGraphics

/// A navigation step in the switcher grid. Produced on the event-tap thread.
nonisolated enum SwitcherMove: Sendable {
    case next, previous, left, right, up, down
}

/// The switcher's list of windows and which one is highlighted. Selection is
/// held by window ID so a refresh that removes or reorders windows mid-session
/// never shifts the highlight onto a different window.
struct SwitcherSelection: Equatable {
    private(set) var entries: [TrackedWindow]
    private(set) var selectedID: UInt32?

    /// The windows to list, most recent first. Windows the MRU doesn't know
    /// yet go last in tracker order. `.currentDisplay` keeps only `screenID`'s
    /// windows; a nil `screenID` (pointer on no known display) lists all.
    /// `.activeApp` keeps only `activePID`'s windows; nil (no frontmost app)
    /// lists none.
    static func entries(windows: [TrackedWindow], mru: [UInt32], scope: SwitcherScope,
                        screenID: UInt32?, activePID: pid_t?) -> [TrackedWindow] {
        let inScope = windows.filter { window in
            switch scope {
            case .allDisplays: true
            case .currentDisplay: screenID.map { window.screenID == $0 } ?? true
            case .activeApp: window.pid == activePID
            }
        }
        let rank = Dictionary(mru.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        return inScope.enumerated()
            .sorted { lhs, rhs in
                let l = rank[lhs.element.id] ?? mru.count + lhs.offset
                let r = rank[rhs.element.id] ?? mru.count + rhs.offset
                return l < r
            }
            .map(\.element)
    }

    /// The first press lands on the previous window (index 1) only when the
    /// list starts with the focused window; otherwise the user is not in a
    /// listed window and index 0 is the one they last left. `reverse` (⇧ held
    /// on the first press) starts from the end, as Alt+⇧Tab does on Windows.
    init(entries: [TrackedWindow], focusedID: UInt32?, reverse: Bool) {
        self.entries = entries
        if entries.isEmpty {
            selectedID = nil
        } else if reverse {
            selectedID = entries[entries.count - 1].id
        } else if entries.count >= 2, entries[0].id == focusedID {
            selectedID = entries[1].id
        } else {
            selectedID = entries[0].id
        }
    }

    var selectedIndex: Int? {
        guard let selectedID else { return nil }
        return entries.firstIndex { $0.id == selectedID }
    }

    var selectedWindow: TrackedWindow? {
        guard let index = selectedIndex else { return nil }
        return entries[index]
    }

    /// Tab/⇧Tab and ←/→ step one and wrap; ↑/↓ step a row and stay put when
    /// the target row has no tile there.
    mutating func move(_ move: SwitcherMove, columns: Int) {
        guard let index = selectedIndex else { return }
        let count = entries.count
        let target: Int
        switch move {
        case .next, .right: target = (index + 1) % count
        case .previous, .left: target = (index - 1 + count) % count
        case .down: target = index + max(1, columns)
        case .up: target = index - max(1, columns)
        }
        guard entries.indices.contains(target) else { return }
        selectedID = entries[target].id
    }

    mutating func select(_ id: UInt32) {
        guard entries.contains(where: { $0.id == id }) else { return }
        selectedID = id
    }

    /// A tracker refresh during the session. The selected window keeps the
    /// highlight if it still exists; otherwise the tile now at its old
    /// position (clamped to the end) takes it.
    mutating func replaceEntries(_ newEntries: [TrackedWindow]) {
        let oldIndex = selectedIndex
        entries = newEntries
        if let selectedID, newEntries.contains(where: { $0.id == selectedID }) { return }
        guard !newEntries.isEmpty else {
            selectedID = nil
            return
        }
        selectedID = newEntries[min(oldIndex ?? 0, newEntries.count - 1)].id
    }
}

/// Tile-grid metrics for the switcher overlay, in points.
enum SwitcherGrid {
    static let tileWidth: CGFloat = 120
    static let tileHeight: CGFloat = 110
    static let spacing: CGFloat = 8
    static let padding: CGFloat = 14

    /// How many tiles fit in one row of `availableWidth`; never more than
    /// there are tiles, never fewer than one.
    static func columns(count: Int, availableWidth: CGFloat) -> Int {
        let fit = Int((availableWidth - 2 * padding + spacing) / (tileWidth + spacing))
        return max(1, min(count, fit))
    }
}
