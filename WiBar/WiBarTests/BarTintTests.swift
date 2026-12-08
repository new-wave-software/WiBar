import Testing
@testable import WiBar

struct BarTintTests {
    @Test func defaultLiesInsideSliderRange() {
        #expect(BarTint.range.contains(BarTint.default))
    }

    @Test func activeChipAlwaysReadsAboveTheBar() {
        for tint in [BarTint.range.lowerBound, BarTint.default, BarTint.range.upperBound] {
            #expect(BarTint.activeFillOpacity(for: tint) > tint)
        }
    }

    @Test func activeFillStaysTranslucentAtMaxTint() {
        #expect(BarTint.activeFillOpacity(for: BarTint.range.upperBound) < 1)
    }

    @Test func weakTintKeepsThemeForeground() {
        #expect(!BarTint.flipsForeground(for: BarTint.range.lowerBound))
        #expect(!BarTint.flipsForeground(for: BarTint.default))
        #expect(!BarTint.flipsForeground(for: 0.49))
    }

    @Test func strongTintFlipsForeground() {
        #expect(BarTint.flipsForeground(for: 0.5))
        #expect(BarTint.flipsForeground(for: BarTint.range.upperBound))
    }

    @Test func strokeIsNeverWeakerThanFillAcrossRange() {
        for tint in [BarTint.range.lowerBound, BarTint.default, BarTint.range.upperBound] {
            let fill = BarTint.activeFillOpacity(for: tint)
            let stroke = BarTint.activeStrokeOpacity(for: tint)
            #expect(stroke >= fill && stroke <= 1)
        }
    }
}
