import XCTest

/// The Start button and its menu.
final class StartMenuTests: E2ETestCase {
    func testStartButtonTogglesTheMenu() throws {
        try WiBar.launch()
        let start = WiBar.element(WiBar.ID.startButton)
        XCTAssertTrue(start.waitForExistence(timeout: E2E.timeout), "No Start button on the bar")

        Pointer.click(start)
        XCTAssertTrue(WiBar.element(WiBar.ID.startSettings).waitForExistence(timeout: E2E.timeout),
                      "Start menu did not open")

        Pointer.click(start)
        expectSoon("Start menu did not close") { !WiBar.element(WiBar.ID.startSettings).exists }
    }

    func testFreshInstallShowsTheStartButton() throws {
        // StartMenuMode documents the bar button as a fresh install's default,
        // and BarController resolves it that way; the views resolve "nothing
        // stored" as hidden, so a first start shows no Start button at all.
        // Remove this marker once that is settled — it fails when the test
        // starts passing.
        try WiBar.launch(base: WiBar.freshInstallDefaults)
        _ = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))
        // An expected failure still counts as one, and stopping at the first
        // failure restarts the whole test runner.
        continueAfterFailure = true
        XCTExpectFailure("Known: a fresh install shows no Start button (views default the legacy position to off)")

        XCTAssertTrue(WiBar.element(WiBar.ID.startButton).exists,
                      "A fresh install shows no Start button")
    }

    func testStartButtonCanBeTurnedOff() throws {
        try WiBar.launch(defaults: ["startMenuMode": 1])
        _ = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        XCTAssertFalse(WiBar.element(WiBar.ID.startButton).exists)
    }

    func testStartMenuListsRunningApps() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        Pointer.click(WiBar.element(WiBar.ID.startButton))

        XCTAssertTrue(WiBar.element(WiBar.ID.startSettings).waitForExistence(timeout: E2E.timeout))
        let row = WiBar.app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == %@ OR title == %@", fixture.appName, fixture.appName))
            .firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: E2E.timeout),
                      "Running app missing from the Start menu")
    }

    func testOrderWindowsByAppRegroupsTheBar() throws {
        try WiBar.launch(defaults: ["alwaysOrderByApp": false])
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        _ = try launchFixture("B", windowsInOrder: ["Bravo"])
        first.open("Alpha 2")
        XCTAssertTrue(WiBar.tab("Alpha 2").waitForExistence(timeout: E2E.timeout))
        XCTAssertEqual(WiBar.tabTitles(), ["Alpha 1", "Bravo", "Alpha 2"])

        Pointer.click(WiBar.element(WiBar.ID.startButton))
        let order = WiBar.element(WiBar.ID.startOrderByApp)
        XCTAssertTrue(order.waitForExistence(timeout: E2E.timeout))
        Pointer.click(order)

        expectSoon("Windows were not regrouped by app: \(WiBar.tabTitles())") {
            WiBar.tabTitles() == ["Alpha 1", "Alpha 2", "Bravo"]
        }
    }

    func testSettingsOpensFromTheStartMenu() throws {
        try WiBar.launch()
        let start = WiBar.element(WiBar.ID.startButton)
        XCTAssertTrue(start.waitForExistence(timeout: E2E.timeout))

        Pointer.click(start)
        let settings = WiBar.element(WiBar.ID.startSettings)
        XCTAssertTrue(settings.waitForExistence(timeout: E2E.timeout))
        Pointer.click(settings)

        let window = WiBar.app.windows
            .matching(NSPredicate(format: "identifier == %@", "com_apple_SwiftUI_Settings_window"))
            .firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: E2E.timeout), "Settings window did not open")
        expectSoon("Start menu stayed open") { !settings.exists }
    }

    func testQuitFromTheStartMenuEndsWiBar() throws {
        try WiBar.launch()
        let start = WiBar.element(WiBar.ID.startButton)
        XCTAssertTrue(start.waitForExistence(timeout: E2E.timeout))

        Pointer.click(start)
        let quit = WiBar.element(WiBar.ID.startQuit)
        XCTAssertTrue(quit.waitForExistence(timeout: E2E.timeout))
        Pointer.click(quit)

        expectSoon("WiBar kept running") { !WiBar.isRunning }
    }
}
