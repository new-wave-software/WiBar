import Testing
@testable import WiBar

struct BarTooltipsTests {

    @Test func storageKeyIsStable() {
        #expect(BarTooltips.storageKey == "showTooltips")
    }

    @Test func tooltipsAreOnByDefault() {
        #expect(BarTooltips.defaultValue == true)
    }
}
