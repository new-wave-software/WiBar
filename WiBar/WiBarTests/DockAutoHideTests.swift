import Testing
@testable import WiBar

struct DockAutoHideTests {

    @Test func dockKeyAndDomain() {
        // Contract with the Dock's own preference.
        #expect(DockAutoHide.dockDomain == "com.apple.dock")
        #expect(DockAutoHide.dockKey == "autohide")
    }

    @Test func decodesStoredValue() {
        #expect(DockAutoHide.isOn(dockValue: true))
        #expect(!DockAutoHide.isOn(dockValue: false))
    }

    @Test func unsetValueIsOff() {
        #expect(!DockAutoHide.isOn(dockValue: nil))
    }
}
