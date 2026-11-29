import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct WindowGroupTests {
    /// Bare TrackedWindow: grouping only looks at id/pid/bundleID/screenID.
    private func tw(_ id: UInt32, pid: pid_t, bundleID: String?,
                    screen: UInt32 = 1) -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: bundleID, appName: "App\(pid)",
                      title: "W\(id)", frame: .zero, screenID: screen,
                      isMinimized: false, isFocused: false)
    }

    private func alpha(_ id: UInt32, screen: UInt32 = 1) -> TrackedWindow {
        tw(id, pid: 100, bundleID: "com.example.alpha", screen: screen)
    }

    private func beta(_ id: UInt32, screen: UInt32 = 1) -> TrackedWindow {
        tw(id, pid: 200, bundleID: "com.example.beta", screen: screen)
    }

    @Test func interleavedWindowsGroupInFirstAppearanceOrder() {
        let input = [alpha(1), beta(2), alpha(3), beta(4)]
        #expect(WindowMerge.groupedByApp(input).map(\.id) == [1, 3, 2, 4])
    }

    @Test func withinAppRelativeOrderIsPreserved() {
        let input = [beta(4), alpha(1), beta(2), alpha(3)]
        #expect(WindowMerge.groupedByApp(input).map(\.id) == [4, 2, 1, 3])
    }

    @Test func screensGroupIndependentlyAndKeepTheirSlots() {
        // Screen 1 items at global indices 0,2,3; screen 2 items at 1,4.
        let input = [alpha(1), beta(9, screen: 2), beta(2), alpha(3),
                     alpha(8, screen: 2)]
        // Screen 1: [1,2,3] -> [1,3,2]; screen 2: [9,8] unchanged.
        #expect(WindowMerge.groupedByApp(input).map(\.id) == [1, 9, 3, 2, 8])
    }

    @Test func nilBundleIDFallsBackToPidIdentity() {
        let input = [tw(1, pid: 300, bundleID: nil), tw(2, pid: 400, bundleID: nil),
                     tw(3, pid: 300, bundleID: nil)]
        #expect(WindowMerge.groupedByApp(input).map(\.id) == [1, 3, 2])
    }

    @Test func emptyInputIsEmpty() {
        #expect(WindowMerge.groupedByApp([]).isEmpty)
    }

    @Test func alreadyGroupedInputIsUnchanged() {
        let input = [alpha(1), alpha(2), beta(3), beta(4)]
        #expect(WindowMerge.groupedByApp(input).map(\.id) == [1, 2, 3, 4])
    }

    @Test func groupedOrderSurvivesSubsequentMerge() {
        // Live windows built through merge so ids/screens match a real snapshot.
        let snap = Fix.snapshot(cg: [
            Fix.cg(1), Fix.cg(2, pid: 200), Fix.cg(3), Fix.cg(4, pid: 200),
        ])
        let merged = WindowMerge.merge(snapshot: snap, previous: [])
        let grouped = WindowMerge.groupedByApp(merged)
        #expect(grouped.map(\.id) == [1, 3, 2, 4])
        let remerged = WindowMerge.merge(snapshot: snap, previous: grouped)
        #expect(remerged.map(\.id) == [1, 3, 2, 4])
    }
}
