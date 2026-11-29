import Testing
import CoreGraphics
@testable import WiBar

struct TabMenuGeometryTests {
    let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    let size = CGSize(width: 264, height: 400)

    @Test func sitsAboveBarWithLeadingEdgeUnderCursor() {
        let frame = TabMenuGeometry.frame(size: size, cursorX: 300, barTop: 40,
                                          screenFrame: screen, topLimit: 1055)
        #expect(frame == CGRect(x: 300, y: 46, width: 264, height: 400))
    }

    @Test func clickNearRightEdgeIsPulledBackOntoDisplay() {
        let frame = TabMenuGeometry.frame(size: size, cursorX: 1900, barTop: 40,
                                          screenFrame: screen, topLimit: 1055)
        #expect(frame.maxX == 1916)
        #expect(frame.width == 264)
    }

    @Test func clickAtLeftEdgeKeepsMargin() {
        let frame = TabMenuGeometry.frame(size: size, cursorX: 0, barTop: 40,
                                          screenFrame: screen, topLimit: 1055)
        #expect(frame.minX == 4)
    }

    @Test func secondaryDisplayOffsetIsRespected() {
        let second = CGRect(x: 1920, y: 200, width: 1280, height: 720)
        let frame = TabMenuGeometry.frame(size: size, cursorX: 3190, barTop: 240,
                                          screenFrame: second, topLimit: 920)
        #expect(frame == CGRect(x: 2932, y: 246, width: 264, height: 400))
    }

    @Test func menuTallerThanSpaceAboveBarDropsBelowTopLimit() {
        let short = CGRect(x: 0, y: 0, width: 1280, height: 420)
        let frame = TabMenuGeometry.frame(size: size, cursorX: 100, barTop: 40,
                                          screenFrame: short, topLimit: 395)
        // Top edge on the limit rather than above it; never below the display.
        #expect(frame.maxY == 400)
        #expect(frame.minY == 0)
    }

    @Test func menuWiderThanDisplayStartsAtMargin() {
        let narrow = CGRect(x: 0, y: 0, width: 200, height: 800)
        let frame = TabMenuGeometry.frame(size: size, cursorX: 150, barTop: 40,
                                          screenFrame: narrow, topLimit: 775)
        #expect(frame.minX == 4)
    }
}
