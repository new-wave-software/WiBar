import Testing
import CoreGraphics
@testable import WiBar

struct BarStyleTests {

    // MARK: raw values

    @Test func liquidGlassIsRawZero() {
        // Persisted contract: existing users' stored 0 stays Liquid Glass.
        #expect(BarStyle(rawValue: 0) == .liquidGlass)
    }

    @Test func liquidGlassIsTheDefault() {
        #expect(BarStyle.default == .liquidGlass)
    }

    @Test func rawValueRoundTrips() {
        for style in BarStyle.allCases {
            #expect(BarStyle(rawValue: style.rawValue) == style)
        }
    }

    @Test func unknownRawValueDecodesToNil() {
        #expect(BarStyle(rawValue: 99) == nil)
    }

    // MARK: geometry constants

    @Test func liquidGlassGeometry() {
        #expect(BarStyle.liquidGlass.horizontalInset == 8)
        #expect(BarStyle.liquidGlass.bottomInset == 3)
        #expect(BarStyle.liquidGlass.cornerRadius == 12)
        #expect(BarStyle.liquidGlass.startMenuGap == 8)
    }

    @Test func glassBarIsACapsuleOfPills() {
        #expect(BarStyle.liquidGlass.barCornerRadius(height: 40) == 20)
        #expect(BarStyle.liquidGlass.barCornerRadius(height: 27) == 13.5)
        #expect(BarStyle.liquidGlass.tabCornerRadius >= 20)
        #expect(BarStyle.liquidGlass.tabMaxWidth == 150)
    }

    @Test func classicBarStaysSquare() {
        #expect(BarStyle.classic.barCornerRadius(height: 40) == 0)
        #expect(BarStyle.classic.tabCornerRadius == 6)
        #expect(BarStyle.classic.tabMaxWidth == 220)
    }

    @Test func classicGeometryIsAllZero() {
        #expect(BarStyle.classic.horizontalInset == 0)
        #expect(BarStyle.classic.bottomInset == 0)
        #expect(BarStyle.classic.cornerRadius == 0)
        #expect(BarStyle.classic.startMenuGap == 0)
    }
}
