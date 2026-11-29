import Testing
import Foundation
import CoreGraphics
@testable import WiBar

private func pin(_ bundleID: String, name: String = "App") -> TaskbarPin {
    TaskbarPin(bundleID: bundleID, path: "/Applications/\(name).app", name: name)
}

struct TaskbarPinToggleTests {
    @Test func togglingAbsentPinAppends() {
        let result = TaskbarPins.toggling(pin("b"), in: [pin("a")])
        #expect(result.map(\.bundleID) == ["a", "b"])
    }

    @Test func togglingPresentPinRemovesByBundleID() {
        let result = TaskbarPins.toggling(pin("a"), in: [pin("a"), pin("b")])
        #expect(result.map(\.bundleID) == ["b"])
    }

    @Test func movingReordersByBundleID() {
        let pins = [pin("a"), pin("b"), pin("c")]
        #expect(TaskbarPins.moving("c", toIndex: 0, in: pins).map(\.bundleID) == ["c", "a", "b"])
    }

    @Test func movingClampsOutOfRangeIndex() {
        let pins = [pin("a"), pin("b"), pin("c")]
        #expect(TaskbarPins.moving("a", toIndex: 99, in: pins).map(\.bundleID) == ["b", "c", "a"])
    }

    @Test func movingUnknownBundleIDIsANoOp() {
        let pins = [pin("a"), pin("b")]
        #expect(TaskbarPins.moving("x", toIndex: 0, in: pins) == pins)
    }
}

private func win(_ id: UInt32, bundleID: String?, screen: UInt32 = 1) -> TrackedWindow {
    TrackedWindow(id: id, pid: 100, bundleID: bundleID, appName: "App",
                  title: "W\(id)", frame: .zero, screenID: screen,
                  isMinimized: false, isFocused: false)
}

struct BarItemsComposeTests {
    @Test func emptyPinsPassWindowsThrough() {
        let windows = [win(1, bundleID: "a"), win(2, bundleID: nil)]
        let items = BarItems.compose(windows: windows, pins: [], isMainScreen: true)
        #expect(items == windows.map(BarItem.window))
    }

    @Test func closedPinShowsLaunchButtonOnMainScreenOnly() {
        let pins = [pin("a")]
        #expect(BarItems.compose(windows: [], pins: pins, isMainScreen: true)
            == [.pin(pins[0])])
        #expect(BarItems.compose(windows: [], pins: pins, isMainScreen: false) == [])
    }

    @Test func pinnedAppsWindowsReplaceThePinSlot() {
        let w = win(1, bundleID: "a")
        let items = BarItems.compose(windows: [win(2, bundleID: "z"), w],
                                     pins: [pin("a")], isMainScreen: true)
        #expect(items == [.window(w), .window(win(2, bundleID: "z"))])
    }

    @Test func pinOrderAnchorsWindowsAheadOfFreeTail() {
        let windows = [win(1, bundleID: "b"), win(2, bundleID: "a"), win(3, bundleID: "z")]
        let items = BarItems.compose(windows: windows,
                                     pins: [pin("a"), pin("b")], isMainScreen: true)
        #expect(items.compactMap(\.window?.id) == [2, 1, 3])
    }

    @Test func pinnedWindowsKeepTheirRelativeOrder() {
        let windows = [win(1, bundleID: "a"), win(2, bundleID: "a")]
        let items = BarItems.compose(windows: windows, pins: [pin("a")], isMainScreen: true)
        #expect(items.compactMap(\.window?.id) == [1, 2])
    }

    @Test func mixedOpenAndClosedPinsInterleave() {
        let w = win(1, bundleID: "a")
        let b = pin("b")
        let items = BarItems.compose(windows: [w, win(2, bundleID: nil)],
                                     pins: [pin("a"), b], isMainScreen: true)
        #expect(items == [.window(w), .pin(b), .window(win(2, bundleID: nil))])
    }

    @Test func nilBundleIDWindowsStayInFreeTail() {
        let items = BarItems.compose(windows: [win(1, bundleID: nil)],
                                     pins: [pin("a")], isMainScreen: true)
        #expect(items.compactMap(\.window?.id) == [1])
        #expect(items.first == .pin(pin("a")))
    }
}
