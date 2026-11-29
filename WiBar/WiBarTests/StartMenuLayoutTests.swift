import Testing
import CoreGraphics
@testable import WiBar

struct StartMenuLayoutTests {
    @Test func wideDisplayGetsThePreferredWidth() {
        #expect(StartMenuLayout.width(available: 1920) == StartMenuLayout.preferredWidth)
    }

    @Test func narrowDisplayNeverExceedsWhatItHas() {
        #expect(StartMenuLayout.width(available: 700) == 700)
    }

    @Test func unknownAvailableWidthFallsBackToPreferred() {
        #expect(StartMenuLayout.width(available: 0) == StartMenuLayout.preferredWidth)
        #expect(StartMenuLayout.width(available: -10) == StartMenuLayout.preferredWidth)
    }

    @Test func preferredWidthGivesThePreferredColumns() {
        #expect(StartMenuLayout.columns(forWidth: StartMenuLayout.preferredWidth)
                == StartMenuLayout.preferredColumns)
    }

    @Test func halfWidthHalvesTheColumnsUntilTheirFloor() {
        let columns = StartMenuLayout.columns(forWidth: 440)
        #expect(columns.apps == 160)      // 132 scaled, floored at 160
        #expect(columns.places == 120)    // 96 scaled, floored at 120
        #expect(columns.noWindows == 120) // 90 scaled, floored at 120
    }

    @Test func threeQuarterWidthScalesWithoutHittingTheFloor() {
        let columns = StartMenuLayout.columns(forWidth: 660)
        #expect(columns.apps == 198)
        #expect(columns.places == 144)
        #expect(columns.noWindows == 135)
    }

    @Test func columnsNeverExceedThePreferredOnes() {
        let columns = StartMenuLayout.columns(forWidth: 4000)
        #expect(columns == StartMenuLayout.preferredColumns)
    }
}
