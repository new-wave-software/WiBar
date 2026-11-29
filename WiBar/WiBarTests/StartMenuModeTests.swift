import Testing
@testable import WiBar

struct StartMenuModeTests {

    @Test func rawValuesFollowSettingNumbering() {
        #expect(StartMenuMode.off.rawValue == 1)
        #expect(StartMenuMode.menuBar.rawValue == 2)
        #expect(StartMenuMode.bar.rawValue == 3)
    }

    @Test func rawValueRoundTrips() {
        for mode in StartMenuMode.allCases {
            #expect(StartMenuMode(rawValue: mode.rawValue) == mode)
        }
    }

    @Test func storedModeWinsOverLegacyPosition() {
        #expect(StartMenuMode.resolve(storedRaw: 1, legacyPositionRaw: 2) == .off)
        #expect(StartMenuMode.resolve(storedRaw: 2, legacyPositionRaw: 1) == .menuBar)
        #expect(StartMenuMode.resolve(storedRaw: 3, legacyPositionRaw: 1) == .bar)
    }

    @Test func unsetModeDerivesFromLegacyPosition() {
        // Legacy left/right had a visible bar button → bar mode.
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 2) == .bar)
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 3) == .bar)
        // Legacy off was an explicit choice → stays off.
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 1) == .off)
        // Never-set / garbage → the default: bar button.
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 0) == .bar)
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 99) == .bar)
    }

    @Test func unknownStoredModeDerivesFromLegacyPosition() {
        #expect(StartMenuMode.resolve(storedRaw: 99, legacyPositionRaw: 2) == .bar)
        #expect(StartMenuMode.resolve(storedRaw: 99, legacyPositionRaw: 1) == .off)
    }

    @Test func effectiveBarEdgeIsNeverOff() {
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 2) == .left)
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 3) == .right)
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 1) == .left)
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 0) == .left)
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 99) == .left)
    }
}
