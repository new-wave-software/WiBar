import AppKit
import Observation

/// Applies tiling: computes slot frames, writes them through WindowActions
/// and keeps the ledger of which window sits in which slot. The ledger is
/// what the bars read to draw a display's tile group. One instance for the
/// app, fed after every tracker refresh by AppDelegate.
@Observable @MainActor
final class TileManager {
    static let shared = TileManager()

    /// Window ID → its tile. Includes windows on other desktops, which the
    /// tracker does not list; everything shown or planned is filtered through
    /// the tracker's current windows first.
    private(set) var entries: [UInt32: TileEntry] = [:]
    @ObservationIgnored private var windows: [TrackedWindow] = []
    @ObservationIgnored private var barTops: [UInt32: CGFloat] = [:]

    /// A window the Maximize shortcut filled its display with.
    private struct Maximized {
        /// The frame the window actually took.
        var frame: CGRect
        /// Where it was before; Restore puts it back.
        var restore: CGRect?
        /// The display it fills; `restore` lies on the same one.
        var screenID: UInt32
        var pid: Int32
        var appliedAt: TimeInterval
    }

    /// Window ID → its maximized state. Not persisted, and never shown on the
    /// bars: it only lets the shortcuts restore what they maximized.
    @ObservationIgnored private var maximized: [UInt32: Maximized] = [:]

    private init() {
        guard let data = UserDefaults.standard.data(forKey: Tiling.entriesStorageKey),
              let stored = try? JSONDecoder().decode([UInt32: TileEntry].self, from: data)
        else { return }
        // Entries from a previous run never get their grace period back.
        entries = stored.mapValues { entry in
            var entry = entry
            entry.confirmed = true
            return entry
        }
    }

    private static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: Tiling.enabledStorageKey) as? Bool ?? Tiling.enabledDefault
    }

    private static var gap: CGFloat {
        CGFloat(UserDefaults.standard.integer(forKey: Tiling.gapStorageKey))
    }

    private static var now: TimeInterval { ProcessInfo.processInfo.systemUptime }

    // MARK: - Reading

    func slot(for window: TrackedWindow) -> TileSlot? {
        guard let entry = entries[window.id], entry.screenID == window.screenID else { return nil }
        return entry.slot
    }

    /// Slots of the tiled windows currently on `screenID`'s bar.
    func slots(on screenID: UInt32) -> [UInt32: TileSlot] {
        var result: [UInt32: TileSlot] = [:]
        for window in windows where window.screenID == screenID {
            if let slot = slot(for: window) { result[window.id] = slot }
        }
        return result
    }

    /// `window` as WiBar last placed it, while the tracker has not caught up:
    /// a shortcut pressed again right after one that sent the window to
    /// another display must act on it there, not where it was.
    func settled(_ window: TrackedWindow) -> TrackedWindow {
        var window = window
        if let entry = entries[window.id], !entry.confirmed {
            window.screenID = entry.screenID
            window.frame = entry.frame
        } else if let state = maximized[window.id], state.screenID != window.screenID,
                  Self.now - state.appliedAt < TileLedger.grace {
            window.screenID = state.screenID
            window.frame = state.frame
        }
        return window
    }

    // MARK: - Refresh

    /// Called after every tracker refresh: forgets windows that left their
    /// slot, and re-applies slots whose tile area or gap changed.
    func reconcile(windows: [TrackedWindow], barTops: [UInt32: CGFloat]) {
        self.windows = windows
        self.barTops = barTops
        guard !entries.isEmpty || !maximized.isEmpty else { return }
        let running = Set(NSWorkspace.shared.runningApplications.map(\.processIdentifier))
        pruneMaximized(windows: windows, runningPIDs: running)
        let kept = TileLedger.reconciled(entries, windows: windows,
                                         runningPIDs: running, now: Self.now)
        if kept != entries {
            entries = kept
            save()
        }
        guard Self.isEnabled else { return }
        let gap = Self.gap
        for window in windows where !window.isMinimized {
            guard let entry = entries[window.id], entry.confirmed,
                  let area = area(for: entry.screenID),
                  !area.approximatelyEquals(entry.area, tolerance: 1) || entry.gap != gap
            else { continue }
            apply(entry.slot, to: window, on: entry.screenID, area: area)
        }
    }

    // MARK: - Actions

    /// Tiles `window` into the free space of its display at `size`.
    func tile(_ window: TrackedWindow, size: TileSize) {
        let others = slots(on: window.screenID).filter { $0.key != window.id }
        let slot = TilePlanner.freeSlot(of: size, occupied: Array(others.values),
                                        current: slot(for: window))
        tile(window, in: slot)
    }

    /// Tiles `window` into `slot` on display `screenID` (its own unless
    /// given); tiles in the way swap, move over or leave the group
    /// (TilePlanner.place).
    func tile(_ window: TrackedWindow, in slot: TileSlot, on screenID: UInt32? = nil) {
        let screenID = screenID ?? window.screenID
        guard let area = area(for: screenID) else { return }
        let before = slots(on: screenID)
        let plan = TilePlanner.place(window.id, in: slot, assignments: before)
        for id in plan.evicted { entries[id] = nil }
        // A minimized window is restored first: some apps ignore a frame
        // written to a window sitting in the Dock.
        WindowActions.focus(window)
        for (id, newSlot) in plan.assignments where id == window.id || before[id] != newSlot {
            guard let target = id == window.id ? window : windows.first(where: { $0.id == id })
            else { continue }
            apply(newSlot, to: target, on: screenID, area: area)
        }
        save()
    }

    /// Maximized by the shortcut, or filling its display's tile area however
    /// it got there (zoomed, dragged out, maximized before WiBar started).
    func isMaximized(_ window: TrackedWindow) -> Bool {
        maximized[window.id] != nil || fillsDisplay(window)
    }

    /// Fills the tile area of display `screenID` (the window's own unless
    /// given) with `window`, taking it out of its slot. A window that refuses
    /// the frame is left as it was.
    func maximize(_ window: TrackedWindow, on screenID: UInt32? = nil) {
        let screenID = screenID ?? window.screenID
        guard let area = area(for: screenID) else { return }
        let restore = restoreFrame(for: window, on: screenID)
        guard WindowActions.setFrame(window, to: area) == .applied else { return }
        if entries.removeValue(forKey: window.id) != nil { save() }
        maximized[window.id] = Maximized(frame: WindowActions.liveFrame(of: window) ?? area,
                                         restore: restore, screenID: screenID,
                                         pid: window.pid, appliedAt: Self.now)
    }

    /// Puts a maximized or tiled window back where it was before. A
    /// maximized window WiBar has no earlier frame for takes a centred
    /// default one. The saved frame is kept when the app never saw the write
    /// (it is not answering), so the shortcut can be pressed again.
    func restore(_ window: TrackedWindow) {
        if entries[window.id] != nil {
            untile(window)
            return
        }
        let state = maximized[window.id]
        guard state != nil || fillsDisplay(window) else { return }
        let frame = state?.restore
            ?? area(for: state?.screenID ?? window.screenID).map(Tiling.defaultRestoreFrame)
        if let frame, WindowActions.setFrame(window, to: frame) == .unreachable { return }
        maximized[window.id] = nil
    }

    /// Sends `window` to another display. A tiled window takes the same slot
    /// there and a maximized one fills it; any other keeps its relative
    /// position and proportional size.
    func move(_ window: TrackedWindow, to screen: NSScreen) {
        guard let targetID = screen.displayID, targetID != window.screenID else { return }
        if let slot = slot(for: window) {
            tile(window, in: slot, on: targetID)
        } else if isMaximized(window) {
            maximize(window, on: targetID)
        } else {
            WindowActions.move(window, to: screen)
        }
    }

    /// Takes `window` out of its slot and puts it back where it was. It
    /// stays tiled when the app never saw the write, so nothing is lost
    /// while an app is not answering.
    func untile(_ window: TrackedWindow) {
        guard let entry = entries[window.id] else { return }
        if let frame = entry.restoreFrame,
           WindowActions.setFrame(window, to: frame) == .unreachable { return }
        entries[window.id] = nil
        save()
    }

    func untileAll(on screenID: UInt32) {
        let ids = slots(on: screenID).keys
        for window in windows where ids.contains(window.id) { untile(window) }
    }

    /// A click on a group member: brings every window of the group forward,
    /// the clicked one last so it ends up focused. Clicking the member that
    /// already has focus minimizes the whole group instead, mirroring a
    /// plain tab.
    func activate(_ window: TrackedWindow, in group: [TrackedWindow]) {
        WindowActions.afterAnimations(of: group) { [self] in activateNow(window, in: group) }
    }

    private func activateNow(_ window: TrackedWindow, in group: [TrackedWindow]) {
        // Decided on live state: the tracked focus flag outlives the
        // minimize animation and lags behind a restore.
        if WindowActions.hasFocusNow(window) {
            WindowActions.minimize(group, focusedID: window.id)
            return
        }
        for other in group where other.id != window.id { WindowActions.focus(other) }
        // App activations are requests; give the earlier ones a beat so the
        // clicked window's is the one that lands last.
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(60))
            WindowActions.focus(window)
        }
    }

    // MARK: - Internals

    private func area(for screenID: UInt32) -> CGRect? {
        guard let screen = NSScreen.screens.first(where: { $0.displayID == screenID }) else { return nil }
        return Tiling.area(visibleFrame: screen.visibleFrame, barTop: barTops[screenID])
    }

    private func visibleFrame(of screenID: UInt32) -> CGRect? {
        NSScreen.screens.first(where: { $0.displayID == screenID })?.visibleFrame
    }

    /// The window is not tiled and covers its display's tile area.
    private func fillsDisplay(_ window: TrackedWindow) -> Bool {
        guard entries[window.id] == nil, window.frame.isUsableWindowFrame, !window.isFullScreen,
              let area = area(for: window.screenID) else { return false }
        return Tiling.fills(window.frame, area: area)
    }

    /// `frame`, saved on display `source`, as the same relative place on
    /// display `target`: a window sent to another display is restored there,
    /// not back where it came from.
    private func carried(_ frame: CGRect?, from source: UInt32, to target: UInt32) -> CGRect? {
        guard let frame, source != target,
              let from = visibleFrame(of: source), let to = visibleFrame(of: target)
        else { return frame }
        return WindowMove.movedFrame(for: frame, from: ScreenInfo(id: source, frame: from),
                                     to: ScreenInfo(id: target, frame: to)) ?? frame
    }

    /// The frame Restore should give `window` once it is tiled or maximized
    /// on display `screenID`: the one already saved for it, else where it is
    /// now. A window that already fills its display has no earlier frame.
    private func restoreFrame(for window: TrackedWindow, on screenID: UInt32) -> CGRect? {
        if let entry = entries[window.id] {
            return carried(entry.restoreFrame, from: entry.screenID, to: screenID)
        }
        if let state = maximized[window.id] {
            return carried(state.restore, from: state.screenID, to: screenID)
        }
        guard !fillsDisplay(window) else { return nil }
        let current = window.frame.isUsableWindowFrame ? window.frame : WindowActions.liveFrame(of: window)
        return carried(current, from: window.screenID, to: screenID)
    }

    /// Writes the slot's frame on display `screenID` and records what the
    /// window actually took. A window that refuses (fixed size, unresponsive
    /// app) is left untiled; one that was maximized stays so.
    private func apply(_ slot: TileSlot, to window: TrackedWindow, on screenID: UInt32, area: CGRect) {
        let gap = Self.gap
        let target = slot.frame(in: area, gap: gap)
        let restore = restoreFrame(for: window, on: screenID)
        guard WindowActions.setFrame(window, to: target) == .applied else {
            entries[window.id] = nil
            return
        }
        maximized[window.id] = nil
        var actual = WindowActions.liveFrame(of: window) ?? target
        // An app clamped to a minimum size overshoots its slot; keep it on
        // the display and above the bar.
        let fitted = Tiling.fitted(actual, in: area)
        if !fitted.approximatelyEquals(actual, tolerance: 1),
           WindowActions.setFrame(window, to: fitted) == .applied {
            actual = WindowActions.liveFrame(of: window) ?? fitted
        }
        entries[window.id] = TileEntry(slot: slot, screenID: screenID, pid: window.pid,
                                       frame: actual, area: area, gap: gap,
                                       restoreFrame: restore, appliedAt: Self.now,
                                       confirmed: false)
    }

    /// Forgets maximized windows the user has since moved or resized (after
    /// the same grace period tiles get) and those whose app quit.
    private func pruneMaximized(windows: [TrackedWindow], runningPIDs: Set<Int32>) {
        guard !maximized.isEmpty else { return }
        let byID = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let now = Self.now
        maximized = maximized.filter { id, state in
            guard runningPIDs.contains(state.pid) else { return false }
            guard let window = byID[id], window.frame.isUsableWindowFrame else { return true }
            return window.frame.approximatelyEquals(state.frame, tolerance: TileLedger.tolerance)
                || now - state.appliedAt < TileLedger.grace
        }
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        UserDefaults.standard.set(data, forKey: Tiling.entriesStorageKey)
    }
}
