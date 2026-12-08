import Testing
@testable import WiBar

struct DockDefaultsTests {

    @Test func untouchedDockGetsBothDefaults() {
        let changes = DockDefaults.changes(alreadyApplied: false, dockAutoHide: nil, dockDelay: nil)
        #expect(changes == .init(autoHide: true, revealDelaySeconds: 0.5))
    }

    @Test func visibleDockIsHidden() {
        let changes = DockDefaults.changes(alreadyApplied: false, dockAutoHide: false, dockDelay: nil)
        #expect(changes.autoHide == true)
    }

    @Test func chosenDelayIsKept() {
        let changes = DockDefaults.changes(alreadyApplied: false, dockAutoHide: true, dockDelay: 0)
        #expect(changes.isEmpty)
    }

    @Test func appliedOnlyOnce() {
        let changes = DockDefaults.changes(alreadyApplied: true, dockAutoHide: false, dockDelay: nil)
        #expect(changes.isEmpty)
    }
}
