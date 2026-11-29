import Testing
import CoreGraphics
@testable import WiBar

/// Fullscreen detection: the AX flag for native (own-Space) fullscreen, and a
/// geometry fallback for borderless players and games that simply cover the
/// whole display.
struct FullScreenDetectionTests {
    /// Screens whose visible frame is smaller than the full frame, like a real
    /// display with a menu bar and Dock; the default fixtures make them equal.
    static let screenWithChrome = ScreenInfo(
        id: 1, frame: CGRect(x: 0, y: 0, width: 1000, height: 800),
        visibleFrame: CGRect(x: 0, y: 60, width: 1000, height: 715))

    @Test func axFullScreenFlagMarksWindow() {
        let snap = Fix.snapshot(cg: [Fix.cg(1)], ax: [Fix.ax(1, fullScreen: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.isFullScreen) == [true])
    }

    @Test func ordinaryWindowIsNotFullScreen() {
        let snap = Fix.snapshot(cg: [Fix.cg(1)], ax: [Fix.ax(1)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.isFullScreen) == [false])
    }

    @Test func windowCoveringWholeDisplayCountsAsFullScreen() {
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 0, y: 0, w: 1000, h: 800)],
                                screens: [Self.screenWithChrome])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.isFullScreen) == [true])
    }

    @Test func maximizedWindowIsNotFullScreen() {
        // Flush with the visible frame only: the menu bar and Dock still show.
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 0, y: 60, w: 1000, h: 715)],
                                screens: [Self.screenWithChrome])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.isFullScreen) == [false])
    }

    @Test func minimizedWindowIsNeverFullScreen() {
        let snap = Fix.snapshot(ax: [Fix.ax(1, minimized: true, fullScreen: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.isMinimized) == [true])
        #expect(result.map(\.isFullScreen) == [false])
    }
}

/// Which displays should drop their bar: those showing a fullscreen window.
struct FullScreenHideTests {
    static func window(_ id: UInt32, screen: UInt32, fullScreen: Bool,
                       minimized: Bool = false) -> TrackedWindow {
        TrackedWindow(id: id, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                      title: "W", frame: CGRect(x: 0, y: 0, width: 400, height: 300),
                      screenID: screen, isMinimized: minimized, isFocused: false,
                      isFullScreen: fullScreen)
    }

    @Test func onlyDisplaysWithAFullScreenWindowHide() {
        let windows = [Self.window(1, screen: 1, fullScreen: true),
                       Self.window(2, screen: 2, fullScreen: false)]
        #expect(FullScreenHide.hiddenScreens(windows: windows) == [1])
    }

    @Test func noFullScreenWindowsHidesNothing() {
        let windows = [Self.window(1, screen: 1, fullScreen: false),
                       Self.window(2, screen: 2, fullScreen: false)]
        #expect(FullScreenHide.hiddenScreens(windows: windows).isEmpty)
    }

    @Test func minimizedWindowsDoNotHide() {
        let windows = [Self.window(1, screen: 1, fullScreen: true, minimized: true)]
        #expect(FullScreenHide.hiddenScreens(windows: windows).isEmpty)
    }
}
