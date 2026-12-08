import Testing
import CoreGraphics
@testable import WiBar

/// Where the bar goes when it shares the bottom edge with the Dock.
struct DockLayoutTests {
    private let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    /// Dock showing at the bottom: 80 pt reserved under the visible frame.
    private let visible = CGRect(x: 0, y: 80, width: 1920, height: 975)
    /// Icon strip centered on the screen, inside the reserved space.
    private let dock = CGRect(x: 660, y: 4, width: 600, height: 70)

    // MARK: stored values

    @Test func unsetResolvesToBehindButStoredZeroStaysCover() {
        #expect(DockLayout.resolve(storedRaw: nil) == .behind)
        #expect(DockLayout.resolve(storedRaw: 99) == .behind)
        // Persisted contract: a stored 0 is an explicit Cover choice.
        #expect(DockLayout.resolve(storedRaw: 0) == .cover)
        #expect(DockLayout.resolve(storedRaw: 2) == .around)
    }

    @Test func rawValueRoundTrips() {
        for layout in DockLayout.allCases {
            #expect(DockLayout(rawValue: layout.rawValue) == layout)
        }
        #expect(DockLayout(rawValue: 99) == nil)
    }

    // MARK: placement

    @Test func coverStaysOnTheScreenEdge() {
        let placement = DockLayout.cover.placement(screenFrame: screen, visibleFrame: visible,
                                                   dockFrame: dock, style: .classic)
        #expect(placement == .single(lift: 0))
    }

    @Test func behindStaysOnTheScreenEdgeBelowTheDock() {
        let placement = DockLayout.behind.placement(screenFrame: screen, visibleFrame: visible,
                                                    dockFrame: nil, style: .classic)
        #expect(placement == .single(lift: 0))
        #expect(DockLayout.behind.barIsBelowDock)
    }

    @Test func onlyCoverPutsTheBarOverTheDock() {
        #expect(DockLayout.allCases.filter { !$0.barIsBelowDock } == [.cover])
    }

    @Test func aboveLiftsTheBarByTheReservedSpace() {
        let placement = DockLayout.above.placement(screenFrame: screen, visibleFrame: visible,
                                                   dockFrame: nil, style: .classic)
        #expect(placement == .single(lift: 80))
    }

    @Test func noReservedSpaceLeavesEveryLayoutOnTheEdge() {
        // Dock hidden, on a side, or on another display.
        for layout in DockLayout.allCases {
            let placement = layout.placement(screenFrame: screen, visibleFrame: screen,
                                             dockFrame: dock, style: .classic)
            #expect(placement == .single(lift: 0))
        }
    }

    @Test func aroundSplitsBesideTheDock() {
        let placement = DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                                    dockFrame: dock, style: .classic)
        // Classic wings fill the space the Dock reserves.
        #expect(placement == .wings(leadingMaxX: 650, trailingMinX: 1270,
                                    bottomInset: 0, height: 80))
    }

    @Test func aroundWithoutADockFrameFallsBackToAbove() {
        let placement = DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                                    dockFrame: nil, style: .classic)
        #expect(placement == .single(lift: 80))
    }

    @Test func aroundFallsBackToAboveWhenAWingIsTooNarrow() {
        // 1700 pt of Dock leaves 110 pt per side, 100 after the gap.
        let wide = CGRect(x: 110, y: 4, width: 1700, height: 70)
        let placement = DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                                    dockFrame: wide, style: .classic)
        #expect(placement == .single(lift: 80))
    }

    @Test func aroundIgnoresADockFrameFromAnotherDisplay() {
        let elsewhere = dock.offsetBy(dx: 1920, dy: 0)
        let hidden = dock.offsetBy(dx: 0, dy: -200)
        for frame in [elsewhere, hidden] {
            let placement = DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                                        dockFrame: frame, style: .classic)
            #expect(placement == .single(lift: 80))
        }
    }

    @Test func glassInsetCountsAgainstTheWingWidth() {
        // Leading wing: 240 - 10 gap = 230 wide in classic, 222 after the
        // 8 pt island inset; the minimum is 220.
        let tight = CGRect(x: 240, y: 4, width: 1440, height: 70)
        #expect(DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                            dockFrame: tight, style: .liquidGlass)
            == .wings(leadingMaxX: 230, trailingMinX: 1690, bottomInset: 5, height: 70))
        let tighter = CGRect(x: 236, y: 4, width: 1448, height: 70)
        #expect(DockLayout.around.placement(screenFrame: screen, visibleFrame: visible,
                                            dockFrame: tighter, style: .liquidGlass)
            == .single(lift: 80))
    }

    // MARK: frames

    @Test func singleFrameIsTheBarRaisedByItsLift() {
        let frames = BarPlacement.single(lift: 80)
            .revealedFrames(screenFrame: screen, height: 40, style: .classic)
        #expect(frames == [CGRect(x: 0, y: 80, width: 1920, height: 40)])
    }

    @Test func wingFramesStayOnTheBottomEdgeEitherSideOfTheDock() {
        // The wings take the Dock's band, not the 40 pt bar size.
        let frames = BarPlacement.wings(leadingMaxX: 650, trailingMinX: 1270,
                                        bottomInset: 5, height: 70)
            .revealedFrames(screenFrame: screen, height: 40, style: .liquidGlass)
        #expect(frames == [CGRect(x: 8, y: 5, width: 642, height: 70),
                           CGRect(x: 1270, y: 5, width: 642, height: 70)])
    }

    // MARK: wings matching the Dock

    @Test func glassWingTakesTheDockStripsHeightCenteredInTheReservedSpace() {
        let band = DockLayout.wingBand(reserved: 80, dockHeight: 70, style: .liquidGlass)
        #expect(band.bottomInset == 5)
        #expect(band.height == 70)
    }

    @Test func classicWingFillsTheReservedSpace() {
        let band = DockLayout.wingBand(reserved: 80, dockHeight: 70, style: .classic)
        #expect(band.bottomInset == 0)
        #expect(band.height == 80)
    }

    @Test func implausibleStripHeightIsClampedToTheReservedSpace() {
        // A strip reported taller than the reserved space, or far shorter.
        #expect(DockLayout.wingBand(reserved: 80, dockHeight: 120, style: .liquidGlass).height == 80)
        let short = DockLayout.wingBand(reserved: 80, dockHeight: 10, style: .liquidGlass)
        #expect(short.height == 68)
        #expect(short.bottomInset == 6)
    }

    @Test func glassWingCornersFollowTheDockClassicStaysSquare() {
        #expect(DockLayout.wingCornerRadius(height: 60, style: .liquidGlass) == 21)
        #expect(DockLayout.wingCornerRadius(height: 20, style: .liquidGlass) == 12)
        #expect(DockLayout.wingCornerRadius(height: 60, style: .classic) == 0)
    }

    @Test func rowsGrowWithTheBarHeight() {
        // n rows need 6 pt of padding + n × 19 + (n − 1) × 2.
        #expect(BarRows.count(height: 27) == 1)
        #expect(BarRows.count(height: 45) == 1)
        #expect(BarRows.count(height: 46) == 2)
        #expect(BarRows.count(height: 66) == 2)
        #expect(BarRows.count(height: 67) == 3)
        #expect(BarRows.count(height: 200) == 3)
        #expect(BarRows.count(height: 0) == 1)
    }

    @Test func framesRespectTheScreenOrigin() {
        let offset = CGRect(x: -1440, y: 300, width: 1440, height: 900)
        let frames = BarPlacement.single(lift: 70)
            .revealedFrames(screenFrame: offset, height: 27, style: .classic)
        #expect(frames == [CGRect(x: -1440, y: 370, width: 1440, height: 27)])
    }

    // MARK: hidden frames

    @Test func liftedBarHidesByShrinkingOntoTheDocksTopEdge() {
        let revealed = BarAutoHide.revealedFrame(screenFrame: screen, height: 40,
                                                 style: .liquidGlass, lift: 80)
        #expect(revealed == CGRect(x: 8, y: 83, width: 1904, height: 40))
        let hidden = BarAutoHide.hiddenFrame(for: revealed, style: .liquidGlass, lifted: true)
        // Never reaches below the lift, where the Dock is.
        #expect(hidden == CGRect(x: 8, y: 80, width: 1904, height: 2))
    }

    @Test func wingHidesBelowTheScreenEdgeLikeAFullBar() {
        let wing = CGRect(x: 8, y: 3, width: 642, height: 40)
        let hidden = BarAutoHide.hiddenFrame(for: wing, style: .liquidGlass, lifted: false)
        #expect(hidden == CGRect(x: 8, y: -38, width: 642, height: 40))
    }

    @Test func dockHighWingLeavesTheSameStripWhateverItsInset() {
        let wing = CGRect(x: 8, y: 3, width: 642, height: 47)
        let hidden = BarAutoHide.hiddenFrame(for: wing, style: .liquidGlass, lifted: false,
                                             bottomInset: 3)
        #expect(hidden.maxY == BarAutoHide.hiddenStripHeight)
    }
}
