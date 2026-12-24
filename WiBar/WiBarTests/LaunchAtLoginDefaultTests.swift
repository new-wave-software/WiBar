import Testing
@testable import WiBar

struct LaunchAtLoginDefaultTests {

    @Test func freshInstallIsEnabled() {
        #expect(LaunchAtLoginDefault.shouldEnable(alreadyApplied: false, existingInstall: false, isEnabled: false))
    }

    @Test func existingInstallKeepsItsChoice() {
        #expect(!LaunchAtLoginDefault.shouldEnable(alreadyApplied: false, existingInstall: true, isEnabled: false))
    }

    @Test func appliedOnceNeverOverridesTheUser() {
        #expect(!LaunchAtLoginDefault.shouldEnable(alreadyApplied: true, existingInstall: false, isEnabled: false))
    }

    @Test func alreadyEnabledNeedsNothing() {
        #expect(!LaunchAtLoginDefault.shouldEnable(alreadyApplied: false, existingInstall: false, isEnabled: true))
    }
}
