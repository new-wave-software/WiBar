import Testing
import CoreGraphics
@testable import WiBar

struct RestoreActivationTests {
    private static func tracked(_ id: UInt32, pid: pid_t, minimized: Bool = false) -> TrackedWindow {
        MinimizeSuccessorTests.tracked(id, pid: pid, minimized: minimized)
    }

    @Test func backgroundAppWithAnotherWindowOnScreenWaitsForTheAnimation() {
        let restoring = Self.tracked(1, pid: 100, minimized: true)
        let windows = [restoring, Self.tracked(2, pid: 100), Self.tracked(3, pid: 200)]
        #expect(RestoreActivation.timing(restoring: restoring, frontPID: 200, windows: windows)
                == .afterAnimation)
    }

    @Test func backgroundAppWithNothingElseOnScreenIsActivatedAtOnce() {
        let restoring = Self.tracked(1, pid: 100, minimized: true)
        let windows = [restoring, Self.tracked(2, pid: 100, minimized: true), Self.tracked(3, pid: 200)]
        #expect(RestoreActivation.timing(restoring: restoring, frontPID: 200, windows: windows) == .now)
    }

    @Test func frontmostAppIsActivatedAtOnce() {
        let restoring = Self.tracked(1, pid: 100, minimized: true)
        let windows = [restoring, Self.tracked(2, pid: 100), Self.tracked(3, pid: 200)]
        #expect(RestoreActivation.timing(restoring: restoring, frontPID: 100, windows: windows) == .now)
    }

    @Test func otherAppsWindowsDoNotCount() {
        let restoring = Self.tracked(1, pid: 100, minimized: true)
        let windows = [restoring, Self.tracked(3, pid: 200), Self.tracked(4, pid: 300)]
        #expect(RestoreActivation.timing(restoring: restoring, frontPID: nil, windows: windows) == .now)
    }

    @Test func theRestoredWindowItselfDoesNotCount() {
        // Tracked state lags: the window may already be listed as on screen.
        let restoring = Self.tracked(1, pid: 100)
        #expect(RestoreActivation.timing(restoring: restoring, frontPID: 200, windows: [restoring]) == .now)
    }
}
