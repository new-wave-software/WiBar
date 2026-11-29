import Testing
import Foundation
import CoreGraphics
@testable import WiBar

/// An app whose AX tree was skipped (parked after a timeout — common while it
/// animates a minimize) or only partly read must not lose the tabs that only
/// AX can see: minimized windows, and windows that just left the screen.
struct MergeStaleAXTests {
    static let frameOnB = CGRect(x: 1100, y: 100, width: 400, height: 300)

    static func tracked(_ id: UInt32, pid: pid_t = 100, screen: UInt32 = 2,
                        minimized: Bool, title: String = "Doc") -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: "com.example.alpha", appName: "Alpha",
                      title: title, frame: frameOnB, screenID: screen,
                      isMinimized: minimized, isFocused: !minimized)
    }

    static func snapshot(cg: [CGWindowInfo] = [], ax: [AXWindowInfo] = [],
                         stale: Set<pid_t>, screens: [ScreenInfo] = Fix.screens) -> WindowSnapshot {
        var snap = Fix.snapshot(cg: cg, ax: ax, screens: screens)
        snap.staleAXPIDs = stale
        return snap
    }

    @Test func minimizedWindowOfParkedAppIsKept() {
        let prev = [Self.tracked(7, minimized: true)]
        let result = WindowMerge.merge(snapshot: Self.snapshot(stale: [100]), previous: prev)
        #expect(result == prev.map { var w = $0; w.isFocused = false; return w })
    }

    @Test func windowThatLeftTheScreenWhileParkedTurnsMinimized() {
        let prev = [Self.tracked(7, minimized: false)]
        let result = WindowMerge.merge(snapshot: Self.snapshot(stale: [100]), previous: prev)
        #expect(result.map(\.id) == [7])
        #expect(result[0].isMinimized)
        #expect(!result[0].isFocused)
        #expect(result[0].screenID == 2)
    }

    @Test func partlyReadAppKeepsTheWindowsItDidNotReport() {
        let prev = [Self.tracked(7, minimized: true, title: "Read"),
                    Self.tracked(8, minimized: true, title: "Unread")]
        let snap = Self.snapshot(ax: [Fix.ax(7, title: "Read", frame: Self.frameOnB, minimized: true)],
                                 stale: [100])
        let result = WindowMerge.merge(snapshot: snap, previous: prev)
        #expect(result.map(\.id) == [7, 8])
        #expect(result.map(\.title) == ["Read", "Unread"])
    }

    @Test func freshlyReadAppStillDropsVanishedWindows() {
        let prev = [Self.tracked(7, minimized: true)]
        #expect(WindowMerge.merge(snapshot: Self.snapshot(stale: []), previous: prev).isEmpty)
    }

    @Test func quitAppIsNotKept() {
        let prev = [Self.tracked(7, pid: 300, minimized: true)]
        #expect(WindowMerge.merge(snapshot: Self.snapshot(stale: [300]), previous: prev).isEmpty)
    }

    @Test func keptWindowOnDetachedScreenMovesToALiveOne() {
        let prev = [Self.tracked(7, minimized: true)]
        let result = WindowMerge.merge(snapshot: Self.snapshot(stale: [100], screens: [Fix.screenA]),
                                       previous: prev)
        #expect(result.map(\.screenID) == [1])
    }

    @Test func keptWindowKeepsItsBarPosition() {
        let prev = [Self.tracked(7, minimized: true), Self.tracked(9, pid: 200, minimized: false)]
        let snap = Self.snapshot(cg: [Fix.cg(9, pid: 200, x: 1100)], stale: [100])
        #expect(WindowMerge.merge(snapshot: snap, previous: prev).map(\.id) == [7, 9])
    }
}
