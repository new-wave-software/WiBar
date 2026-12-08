import Testing
@testable import WiBar

struct AccessibilityIDTests {
    @Test func plainTabCarriesOnlyThePrefix() {
        #expect(AccessibilityID.windowTab(focused: false, minimized: false) == "bar.window")
    }

    @Test func stateRidesAlongAsSuffixes() {
        #expect(AccessibilityID.windowTab(focused: true, minimized: false) == "bar.window.focused")
        #expect(AccessibilityID.windowTab(focused: false, minimized: true) == "bar.window.minimized")
        #expect(AccessibilityID.windowTab(focused: true, minimized: true) == "bar.window.focused.minimized")
    }

    @Test func everyTabIdentifierStartsWithThePrefix() {
        for focused in [false, true] {
            for minimized in [false, true] {
                #expect(AccessibilityID.windowTab(focused: focused, minimized: minimized)
                    .hasPrefix(AccessibilityID.windowTab))
            }
        }
    }
}
