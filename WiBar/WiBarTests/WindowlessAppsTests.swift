import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct WindowlessAppsTests {
    private func win(_ id: UInt32, pid: pid_t, app: String,
                     minimized: Bool = false) -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: nil, appName: app, title: "",
                      frame: .zero, screenID: 1,
                      isMinimized: minimized, isFocused: false)
    }

    @Test func emptyInputGivesEmptyList() {
        #expect(WindowlessApps.select(running: [], windows: [], windowless: []) == [])
    }

    @Test func keepsOnlyAppsWithoutTrackedWindows() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 100, appName: "Alpha"),
                      RunningAppEntry(pid: 200, appName: "Beta")],
            windows: [win(1, pid: 100, app: "Alpha")],
            windowless: [100, 200])
        #expect(list == [WindowlessApp(pid: 200, appName: "Beta")])
    }

    @Test func appWithOnlyMinimizedWindowsIsExcluded() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 100, appName: "Alpha")],
            windows: [win(1, pid: 100, app: "Alpha", minimized: true)],
            windowless: [100])
        #expect(list == [])
    }

    /// The taskbar shows no window for an app whose only window sits on
    /// another Space — but the app is not windowless, so "Close all" must
    /// never reach it.
    @Test func appWithWindowsOnAnotherSpaceIsExcluded() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 100, appName: "Editor")],
            windows: [],
            windowless: [])
        #expect(list == [])
    }

    /// An unreadable AX tree is absent from the confirmed set: unknown counts
    /// as "has windows".
    @Test func unconfirmedAppIsExcluded() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 100, appName: "Alpha"),
                      RunningAppEntry(pid: 200, appName: "Beta")],
            windows: [],
            windowless: [200])
        #expect(list == [WindowlessApp(pid: 200, appName: "Beta")])
    }

    @Test func sortsByNameCaseInsensitiveThenPid() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 300, appName: "beta"),
                      RunningAppEntry(pid: 200, appName: "Alpha"),
                      RunningAppEntry(pid: 100, appName: "alpha")],
            windows: [],
            windowless: [100, 200, 300])
        #expect(list.map(\.pid) == [100, 200, 300])
    }

    @Test func duplicatePidsCollapse() {
        let list = WindowlessApps.select(
            running: [RunningAppEntry(pid: 100, appName: "Alpha"),
                      RunningAppEntry(pid: 100, appName: "Alpha")],
            windows: [],
            windowless: [100])
        #expect(list == [WindowlessApp(pid: 100, appName: "Alpha")])
    }
}
