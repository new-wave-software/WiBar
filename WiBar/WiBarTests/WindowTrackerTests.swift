import Testing
import Foundation
import CoreGraphics
@testable import WiBar

@MainActor
private final class FakeSource: WindowSource {
    var next: WindowSnapshot = WindowSnapshot(cgWindows: [], axWindows: [], screens: Fix.screens,
                                              apps: Fix.apps, focusedWindowID: nil)
    func snapshot() -> WindowSnapshot { next }
}

@MainActor
struct WindowTrackerTests {
    @Test func refreshPublishesMergedWindows() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200, x: 1100)])
        let tracker = WindowTracker(source: source)
        #expect(tracker.windows.isEmpty)
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 2])
    }

    @Test func windowsOnFiltersByScreen() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200, x: 1100)])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        #expect(tracker.windows(on: 1).map(\.id) == [1])
        #expect(tracker.windows(on: 2).map(\.id) == [2])
    }

    @Test func refreshUsesPreviousStateForOrdering() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        source.next = Fix.snapshot(cg: [Fix.cg(3), Fix.cg(2, pid: 200), Fix.cg(1)])
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 2, 3])
    }

    @Test func sortByAppGroupsAndSurvivesRefresh() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3), Fix.cg(4, pid: 200),
        ])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        tracker.sortByApp()
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
    }

    @Test func moveReordersAndSurvivesRefresh() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3)])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        tracker.move(1, toIndex: 2, on: 1)
        #expect(tracker.windows(on: 1).map(\.id) == [2, 3, 1])
        tracker.refresh()
        #expect(tracker.windows(on: 1).map(\.id) == [2, 3, 1])
    }

    @Test func groupsByAppOnRefreshWhenEnabled() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3), Fix.cg(4, pid: 200),
        ])
        let tracker = WindowTracker(source: source)
        tracker.groupsByApp = true
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
    }

    @Test func newWindowLandsInsideItsAppGroup() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)])
        let tracker = WindowTracker(source: source)
        tracker.groupsByApp = true
        tracker.refresh()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3)])
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 3, 2])
    }

    @Test func crossGroupMoveSnapsBackWithinGroupMoveSticks() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(3), Fix.cg(2, pid: 200), Fix.cg(4, pid: 200),
        ])
        let tracker = WindowTracker(source: source)
        tracker.groupsByApp = true
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
        // Drop Alpha window 1 at the very end: it must snap back into the
        // alpha group (landing at the group's end).
        tracker.move(1, toIndex: 3, on: 1)
        #expect(tracker.windows.map(\.id) == [3, 1, 2, 4])
        // Reorder inside the beta group: sticks.
        tracker.move(2, toIndex: 3, on: 1)
        #expect(tracker.windows.map(\.id) == [3, 1, 4, 2])
    }

    @Test func enablingMidSessionRegroupsImmediately() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3), Fix.cg(4, pid: 200),
        ])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        #expect(tracker.windows.map(\.id) == [1, 2, 3, 4])
        tracker.groupsByApp = true
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
    }

    @Test func disablingKeepsOrderAndRestoresManualMoves() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3), Fix.cg(4, pid: 200),
        ])
        let tracker = WindowTracker(source: source)
        tracker.groupsByApp = true
        tracker.refresh()
        tracker.groupsByApp = false
        #expect(tracker.windows.map(\.id) == [1, 3, 2, 4])
        tracker.move(1, toIndex: 3, on: 1)
        #expect(tracker.windows.map(\.id) == [3, 2, 4, 1])
    }

    /// A frame in flight defers the tab's screen change; the tracker must
    /// re-check on its own, without waiting for the next system event.
    @Test func deferredScreenChangeSettlesWithoutAnotherEvent() async throws {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1)])
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        #expect(tracker.windows.map(\.screenID) == [1])
        // Window is now on screen B — first sighting only defers the move.
        source.next = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        tracker.refresh()
        #expect(tracker.windows.map(\.screenID) == [1])
        try await Task.sleep(for: .milliseconds(500))
        #expect(tracker.windows.map(\.screenID) == [2])
    }

    @Test func mruSeededAndFollowsFocus() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(2, pid: 200), Fix.cg(1)], focused: 1)
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        #expect(tracker.mru.ids == [1, 2])
        source.next = Fix.snapshot(cg: [Fix.cg(2, pid: 200), Fix.cg(1)], focused: 2)
        tracker.refresh()
        #expect(tracker.mru.ids == [2, 1])
        #expect(tracker.focusedWindowID == 2)
    }

    @Test func noteFocusedBumps() {
        let source = FakeSource()
        source.next = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)], focused: 1)
        let tracker = WindowTracker(source: source)
        tracker.refresh()
        tracker.noteFocused(2)
        #expect(tracker.mru.ids.first == 2)
        #expect(tracker.focusedWindowID == 2)
    }
}
