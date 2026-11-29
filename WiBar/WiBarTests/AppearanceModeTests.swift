import Testing
@testable import WiBar

struct AppearanceModeTests {

    @Test func rawValuesFollowSettingNumbering() {
        #expect(AppearanceMode.auto.rawValue == 1)
        #expect(AppearanceMode.light.rawValue == 2)
        #expect(AppearanceMode.dark.rawValue == 3)
    }

    @Test func rawValueRoundTrips() {
        for mode in AppearanceMode.allCases {
            #expect(AppearanceMode(rawValue: mode.rawValue) == mode)
        }
    }

    @Test func unknownRawValueDecodesToNil() {
        #expect(AppearanceMode(rawValue: 0) == nil)
        #expect(AppearanceMode(rawValue: 99) == nil)
    }
}
