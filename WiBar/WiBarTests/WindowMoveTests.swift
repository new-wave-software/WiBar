import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct WindowMoveTests {
    /// Global order [1, 9, 2, 3]: ids 1, 2, 3 on screen A; id 9 on screen B at global index 1.
    private var mixed: [TrackedWindow] {
        WindowMerge.merge(snapshot: Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(9, pid: 200, x: 1100), Fix.cg(2), Fix.cg(3, pid: 200),
        ]), previous: [])
    }

    @Test func moveForwardKeepsOtherScreensInPlace() {
        let result = WindowMerge.moving(1, toIndex: 2, on: 1, in: mixed)
        #expect(result.map(\.id) == [2, 9, 3, 1])
    }

    @Test func moveBackward() {
        let result = WindowMerge.moving(3, toIndex: 0, on: 1, in: mixed)
        #expect(result.map(\.id) == [3, 9, 1, 2])
    }

    @Test func indexClampsPastEnd() {
        let result = WindowMerge.moving(1, toIndex: 99, on: 1, in: mixed)
        #expect(result.map(\.id) == [2, 9, 3, 1])
    }

    @Test func indexClampsBelowZero() {
        let result = WindowMerge.moving(2, toIndex: -5, on: 1, in: mixed)
        #expect(result.map(\.id) == [2, 9, 1, 3])
    }

    @Test func unknownIDReturnsInputUnchanged() {
        #expect(WindowMerge.moving(42, toIndex: 0, on: 1, in: mixed).map(\.id) == [1, 9, 2, 3])
    }

    @Test func idOnDifferentScreenIsNoOp() {
        // id 9 exists but lives on screen 2, not screen 1.
        #expect(WindowMerge.moving(9, toIndex: 0, on: 1, in: mixed).map(\.id) == [1, 9, 2, 3])
    }

    @Test func manualOrderSurvivesSubsequentMerge() {
        let snap = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(9, pid: 200, x: 1100), Fix.cg(2), Fix.cg(3, pid: 200),
        ])
        let moved = WindowMerge.moving(1, toIndex: 2, on: 1, in: mixed)
        let remerged = WindowMerge.merge(snapshot: snap, previous: moved)
        #expect(remerged.map(\.id) == [2, 9, 3, 1])
    }

    @Test func newWindowsAppendAfterManualReorder() {
        let moved = WindowMerge.moving(1, toIndex: 2, on: 1, in: mixed)
        let snap = Fix.snapshot(cg: [
            Fix.cg(4, pid: 200), Fix.cg(1), Fix.cg(9, pid: 200, x: 1100),
            Fix.cg(2), Fix.cg(3, pid: 200),
        ])
        let remerged = WindowMerge.merge(snapshot: snap, previous: moved)
        #expect(remerged.map(\.id) == [2, 9, 3, 1, 4])
    }
}
