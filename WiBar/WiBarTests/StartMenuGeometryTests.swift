import Testing
import CoreGraphics
@testable import WiBar

struct StartMenuGeometryTests {
    let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    let size = CGSize(width: 700, height: 500)

    @Test func classicLeftSitsFlushOnBarTopAtScreenEdge() {
        let frame = StartMenuGeometry.frame(size: size, screenFrame: screen,
                                            barHeight: 40, position: .left,
                                            style: .classic)
        #expect(frame == CGRect(x: 0, y: 40, width: 700, height: 500))
    }

    @Test func classicRightPinsToRightScreenEdge() {
        let frame = StartMenuGeometry.frame(size: size, screenFrame: screen,
                                            barHeight: 40, position: .right,
                                            style: .classic)
        #expect(frame == CGRect(x: 1220, y: 40, width: 700, height: 500))
    }

    @Test func glassLeftFloatsAboveIslandLeadingEdge() {
        let frame = StartMenuGeometry.frame(size: size, screenFrame: screen,
                                            barHeight: 40, position: .left,
                                            style: .liquidGlass)
        // x = island leading edge (8); y = 3 (bottom inset) + 40 (bar) + 8 (gap).
        #expect(frame == CGRect(x: 8, y: 51, width: 700, height: 500))
    }

    @Test func glassRightPinsToIslandTrailingEdge() {
        let frame = StartMenuGeometry.frame(size: size, screenFrame: screen,
                                            barHeight: 40, position: .right,
                                            style: .liquidGlass)
        #expect(frame == CGRect(x: 1212, y: 51, width: 700, height: 500))
    }

    @Test func respectsScreenOrigin() {
        let offsetScreen = CGRect(x: -1440, y: 300, width: 1440, height: 900)
        let frame = StartMenuGeometry.frame(size: size, screenFrame: offsetScreen,
                                            barHeight: 27, position: .left,
                                            style: .liquidGlass)
        #expect(frame == CGRect(x: -1432, y: 338, width: 700, height: 500))
    }
}

/// The menu must stay on the display: it grows with its content, and its
/// content (pinned apps, open apps) has no natural bound.
struct StartMenuGeometryClampingTests {
    let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)

    @Test func tallMenuIsCappedAtTheScreenTop() {
        let frame = StartMenuGeometry.frame(size: CGSize(width: 880, height: 1000),
                                            screenFrame: screen, barHeight: 40,
                                            position: .left, style: .classic)
        #expect(frame.height == 760)
        #expect(frame.maxY == screen.maxY)
    }

    @Test func topLimitKeepsTheMenuClearOfTheMenuBar() {
        let frame = StartMenuGeometry.frame(size: CGSize(width: 880, height: 1000),
                                            screenFrame: screen, barHeight: 40,
                                            position: .left, style: .classic,
                                            topLimit: 775)
        #expect(frame.maxY == 775)
        #expect(frame.height == 735)
    }

    @Test func wideMenuIsCappedAtTheScreenWidth() {
        let frame = StartMenuGeometry.frame(size: CGSize(width: 1200, height: 400),
                                            screenFrame: screen, barHeight: 40,
                                            position: .right, style: .liquidGlass)
        #expect(frame.width == 984)  // 1000 - 2 * 8 pt island inset
        #expect(frame.minX == 8)
        #expect(frame.maxX == 992)
    }

    @Test func fittingMenuIsUntouched() {
        let frame = StartMenuGeometry.frame(size: CGSize(width: 880, height: 500),
                                            screenFrame: screen, barHeight: 40,
                                            position: .left, style: .classic)
        #expect(frame == CGRect(x: 0, y: 40, width: 880, height: 500))
    }

    @Test func availableSizeIsWhatIsLeftAboveTheBar() {
        let size = StartMenuGeometry.availableSize(screenFrame: screen, bottomY: 54,
                                                   topLimit: 775, horizontalInset: 8)
        #expect(size == CGSize(width: 984, height: 721))
    }

    @Test func availableSizeNeverGoesNegative() {
        let size = StartMenuGeometry.availableSize(screenFrame: screen, bottomY: 900,
                                                   topLimit: 775, horizontalInset: 600)
        #expect(size == CGSize(width: 0, height: 0))
    }
}

/// Menu-bar mode hangs the menu under the status icon.
struct StartMenuMenuBarGeometryTests {
    let screen = CGRect(x: 0, y: 0, width: 1000, height: 800)

    @Test func hangsFromTheIconLeadingEdge() {
        let frame = StartMenuGeometry.menuBarFrame(size: CGSize(width: 400, height: 300),
                                                   screenFrame: screen,
                                                   topY: 775, iconMinX: 200)
        #expect(frame == CGRect(x: 200, y: 475, width: 400, height: 300))
    }

    @Test func iconNearTheRightEdgePullsTheMenuBack() {
        let frame = StartMenuGeometry.menuBarFrame(size: CGSize(width: 400, height: 300),
                                                   screenFrame: screen,
                                                   topY: 775, iconMinX: 900)
        #expect(frame.maxX == screen.maxX)
    }

    @Test func tallMenuIsCappedAndStaysOnScreen() {
        let frame = StartMenuGeometry.menuBarFrame(size: CGSize(width: 400, height: 1200),
                                                   screenFrame: screen,
                                                   topY: 775, iconMinX: 200)
        #expect(frame.height == 775)
        #expect(frame.minY == 0)
    }

    @Test func wideMenuIsCappedAtTheScreenWidth() {
        let frame = StartMenuGeometry.menuBarFrame(size: CGSize(width: 1400, height: 300),
                                                   screenFrame: screen,
                                                   topY: 775, iconMinX: 200)
        #expect(frame.width == 1000)
        #expect(frame.minX == 0)
    }

    @Test func liftedBarRaisesTheMenuWithIt() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = StartMenuGeometry.frame(size: CGSize(width: 300, height: 400),
                                            screenFrame: screen, barHeight: 40,
                                            position: .left, style: .classic, barLift: 80)
        #expect(frame == CGRect(x: 0, y: 120, width: 300, height: 400))
    }
}
