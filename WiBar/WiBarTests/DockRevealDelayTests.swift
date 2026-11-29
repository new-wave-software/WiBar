import Testing
@testable import WiBar

struct DockRevealDelayTests {

    @Test func dockKeyAndDomain() {
        // Contract with the Dock's own preference.
        #expect(DockRevealDelay.dockDomain == "com.apple.dock")
        #expect(DockRevealDelay.dockKey == "autohide-delay")
    }

    @Test func secondsPerPreset() {
        #expect(DockRevealDelay.systemDefault.seconds == nil)
        #expect(DockRevealDelay.none.seconds == 0)
        #expect(DockRevealDelay.halfSecond.seconds == 0.5)
        #expect(DockRevealDelay.oneSecond.seconds == 1)
        #expect(DockRevealDelay.twoSeconds.seconds == 2)
        #expect(DockRevealDelay.threeSeconds.seconds == 3)
    }

    @Test func everyPresetRoundTrips() {
        for delay in DockRevealDelay.allCases {
            #expect(DockRevealDelay(dockValue: delay.seconds) == delay)
        }
    }

    @Test func unsetValueIsSystemDefault() {
        #expect(DockRevealDelay(dockValue: nil) == .systemDefault)
    }

    @Test func handWrittenValueShowsAsNearestPreset() {
        #expect(DockRevealDelay(dockValue: 0.1) == .none)
        #expect(DockRevealDelay(dockValue: 1.8) == .twoSeconds)
        #expect(DockRevealDelay(dockValue: 10) == .threeSeconds)
        #expect(DockRevealDelay(dockValue: -1) == .none)
    }

    @Test func nonFiniteValueIsSystemDefault() {
        #expect(DockRevealDelay(dockValue: .nan) == .systemDefault)
        #expect(DockRevealDelay(dockValue: .infinity) == .systemDefault)
    }
}
