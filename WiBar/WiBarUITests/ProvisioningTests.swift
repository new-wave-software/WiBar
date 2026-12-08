import XCTest

/// Not a test of WiBar: the one step of building the VM image that needs the
/// screen. macOS only lets a person at System Settings grant Accessibility,
/// so `scripts/e2e-image.sh` runs this to be that person — once, against a
/// WiBar signed with the image's own certificate. Skipped in normal runs.
@MainActor
final class ProvisioningTests: XCTestCase {
    private let settings = XCUIApplication(bundleIdentifier: "com.apple.systempreferences")
    /// The VM image's well-known account password (see E2E/lib.sh).
    private static let password = "admin"

    override func setUp() async throws {
        guard ProcessInfo.processInfo.environment["WIBAR_E2E_PROVISION"] == "1" else {
            throw XCTSkip("Runs only while the VM image is being built (scripts/e2e-image.sh).")
        }
        _ = try E2E.requireVM()
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        guard E2E.root != nil,
              ProcessInfo.processInfo.environment["WIBAR_E2E_PROVISION"] == "1" else { return }
        snapshot("Screen at the end")
        settings.terminate()
        WiBar.terminate()
    }

    private func snapshot(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    func testGrantAccessibilityToWiBar() throws {
        try WiBar.launch()
        // A trusted WiBar puts its bar up; an untrusted one asks for the grant.
        let start = WiBar.element(WiBar.ID.startButton)
        if start.waitForExistence(timeout: 5) { return }

        let ask = WiBar.element(WiBar.ID.permissionButton)
        XCTAssertTrue(ask.waitForExistence(timeout: E2E.timeout), "WiBar showed no permission window")
        // Registers WiBar in the Accessibility list and opens that pane.
        ask.click()
        XCTAssertTrue(settings.wait(for: .runningForeground, timeout: 30), "System Settings did not open")
        snapshot("System Settings opened")

        let toggle = settings.switches
            .matching(NSPredicate(format: "identifier CONTAINS[c] %@ OR label CONTAINS[c] %@", "WiBar", "WiBar"))
            .firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 30), "No WiBar switch in the Accessibility list")
        toggle.click()
        // macOS asks for the account password before it changes the list.
        // The sheet belongs to a system agent, not to System Settings, but it
        // holds the keyboard focus, so typing reaches its password field.
        Thread.sleep(forTimeInterval: 3)
        snapshot("After flipping the switch")
        settings.typeText(Self.password + "\r")

        XCTAssertTrue(start.waitForExistence(timeout: 30), "WiBar did not become trusted")

        // Leave the desktop empty: what is open now is what every clone
        // of the image starts with.
        settings.terminate()
        Desktop.closeFinderWindows()
    }
}
