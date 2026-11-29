import Testing
import Foundation
import CoreGraphics
@testable import WiBar

/// Shared fixtures: two side-by-side 1000x800 screens in Cocoa coords.
enum Fix {
    static let screenA = ScreenInfo(id: 1, frame: CGRect(x: 0, y: 0, width: 1000, height: 800))
    static let screenB = ScreenInfo(id: 2, frame: CGRect(x: 1000, y: 0, width: 1000, height: 800))
    static let screens = [screenA, screenB]
    static let apps: [pid_t: AppInfo] = [
        100: AppInfo(bundleID: "com.example.alpha", name: "Alpha"),
        200: AppInfo(bundleID: "com.example.beta", name: "Beta"),
    ]

    static func cg(_ id: UInt32, pid: pid_t = 100, x: CGFloat = 10, y: CGFloat = 10,
                   w: CGFloat = 400, h: CGFloat = 300, layer: Int = 0) -> CGWindowInfo {
        CGWindowInfo(windowID: id, pid: pid, frame: CGRect(x: x, y: y, width: w, height: h), layer: layer)
    }

    static func ax(_ id: UInt32?, pid: pid_t = 100, title: String = "",
                   frame: CGRect = CGRect(x: 10, y: 10, width: 400, height: 300),
                   minimized: Bool = false, subrole: String? = "AXStandardWindow",
                   fullScreen: Bool = false) -> AXWindowInfo {
        AXWindowInfo(windowID: id, pid: pid, title: title, frame: frame,
                     isMinimized: minimized, subrole: subrole, isFullScreen: fullScreen)
    }

    static func snapshot(cg: [CGWindowInfo] = [], ax: [AXWindowInfo] = [],
                         apps: [pid_t: AppInfo] = apps,
                         focused: UInt32? = nil,
                         badges: [String: String] = [:],
                         screens: [ScreenInfo] = screens) -> WindowSnapshot {
        WindowSnapshot(cgWindows: cg, axWindows: ax, screens: screens, apps: apps,
                       focusedWindowID: focused, badges: badges)
    }
}

/// Windows of a hidden app (⌘H, or launched hidden in the background like
/// Apple Music from a media key) are absent from the CG on-screen list and
/// not AX-minimized — they must still appear in the bar, styled minimized.
struct MergeHiddenAppTests {
    static let hiddenApps: [pid_t: AppInfo] = [
        100: AppInfo(bundleID: "com.example.alpha", name: "Alpha", isHidden: true),
        200: AppInfo(bundleID: "com.example.beta", name: "Beta"),
    ]

    @Test func hiddenAppWindowAppearsAsMinimized() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, title: "Library")], apps: Self.hiddenApps)
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.id) == [7])
        #expect(result[0].title == "Library")
        #expect(result[0].isMinimized == true)
    }

    @Test func visibleAppOffscreenAXWindowStaysExcluded() {
        // Beta is not hidden: its AX-only window (e.g. on another Space) stays out.
        let snap = Fix.snapshot(ax: [Fix.ax(8, pid: 200, title: "Other Space")],
                                apps: Self.hiddenApps)
        #expect(WindowMerge.merge(snapshot: snap, previous: []).isEmpty)
    }

    @Test func hiddenAppPopupWindowsAreStillDropped() {
        let snap = Fix.snapshot(ax: [Fix.ax(9, subrole: "AXUnknown")], apps: Self.hiddenApps)
        #expect(WindowMerge.merge(snapshot: snap, previous: []).isEmpty)
    }
}

struct ScreenAttributionTests {
    @Test func windowFullyOnScreenB() {
        let f = CGRect(x: 1100, y: 100, width: 400, height: 300)
        #expect(WindowMerge.screenID(for: f, screens: Fix.screens) == 2)
    }

    @Test func straddlingWindowGoesToTopLeftCornerScreen() {
        // Only 100 pt of width on screen A (900..1000), 700 pt on B — but the
        // top-left corner is on A.
        let f = CGRect(x: 900, y: 100, width: 800, height: 300)
        #expect(WindowMerge.screenID(for: f, screens: Fix.screens) == 1)
    }

    @Test func windowFlushWithScreenTopBelongsToIt() {
        let f = CGRect(x: 1000, y: 0, width: 1000, height: 800)
        #expect(WindowMerge.screenID(for: f, screens: Fix.screens) == 2)
    }

    @Test func offscreenCornerFallsBackToMajorityScreen() {
        // Top-left corner left of screen A; most of the window is on A.
        let f = CGRect(x: -100, y: 100, width: 400, height: 300)
        #expect(WindowMerge.screenID(for: f, screens: Fix.screens) == 1)
    }

    @Test func offscreenWindowHasNoScreen() {
        let f = CGRect(x: 5000, y: 5000, width: 100, height: 100)
        #expect(WindowMerge.screenID(for: f, screens: Fix.screens) == nil)
    }
}

struct MergeVisibleTests {
    @Test func filtersNonNormalLayersSmallWindowsAndUnknownApps() {
        let snap = Fix.snapshot(cg: [
            Fix.cg(1),                          // kept
            Fix.cg(2, layer: 25),               // dropped: not layer 0
            Fix.cg(3, w: 40, h: 40),            // dropped: too small
            Fix.cg(4, pid: 999),                // dropped: pid not a regular app
        ])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.id) == [1])
    }

    @Test func titleComesFromAXMatchedByWindowID() {
        let snap = Fix.snapshot(cg: [Fix.cg(1)], ax: [Fix.ax(1, title: "Document.txt")])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result[0].title == "Document.txt")
    }

    @Test func titleFallsBackToPidAndFrameMatchWhenIDUnresolved() {
        let frame = CGRect(x: 10, y: 10, width: 400, height: 300)
        let snap = Fix.snapshot(cg: [Fix.cg(1)],
                                ax: [Fix.ax(nil, title: "Untagged", frame: frame)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result[0].title == "Untagged")
    }

    @Test func titleFallsBackToPreviousThenAppName() {
        let prev = [TrackedWindow(id: 1, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                                  title: "Old Title", frame: .zero, screenID: 1,
                                  isMinimized: false, isFocused: false)]
        let snapNoAX = Fix.snapshot(cg: [Fix.cg(1)])
        #expect(WindowMerge.merge(snapshot: snapNoAX, previous: prev)[0].title == "Old Title")
        #expect(WindowMerge.merge(snapshot: snapNoAX, previous: [])[0].title == "Alpha")
    }

    @Test func focusedWindowIsMarked() {
        let snap = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)], focused: 2)
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.first { $0.id == 1 }?.isFocused == false)
        #expect(result.first { $0.id == 2 }?.isFocused == true)
    }

    /// Chrome's tab hover preview card is a real layer-0 CG window (≥50×50)
    /// whose AX window has subrole AXUnknown — it must not appear in the bar.
    @Test func nonStandardSubroleWindowsAreDropped() {
        let snap = Fix.snapshot(cg: [Fix.cg(1), Fix.cg(2, pid: 200)],
                                ax: [Fix.ax(1, title: "Real"),
                                     Fix.ax(2, pid: 200, subrole: "AXUnknown")])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.id) == [1])
    }

    @Test func dialogSubroleWindowsAreKept() {
        let snap = Fix.snapshot(cg: [Fix.cg(1)],
                                ax: [Fix.ax(1, title: "Save As", subrole: "AXDialog")])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.id) == [1])
    }

    /// A CG window with no AX match (or one whose subrole read failed) keeps
    /// today's behavior: it stays in the bar.
    @Test func missingSubroleDoesNotDropWindow() {
        let noAX = Fix.snapshot(cg: [Fix.cg(1)])
        #expect(WindowMerge.merge(snapshot: noAX, previous: []).map(\.id) == [1])
        let nilSubrole = Fix.snapshot(cg: [Fix.cg(1)], ax: [Fix.ax(1, title: "T", subrole: nil)])
        #expect(WindowMerge.merge(snapshot: nilSubrole, previous: []).map(\.id) == [1])
    }

    @Test func minimizedNonStandardSubroleWindowsAreDropped() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, minimized: true, subrole: "AXUnknown")])
        #expect(WindowMerge.merge(snapshot: snap, previous: []).isEmpty)
    }

    @Test func visibleWindowGetsScreenAndAppInfo() {
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        let w = WindowMerge.merge(snapshot: snap, previous: [])[0]
        #expect(w.screenID == 2)
        #expect(w.appName == "Alpha")
        #expect(w.bundleID == "com.example.alpha")
        #expect(w.isMinimized == false)
    }
}

/// Screen attribution for minimized windows. A window that was just on
/// screen stays on the screen CG last placed it on; once minimized, its tab
/// moves only when the AX restore frame actually changes (e.g. "Move to
/// display"), and an unreadable/offscreen frame never moves it.
struct MergeMinimizedScreenTests {
    static let frameOnA = CGRect(x: 10, y: 10, width: 400, height: 300)
    static let frameOnB = CGRect(x: 1100, y: 10, width: 400, height: 300)

    private func prev(on screenID: UInt32, frame: CGRect = frameOnA,
                      minimized: Bool = true) -> TrackedWindow {
        TrackedWindow(id: 7, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                      title: "Doc", frame: frame,
                      screenID: screenID, isMinimized: minimized, isFocused: false)
    }

    @Test func minimizedWindowFollowsItsFrameWhenItMoves() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: Self.frameOnB, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 1)])
        #expect(result.map(\.screenID) == [2])
    }

    @Test func justMinimizedWindowStaysWhereCGLastPlacedIt() {
        // Visible on B one refresh ago; AX now reports a frame on A. The
        // window cannot have changed displays while being minimized.
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: Self.frameOnA, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap,
                                       previous: [prev(on: 2, frame: Self.frameOnB, minimized: false)])
        #expect(result.map(\.screenID) == [2])
    }

    @Test func minimizedWindowWithUnchangedFrameKeepsItsScreen() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: Self.frameOnA, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2, frame: Self.frameOnA)])
        #expect(result.map(\.screenID) == [2])
    }

    @Test func minimizedWindowWithOffscreenFrameKeepsPreviousScreen() {
        let offscreen = CGRect(x: 5000, y: 5000, width: 400, height: 300)
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: offscreen, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2)])
        #expect(result.map(\.screenID) == [2])
    }

    @Test func minimizedWindowWithUnreadableFrameKeepsScreenAndFrame() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: .null, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2)])
        #expect(result.map(\.screenID) == [2])
        #expect(result[0].frame == Self.frameOnA)
    }

    @Test func minimizedWindowWithoutHistoryUsesItsFrame() {
        let snap = Fix.snapshot(ax: [Fix.ax(7, frame: Self.frameOnB, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap, previous: [])
        #expect(result.map(\.screenID) == [2])
    }

    /// A remembered screen that has been unplugged must never survive: no bar
    /// filters for it, so the tab would vanish from every bar.
    private static func snapshotOnAOnly(_ ax: AXWindowInfo) -> WindowSnapshot {
        WindowSnapshot(cgWindows: [], axWindows: [ax], screens: [Fix.screenA],
                       apps: Fix.apps, focusedWindowID: nil)
    }

    @Test func unchangedFrameOnDisconnectedScreenReattributes() {
        let snap = Self.snapshotOnAOnly(Fix.ax(7, frame: Self.frameOnA, minimized: true))
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2, frame: Self.frameOnA)])
        #expect(result.map(\.screenID) == [1])
    }

    @Test func offscreenFrameOnDisconnectedScreenFallsBackToARemainingScreen() {
        let offscreen = CGRect(x: 5000, y: 5000, width: 400, height: 300)
        let snap = Self.snapshotOnAOnly(Fix.ax(7, frame: offscreen, minimized: true))
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2)])
        #expect(result.map(\.screenID) == [1])
    }

    @Test func unreadableFrameOnDisconnectedScreenFallsBackToARemainingScreen() {
        let snap = Self.snapshotOnAOnly(Fix.ax(7, frame: .null, minimized: true))
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 2)])
        #expect(result.map(\.screenID) == [1])
        #expect(result[0].frame == Self.frameOnA)
    }
}

/// A visible window's tab must not follow frames that are still in flight:
/// the minimize genie drags the window across to the Dock's display, and a
/// drag between displays should land the tab once, at the drop.
struct MergeScreenHysteresisTests {
    static let frameOnA = CGRect(x: 10, y: 10, width: 400, height: 300)
    static let frameOnB = CGRect(x: 1100, y: 10, width: 400, height: 300)

    private func prev(on screenID: UInt32, frame: CGRect) -> TrackedWindow {
        TrackedWindow(id: 1, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                      title: "Doc", frame: frame,
                      screenID: screenID, isMinimized: false, isFocused: false)
    }

    @Test func minimizingWindowKeepsItsScreenWhileTheGenieCrossesDisplays() {
        // Still in the CG on-screen list, AX already reports it minimized,
        // the animated frame has reached the Dock's display.
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 1100)],
                                ax: [Fix.ax(1, frame: Self.frameOnB, minimized: true)])
        let result = WindowMerge.merge(snapshot: snap,
                                       previous: [prev(on: 1, frame: Self.frameOnA)])
        #expect(result.map(\.screenID) == [1])
    }

    @Test func movingWindowKeepsItsScreenUntilTheFrameSettles() {
        let inFlight = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        let first = WindowMerge.merge(snapshot: inFlight, previous: [prev(on: 1, frame: Self.frameOnA)])
        #expect(first.map(\.screenID) == [1])
        // Same frame one refresh later — the move is over, commit it.
        let second = WindowMerge.merge(snapshot: inFlight, previous: first)
        #expect(second.map(\.screenID) == [2])
    }

    @Test func unchangedFrameStillAttributesByFrame() {
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        let result = WindowMerge.merge(snapshot: snap, previous: [prev(on: 1, frame: Self.frameOnB)])
        #expect(result.map(\.screenID) == [2])
    }

    @Test func newWindowAttributesByFrameImmediately() {
        let snap = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        #expect(WindowMerge.merge(snapshot: snap, previous: []).map(\.screenID) == [2])
    }

    @Test func windowOnAVanishedScreenIsReattributedAtOnce() {
        let single = WindowSnapshot(cgWindows: [Fix.cg(1)], axWindows: [], screens: [Fix.screenA],
                                    apps: Fix.apps, focusedWindowID: nil, badges: [:])
        let result = WindowMerge.merge(snapshot: single, previous: [prev(on: 2, frame: Self.frameOnB)])
        #expect(result.map(\.screenID) == [1])
    }

    @Test func deferredScreenChangeIsReported() {
        let inFlight = Fix.snapshot(cg: [Fix.cg(1, x: 1100)])
        let first = WindowMerge.merge(snapshot: inFlight, previous: [prev(on: 1, frame: Self.frameOnA)])
        #expect(WindowMerge.hasDeferredScreenChange(first, screens: Fix.screens))
        let second = WindowMerge.merge(snapshot: inFlight, previous: first)
        #expect(!WindowMerge.hasDeferredScreenChange(second, screens: Fix.screens))
    }

    @Test func minimizedWindowIsNeverADeferredScreenChange() {
        let minimized = TrackedWindow(id: 7, pid: 100, bundleID: nil, appName: "Alpha", title: "T",
                                      frame: Self.frameOnB, screenID: 1,
                                      isMinimized: true, isFocused: false)
        #expect(!WindowMerge.hasDeferredScreenChange([minimized], screens: Fix.screens))
    }
}
