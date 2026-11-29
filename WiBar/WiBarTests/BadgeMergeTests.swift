import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct BadgeMergeTests {
    @Test func badgeStampsAllWindowsOfTheApp() {
        let snap = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2), Fix.cg(3, pid: 200)],
                                badges: ["com.example.alpha": "4"])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.first { $0.id == 1 }?.badge == "4")
        #expect(result.first { $0.id == 2 }?.badge == "4")
        #expect(result.first { $0.id == 3 }?.badge == nil)
    }

    @Test func minimizedWindowGetsBadgeToo() {
        let snap = Fix.snapshot(ax: [Fix.ax(5, minimized: true)],
                                badges: ["com.example.alpha": "•"])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.first { $0.id == 5 }?.badge == "•")
    }

    @Test func emptyBadgeMapMeansNilBadges() {
        let snap = Fix.snapshot(cg: [Fix.cg(1)])
        #expect(WindowMerge.merge(snapshot: snap, previous: [])[0].badge == nil)
    }

    @Test func badgeChangeDoesNotReorder() {
        let first = WindowMerge.merge(
            snapshot: Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)]), previous: [])
        let second = WindowMerge.merge(
            snapshot: Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)],
                                   badges: ["com.example.alpha": "7"]),
            previous: first)
        #expect(second.map(\.id) == first.map(\.id))
        #expect(second.first { $0.id == 1 }?.badge == "7")
    }
}
