import Testing
@testable import WiBar

struct BarScaleTests {

    @Test func fullModeUsesBaseHeight() {
        #expect(BarScale.full.height(base: 40, dockHeight: 76) == 40)
    }

    @Test func compactModeIsTwoThirdsOfBase() {
        #expect(BarScale.compact.height(base: 40, dockHeight: 76) == 27)
    }

    @Test func dockModeUsesMeasuredDockHeight() {
        #expect(BarScale.dock.height(base: 40, dockHeight: 76) == 76)
    }

    @Test func dockModeFallsBackToBaseWithoutDock() {
        #expect(BarScale.dock.height(base: 40, dockHeight: nil) == 40)
    }

    @Test func compactIsTheDefault() {
        #expect(BarScale.default == .compact)
    }

    @Test func rawValuesFollowSettingNumbering() {
        #expect(BarScale.full.rawValue == 1)
        #expect(BarScale.compact.rawValue == 2)
        #expect(BarScale.dock.rawValue == 3)
    }

    @Test func rawValueRoundTrips() {
        for scale in BarScale.allCases {
            #expect(BarScale(rawValue: scale.rawValue) == scale)
        }
    }

    @Test func unknownRawValueDecodesToNil() {
        #expect(BarScale(rawValue: 0) == nil)
        #expect(BarScale(rawValue: 99) == nil)
    }

    @Test func toggledCompactFlipsCompactToFull() {
        #expect(BarScale.compact.toggledCompact() == .full)
    }

    @Test func toggledCompactFlipsFullToCompact() {
        #expect(BarScale.full.toggledCompact() == .compact)
    }

    @Test func toggledCompactFlipsDockToCompact() {
        #expect(BarScale.dock.toggledCompact() == .compact)
    }
}
