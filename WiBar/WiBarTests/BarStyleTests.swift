import Testing
import CoreGraphics
@testable import WiBar

struct BarStyleTests {

    // MARK: raw values

    @Test func liquidGlassIsRawZero() {
        // Persisted contract: existing users' stored 0 stays Liquid Glass.
        #expect(BarStyle(rawValue: 0) == .liquidGlass)
    }

    @Test func classicIsTheDefault() {
        #expect(BarStyle.default == .classic)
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
        #expect(BarStyle.liquidGlass.bottomInset == 6)
        #expect(BarStyle.liquidGlass.cornerRadius == 12)
        #expect(BarStyle.liquidGlass.startMenuGap == 8)
    }

    @Test func classicGeometryIsAllZero() {
        #expect(BarStyle.classic.horizontalInset == 0)
        #expect(BarStyle.classic.bottomInset == 0)
        #expect(BarStyle.classic.cornerRadius == 0)
        #expect(BarStyle.classic.startMenuGap == 0)
    }
}
