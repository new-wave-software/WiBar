import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct OpenAppsTests {
    private func win(_ id: UInt32, pid: pid_t, app: String,
                     screenID: UInt32 = 1) -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: nil, appName: app, title: "",
                      frame: .zero, screenID: screenID,
                      isMinimized: false, isFocused: false)
    }

    @Test func emptyInputGivesEmptyList() {
        #expect(OpenApps.select(from: []) == [])
    }

    @Test func groupsWindowsByPidAcrossScreens() {
        let list = OpenApps.select(from: [
            win(1, pid: 100, app: "Alpha", screenID: 1),
            win(2, pid: 100, app: "Alpha", screenID: 2),
            win(3, pid: 200, app: "Beta"),
        ])
        #expect(list == [OpenApp(pid: 100, appName: "Alpha", windowCount: 2),
                         OpenApp(pid: 200, appName: "Beta", windowCount: 1)])
    }

    @Test func sortsByNameCaseInsensitiveThenPid() {
        let list = OpenApps.select(from: [
            win(1, pid: 300, app: "beta"),
            win(2, pid: 200, app: "Alpha"),
            win(3, pid: 100, app: "alpha"),
        ])
        #expect(list.map(\.pid) == [100, 200, 300])
    }

    @Test func minimizedWindowsStillCount() {
        var w = win(1, pid: 100, app: "Alpha")
        w.isMinimized = true
        #expect(OpenApps.select(from: [w]) ==
                [OpenApp(pid: 100, appName: "Alpha", windowCount: 1)])
    }
}
