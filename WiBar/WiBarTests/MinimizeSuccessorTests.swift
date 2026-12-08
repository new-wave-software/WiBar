import Testing
import CoreGraphics
@testable import WiBar

struct MinimizeSuccessorTests {
    static func tracked(_ id: UInt32, pid: pid_t, screen: UInt32 = 1,
                        focused: Bool = false, minimized: Bool = false) -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: nil, appName: "App \(pid)", title: "",
                      frame: CGRect(x: 0, y: 0, width: 400, height: 300), screenID: screen,
                      isMinimized: minimized, isFocused: focused)
    }

    @Test func picksOtherAppsWindowDirectlyBelow() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let windows = [focused, Self.tracked(2, pid: 100), Self.tracked(3, pid: 200)]
        let next = MinimizeSuccessor.window(after: [focused], stackingOrder: [1, 3, 2], windows: windows)
        #expect(next?.id == 3)
    }

    @Test func sameAppBelowIsLeftToTheSystem() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let windows = [focused, Self.tracked(2, pid: 100), Self.tracked(3, pid: 200)]
        #expect(MinimizeSuccessor.window(after: [focused], stackingOrder: [1, 2, 3], windows: windows) == nil)
    }

    @Test func unfocusedWindowNeedsNoSuccessor() {
        let background = Self.tracked(1, pid: 100)
        let windows = [background, Self.tracked(3, pid: 200, focused: true)]
        #expect(MinimizeSuccessor.window(after: [background], stackingOrder: [3, 1], windows: windows) == nil)
    }

    @Test func prefersTheMinimizedWindowsDisplay() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let windows = [focused, Self.tracked(2, pid: 200, screen: 2), Self.tracked(3, pid: 300)]
        let next = MinimizeSuccessor.window(after: [focused], stackingOrder: [1, 2, 3], windows: windows)
        #expect(next?.id == 3)
    }

    @Test func fallsBackToAnotherDisplay() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let windows = [focused, Self.tracked(2, pid: 200, screen: 2), Self.tracked(3, pid: 100, screen: 2)]
        let next = MinimizeSuccessor.window(after: [focused], stackingOrder: [1, 2, 3], windows: windows)
        #expect(next?.id == 2)
    }

    @Test func skipsMinimizedAndUntrackedWindows() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let windows = [focused, Self.tracked(2, pid: 200, minimized: true), Self.tracked(3, pid: 300)]
        let next = MinimizeSuccessor.window(after: [focused], stackingOrder: [1, 99, 2, 3], windows: windows)
        #expect(next?.id == 3)
    }

    @Test func skipsEveryWindowBeingMinimized() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        let partner = Self.tracked(2, pid: 200)
        let windows = [focused, partner, Self.tracked(3, pid: 300)]
        let next = MinimizeSuccessor.window(after: [focused, partner], stackingOrder: [1, 2, 3],
                                            windows: windows)
        #expect(next?.id == 3)
    }

    @Test func nothingElseOnScreen() {
        let focused = Self.tracked(1, pid: 100, focused: true)
        #expect(MinimizeSuccessor.window(after: [focused], stackingOrder: [1], windows: [focused]) == nil)
    }
}
