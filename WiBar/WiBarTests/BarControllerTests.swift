import Testing
import Foundation
@testable import WiBar

@MainActor
private final class EmptySource: WindowSource {
    func snapshot() -> WindowSnapshot {
        WindowSnapshot(cgWindows: [], axWindows: [], screens: Fix.screens,
                       apps: Fix.apps, focusedWindowID: nil)
    }
}

/// Panel lifecycle. `rebuild()` recreates the bars (at startup, on screen
/// changes and on setting changes) and must keep listening for settings;
/// only `teardown()`, on Accessibility loss, stops observing.
@MainActor
struct BarControllerTests {
    @Test func rebuildKeepsObservingSettings() {
        let controller = BarController(tracker: WindowTracker(source: EmptySource()))
        defer { controller.teardown() }
        #expect(controller.isObservingSettings)
        controller.rebuild()
        #expect(controller.isObservingSettings)
        controller.rebuild()
        #expect(controller.isObservingSettings)
    }

    @Test func teardownStopsObservingSettings() {
        let controller = BarController(tracker: WindowTracker(source: EmptySource()))
        controller.rebuild()
        controller.teardown()
        #expect(!controller.isObservingSettings)
    }
}
