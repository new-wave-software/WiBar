import Testing
@testable import WiBar

struct StartMenuPositionTests {

    @Test func rawValuesFollowSettingNumbering() {
        #expect(StartMenuPosition.off.rawValue == 1)
        #expect(StartMenuPosition.left.rawValue == 2)
        #expect(StartMenuPosition.right.rawValue == 3)
    }

    @Test func rawValueRoundTrips() {
        for position in StartMenuPosition.allCases {
            #expect(StartMenuPosition(rawValue: position.rawValue) == position)
        }
    }

    @Test func unknownRawValueDecodesToNil() {
        #expect(StartMenuPosition(rawValue: 0) == nil)
        #expect(StartMenuPosition(rawValue: 99) == nil)
    }
}
