import XCTest

/// First run without the Accessibility grant.
///
/// `scripts/e2e.sh` stages a second copy of the build, `WiBar-untrusted.app`,
/// signed ad hoc. macOS ties the image's grant to the image's certificate, so
/// this copy is exactly what a new user starts: the same app, not yet trusted.
/// The tests look but never press the "open settings" button — that would
/// register the untrusted copy with the system in place of the trusted one.
final class PermissionTests: E2ETestCase {
    /// The untrusted copy as XCUITest must address it: by location, since a
    /// bundle identifier resolves to the trusted copy.
    private var untrusted: XCUIApplication!

    private func launchUntrusted() throws {
        let url = try E2E.requireVM().appendingPathComponent("WiBar-untrusted.app")
        untrusted = XCUIApplication(url: url)
        WiBar.terminate()
        WiBar.resetDefaults(WiBar.baseDefaults)
        E2E.open(url, background: true)
        XCTAssertTrue(E2E.wait { WiBar.isRunning }, "WiBar did not start")
    }

    private func element(_ identifier: String) -> XCUIElement {
        untrusted.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    func testUntrustedWiBarAsksForPermissionInsteadOfShowingABar() throws {
        _ = try FixtureApp.launch("A", windows: ["Alpha"])
        try launchUntrusted()

        XCTAssertTrue(element(WiBar.ID.permissionButton).waitForExistence(timeout: E2E.timeout),
                      "No permission window on an untrusted start")
        XCTAssertFalse(element(WiBar.ID.startButton).exists, "An untrusted WiBar put up a bar")
        XCTAssertEqual(untrusted.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", WiBar.ID.windowTab)).count, 0,
                       "An untrusted WiBar put up a bar")
    }

    func testClosingThePermissionWindowQuitsWiBar() throws {
        try launchUntrusted()
        XCTAssertTrue(element(WiBar.ID.permissionButton).waitForExistence(timeout: E2E.timeout))

        untrusted.windows.firstMatch.buttons[XCUIIdentifierCloseWindow].click()

        expectSoon("WiBar kept running without its permission window") { !WiBar.isRunning }
    }

    func testTrustedBuildStillWorksAfterAnUntrustedOneRan() throws {
        try launchUntrusted()
        XCTAssertTrue(element(WiBar.ID.permissionButton).waitForExistence(timeout: E2E.timeout))

        try WiBar.launch()
        _ = try FixtureApp.launch("A", windows: ["Alpha"])

        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout),
                      "The trusted build lost its grant")
    }
}
