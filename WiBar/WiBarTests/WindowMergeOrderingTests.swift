import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct MergeMinimizedTests {
    @Test func minimizedWindowIsIncluded() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, title: "Sleepy", minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.count == 1)
        #expect(result[0].id == 7)
        #expect(result[0].isMinimized == true)
        #expect(result[0].title == "Sleepy")
        #expect(result[0].isFocused == false)
    }

    @Test func minimizedWithoutWindowIDIsSkipped() {
        let snap = Fix.snapshot(ax: [Fix.ax(nil, title: "Ghost", minimized: true)])
        #expect(WindowMerge.merge(snapshot: snap, previous: []).isEmpty)
    }

    /// The fallback chain applies only when the AX frame overlaps no screen
    /// (frame-based attribution wins otherwise — see MergeMinimizedScreenTests).
    static let offscreen = CGRect(x: 5000, y: 5000, width: 400, height: 300)

    @Test func minimizedKeepsPreviouslyKnownScreen() {
        let prev = [TrackedWindow(id: 7, pid: 100, bundleID: nil, appName: "Alpha", title: "T",
                                  frame: .zero, screenID: 2, isMinimized: false, isFocused: false)]
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: Self.offscreen, minimized: true)])
        #expect(WindowMerge.merge(snapshot: snap, previous: prev)[0].screenID == 2)
    }

    @Test func unknownMinimizedFallsBackToAppsVisibleWindowScreenThenFirstScreen() {
        // Alpha has a visible window on screen B → minimized sibling follows it.
        let snap1 = Fix.snapshot(cg: [Fix.cg(1, x: 1100)],
                                 ax: [Fix.ax(7, frame: Self.offscreen, minimized: true)])
        #expect(WindowMerge.merge(snapshot: snap1, previous: []).first { $0.id == 7 }?.screenID == 2)
        // No visible sibling → first screen.
        let snap2 = Fix.snapshot(ax: [Fix.ax(7, frame: Self.offscreen, minimized: true)])
        #expect(WindowMerge.merge(snapshot: snap2, previous: [])[0].screenID == 1)
    }

    @Test func visibleWindowIsNotDuplicatedAsMinimized() {
        // Same windowID appears in CG list and (stale) AX-minimized — visible wins.
        let snap = Fix.snapshot(cg: [Fix.cg(1)], ax: [Fix.ax(1, title: "X", minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.count == 1)
        #expect(result[0].isMinimized == false)
    }
}

struct MergeOrderingTests {
    private func track(_ merged: [TrackedWindow]) -> [UInt32] { merged.map(\.id) }

    @Test func survivorsKeepOrderNewOnesAppend() {
        let snapA = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)])
        let first = WindowMerge.merge(snapshot: snapA, previous: [])
        #expect(track(first) == [1, 2])
        // Next refresh: CG reports front-to-back order 3, 2, 1 — 3 is new.
        let snapB = Fix.snapshot(cg: [Fix.cg(3), Fix.cg(2, pid: 200), Fix.cg(1)])
        let second = WindowMerge.merge(snapshot: snapB, previous: first)
        #expect(track(second) == [1, 2, 3])
    }

    @Test func windowMovedToOtherScreenIsAppended() {
        let snapA = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)])
        let first = WindowMerge.merge(snapshot: snapA, previous: [])
        // Window 1 moves to screen B — the tab follows once the frame settles.
        let snapB = Fix.snapshot(cg: [Fix.cg(1, x: 1100), Fix.cg(2, pid: 200)])
        let settling = WindowMerge.merge(snapshot: snapB, previous: first)
        let second = WindowMerge.merge(snapshot: snapB, previous: settling)
        #expect(track(second) == [2, 1])
        #expect(second[1].screenID == 2)
    }

    @Test func titleChangeDoesNotReorder() {
        let snapA = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)],
                                 ax: [Fix.ax(1, title: "One")])
        let first = WindowMerge.merge(snapshot: snapA, previous: [])
        let snapB = Fix.snapshot(cg: [Fix.cg(2, pid: 200), Fix.cg(1)],
                                 ax: [Fix.ax(1, title: "One — edited")])
        let second = WindowMerge.merge(snapshot: snapB, previous: first)
        #expect(track(second) == [1, 2])
        #expect(second[0].title == "One — edited")
    }

    @Test func newMinimizedWindowsAppendAfterNewVisibleOnes() {
        let prev = WindowMerge.merge(snapshot: Fix.snapshot(cg: [Fix.cg(1)]), previous: [])
        let snap = Fix.snapshot(cg: [Fix.cg(2, pid: 200), Fix.cg(1)],
                                ax: [Fix.ax(7, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: prev)
        #expect(track(result) == [1, 2, 7])
    }
}
