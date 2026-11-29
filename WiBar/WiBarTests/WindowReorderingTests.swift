import Testing
import Foundation
import CoreGraphics
@testable import WiBar

private func win(_ id: UInt32, screen: UInt32 = 1) -> TrackedWindow {
    TrackedWindow(id: id, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                  title: "W\(id)", frame: .zero, screenID: screen,
                  isMinimized: false, isFocused: false)
}

struct WindowReorderingTests {
    @Test func reordersOneScreenToMatchIDs() {
        let windows = [win(1), win(2), win(3)]
        let result = WindowMerge.reordering([3, 1, 2], on: 1, in: windows)
        #expect(result.map(\.id) == [3, 1, 2])
    }

    @Test func idsMissingFromListKeepRelativeOrderAfterListedOnes() {
        let windows = [win(1), win(2), win(3), win(4)]
        let result = WindowMerge.reordering([4, 2], on: 1, in: windows)
        #expect(result.map(\.id) == [4, 2, 1, 3])
    }

    @Test func otherScreensKeepTheirArraySlots() {
        let windows = [win(1, screen: 2), win(2), win(3), win(4, screen: 2)]
        let result = WindowMerge.reordering([3, 2], on: 1, in: windows)
        #expect(result.map(\.id) == [1, 3, 2, 4])
    }

    @Test func unknownIDsAreIgnored() {
        let windows = [win(1), win(2)]
        let result = WindowMerge.reordering([99, 2, 1], on: 1, in: windows)
        #expect(result.map(\.id) == [2, 1])
    }
}
