import Testing
@testable import WiBar

struct MinimizeEffectTests {

    @Test func rawValuesAreTheDockStrings() {
        // Contract with the Dock's own preference values.
        #expect(MinimizeEffect.genie.rawValue == "genie")
        #expect(MinimizeEffect.scale.rawValue == "scale")
        #expect(MinimizeEffect.suck.rawValue == "suck")
    }

    @Test func dockKeyAndDomain() {
        #expect(MinimizeEffect.dockDomain == "com.apple.dock")
        #expect(MinimizeEffect.dockKey == "mineffect")
    }

    @Test func decodesEveryStoredValue() {
        for effect in MinimizeEffect.allCases {
            #expect(MinimizeEffect(dockValue: effect.rawValue) == effect)
        }
    }

    @Test func unsetValueIsGenie() {
        #expect(MinimizeEffect(dockValue: nil) == .genie)
    }

    @Test func unknownValueFallsBackToGenie() {
        #expect(MinimizeEffect(dockValue: "wobble") == .genie)
    }
}
