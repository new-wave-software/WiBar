import Testing
import CoreGraphics
@testable import WiBar

struct BarAutoHideTests {

    // MARK: hides(isPrimary:)

    @Test func offNeverHides() {
        #expect(!BarAutoHide.off.hides(isPrimary: true))
        #expect(!BarAutoHide.off.hides(isPrimary: false))
    }

    @Test func secondaryDisplaysHidesOnlyNonPrimary() {
        #expect(!BarAutoHide.secondaryDisplays.hides(isPrimary: true))
        #expect(BarAutoHide.secondaryDisplays.hides(isPrimary: false))
    }

    @Test func allDisplaysAlwaysHides() {
        #expect(BarAutoHide.allDisplays.hides(isPrimary: true))
        #expect(BarAutoHide.allDisplays.hides(isPrimary: false))
    }

    // MARK: raw values

    @Test func offIsRawZeroSoUnsetDefaultsDecodeToOff() {
        #expect(BarAutoHide(rawValue: 0) == .off)
    }

    @Test func rawValueRoundTrips() {
        for mode in BarAutoHide.allCases {
            #expect(BarAutoHide(rawValue: mode.rawValue) == mode)
        }
    }

    @Test func unknownRawValueDecodesToNil() {
        #expect(BarAutoHide(rawValue: 99) == nil)
    }

    // MARK: toggledAllDisplays()

    @Test func toggledFromOffHidesAllDisplays() {
        #expect(BarAutoHide.off.toggledAllDisplays() == .allDisplays)
    }

    @Test func toggledFromAllDisplaysTurnsOff() {
        #expect(BarAutoHide.allDisplays.toggledAllDisplays() == .off)
    }

    @Test func toggledFromSecondaryDisplaysTurnsOff() {
        #expect(BarAutoHide.secondaryDisplays.toggledAllDisplays() == .off)
    }

    // MARK: frame math — classic

    @Test func classicRevealedFrameSitsFlushOnScreenBottom() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = BarAutoHide.revealedFrame(screenFrame: screen, height: 40, style: .classic)
        #expect(frame == CGRect(x: 0, y: 0, width: 1920, height: 40))
    }

    @Test func classicHiddenFrameLeavesTwoPixelStrip() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = BarAutoHide.hiddenFrame(screenFrame: screen, height: 40, style: .classic)
        // Shifted down by height - 2: top edge pokes 2px above screen bottom.
        #expect(frame == CGRect(x: 0, y: -38, width: 1920, height: 40))
    }

    @Test func frameMathRespectsScreenOrigin() {
        // Secondary screen placed left of and above the primary's origin.
        let screen = CGRect(x: -1440, y: 300, width: 1440, height: 900)
        let revealed = BarAutoHide.revealedFrame(screenFrame: screen, height: 27, style: .classic)
        let hidden = BarAutoHide.hiddenFrame(screenFrame: screen, height: 27, style: .classic)
        #expect(revealed == CGRect(x: -1440, y: 300, width: 1440, height: 27))
        #expect(hidden == CGRect(x: -1440, y: 275, width: 1440, height: 27))
    }

    // MARK: frame math — liquid glass island

    @Test func glassRevealedFrameIsInsetFromEdges() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = BarAutoHide.revealedFrame(screenFrame: screen, height: 40, style: .liquidGlass)
        // 8pt off each side, 3pt off the bottom.
        #expect(frame == CGRect(x: 8, y: 3, width: 1904, height: 40))
    }

    @Test func glassHiddenFrameStillLeavesTwoPixelStrip() {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let frame = BarAutoHide.hiddenFrame(screenFrame: screen, height: 40, style: .liquidGlass)
        // Revealed top is at 3 + 40 = 43; hidden top must sit 2px above the
        // screen bottom, so the island shifts down by 41.
        #expect(frame == CGRect(x: 8, y: -38, width: 1904, height: 40))
        #expect(frame.maxY == screen.minY + BarAutoHide.hiddenStripHeight)
    }

    @Test func glassFrameMathRespectsScreenOrigin() {
        let screen = CGRect(x: -1440, y: 300, width: 1440, height: 900)
        let revealed = BarAutoHide.revealedFrame(screenFrame: screen, height: 27, style: .liquidGlass)
        let hidden = BarAutoHide.hiddenFrame(screenFrame: screen, height: 27, style: .liquidGlass)
        #expect(revealed == CGRect(x: -1432, y: 303, width: 1424, height: 27))
        #expect(hidden == CGRect(x: -1432, y: 275, width: 1424, height: 27))
    }
}
