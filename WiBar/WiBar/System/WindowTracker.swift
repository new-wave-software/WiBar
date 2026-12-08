import Foundation
import Observation

@MainActor
protocol WindowSource {
    func snapshot() -> WindowSnapshot
}

/// Source of truth for all bars. Refreshed by WindowEventMonitor.
@Observable @MainActor
final class WindowTracker {
    private(set) var windows: [TrackedWindow] = []
    /// Pids confirmed to own no windows at all (see `WindowSnapshot.windowlessPIDs`).
    /// Kept separate from `windows` because "no tab on any bar" is a much
    /// weaker statement than "no windows anywhere".
    private(set) var windowlessPIDs: Set<pid_t> = []
    /// Most-recently-used window order for the window switcher. Ignored by
    /// observation so bars don't re-render on every focus change.
    @ObservationIgnored private(set) var mru = WindowMRU()
    @ObservationIgnored private(set) var focusedWindowID: UInt32?
    /// On-screen window IDs front to back (CG order), as of the last refresh.
    @ObservationIgnored private(set) var stackingOrder: [UInt32] = []
    @ObservationIgnored private let source: WindowSource
    @ObservationIgnored private var settleRefresh: Task<Void, Never>?
    private static let settleDelayMilliseconds = 250

    /// When on, every published list is normalized with
    /// WindowMerge.groupedByApp; enabling it regroups immediately.
    var groupsByApp = false {
        didSet {
            if groupsByApp { windows = WindowMerge.groupedByApp(windows) }
        }
    }

    init(source: WindowSource) {
        self.source = source
    }

    func refresh() {
        let snapshot = source.snapshot()
        let merged = WindowMerge.merge(snapshot: snapshot, previous: windows)
        windowlessPIDs = snapshot.windowlessPIDs
        publish(merged)
        mru = mru.updated(windowIDs: windows.map(\.id),
                          stackingOrder: snapshot.cgWindows.map(\.windowID),
                          focusedID: snapshot.focusedWindowID)
        focusedWindowID = snapshot.focusedWindowID
        stackingOrder = snapshot.cgWindows.map(\.windowID)
        if WindowMerge.hasDeferredScreenChange(windows, screens: snapshot.screens) {
            scheduleSettleRefresh()
        }
    }

    /// A tab whose window has crossed to another display waits for the frame to
    /// settle before it follows. The gesture that moved it may send no further
    /// AX event, so re-check soon rather than after the 1.5 s fallback timer.
    private func scheduleSettleRefresh() {
        guard settleRefresh == nil else { return }
        settleRefresh = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(Self.settleDelayMilliseconds))
            guard let self, !Task.isCancelled else { return }
            settleRefresh = nil
            refresh()
        }
    }

    func move(_ id: UInt32, toIndex index: Int, on screenID: UInt32) {
        publish(WindowMerge.moving(id, toIndex: index, on: screenID, in: windows))
    }

    func reorder(_ ids: [UInt32], on screenID: UInt32) {
        publish(WindowMerge.reordering(ids, on: screenID, in: windows))
    }

    func sortByApp() {
        windows = WindowMerge.groupedByApp(windows)
    }

    /// The switcher focused `id`; record it now rather than waiting for the
    /// AX notification's debounced refresh, so a second quick switch flips back.
    func noteFocused(_ id: UInt32) {
        mru = mru.bumped(id)
        focusedWindowID = id
    }

    func windows(on screenID: UInt32) -> [TrackedWindow] {
        windows.filter { $0.screenID == screenID }
    }

    private func publish(_ list: [TrackedWindow]) {
        windows = groupsByApp ? WindowMerge.groupedByApp(list) : list
    }
}
