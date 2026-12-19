import XCTest

/// The bar lists the windows that exist, in a stable order.
final class WindowTrackingTests: E2ETestCase {
    func testOpenWindowsAppearAsTabsInOpeningOrder() throws {
        try WiBar.launch()
        _ = try launchFixture("A", windowsInOrder: ["Alpha", "Beta", "Gamma"])

        XCTAssertEqual(WiBar.tabTitles(), ["Alpha", "Beta", "Gamma"])
    }

    func testWindowsOpenBeforeWiBarStartsAreListed() throws {
        _ = try FixtureApp.launch("A", windows: ["Early"])
        try WiBar.launch()

        XCTAssertTrue(WiBar.tab("Early").waitForExistence(timeout: E2E.timeout))
    }

    func testNewWindowAppendsAndClosedWindowDisappears() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])

        fixture.open("Gamma")
        XCTAssertTrue(WiBar.tab("Gamma").waitForExistence(timeout: E2E.timeout))
        XCTAssertEqual(WiBar.tabTitles(), ["Alpha", "Beta", "Gamma"])

        fixture.close("Alpha")
        expectSoon("Closed window's tab stayed on the bar") { !WiBar.tab("Alpha").exists }
        XCTAssertEqual(WiBar.tabTitles(), ["Beta", "Gamma"])
    }

    func testRetitledWindowKeepsItsPlace() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])

        fixture.retitle("Alpha", to: "Zeta")

        XCTAssertTrue(WiBar.tab("Zeta").waitForExistence(timeout: E2E.timeout))
        XCTAssertFalse(WiBar.tab("Alpha").exists)
        XCTAssertEqual(WiBar.tabTitles(), ["Zeta", "Beta"])
    }

    func testWindowsOfSeveralAppsShareTheBar() throws {
        try WiBar.launch()
        _ = try launchFixture("A", windowsInOrder: ["Alpha"])
        _ = try launchFixture("B", windowsInOrder: ["Bravo"])

        XCTAssertEqual(WiBar.tabTitles(), ["Alpha", "Bravo"])
    }

    func testWithoutGroupingNewWindowsGoToTheEnd() throws {
        try WiBar.launch(defaults: ["alwaysOrderByApp": false])
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        _ = try launchFixture("B", windowsInOrder: ["Bravo"])

        first.open("Alpha 2")

        XCTAssertTrue(WiBar.tab("Alpha 2").waitForExistence(timeout: E2E.timeout))
        XCTAssertEqual(WiBar.tabTitles(), ["Alpha 1", "Bravo", "Alpha 2"])
    }

    func testGroupingByAppKeepsAnAppsWindowsTogether() throws {
        // On unless turned off.
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        _ = try launchFixture("B", windowsInOrder: ["Bravo"])

        first.open("Alpha 2")

        XCTAssertTrue(WiBar.tab("Alpha 2").waitForExistence(timeout: E2E.timeout))
        expectSoon("New window did not join its app's group: \(WiBar.tabTitles())") {
            WiBar.tabTitles() == ["Alpha 1", "Alpha 2", "Bravo"]
        }
    }

    func testMinimizedWindowStaysOnTheBarMarkedMinimized() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])

        fixture.minimize("Alpha")

        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha") }
        XCTAssertFalse(WiBar.showsMinimized("Beta"))
        XCTAssertEqual(WiBar.tabTitles(), ["Alpha", "Beta"])
    }

    func testYellowButtonKeepsAnUnlistedMinimizedWindowRestorable() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])
        XCTAssertTrue(fixture.send("omitMinimized"))
        let app = XCUIApplication(bundleIdentifier: fixture.bundleID)
        app.windows["Beta"].buttons[XCUIIdentifierMinimizeWindow].click()
        XCTAssertTrue(fixture.wait { $0.window("Beta")?.minimized == true })

        // Wait for a successful AX read of this app after the animation.
        // During a timeout WiBar keeps the old tabs anyway.
        fixture.retitle("Alpha", to: "Renamed")
        XCTAssertTrue(WiBar.tab("Renamed").waitForExistence(timeout: E2E.timeout))
        XCTAssertEqual(WiBar.tabTitles(), ["Renamed", "Beta"])
        XCTAssertTrue(WiBar.showsMinimized("Beta"))
        clickToRestore("Beta", of: fixture)
        XCTAssertEqual(WiBar.tabTitles(), ["Renamed", "Beta"])
    }

    func testLastUnlistedMinimizedWindowUpdatesUntilClosed() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha"])
        XCTAssertTrue(fixture.send("omitMinimized"))
        fixture.minimize("Alpha")
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == true })

        // AXWindows is now empty. The individual window still answers.
        fixture.retitle("Alpha", to: "Renamed")
        XCTAssertTrue(WiBar.tab("Renamed").waitForExistence(timeout: E2E.timeout))
        XCTAssertTrue(WiBar.showsMinimized("Renamed"))
        fixture.close("Renamed")
        expectSoon("Closed window's tab stayed on the bar") { WiBar.tabs.count == 0 }
    }

    func testFocusedWindowIsHighlighted() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha", "Beta"])
        XCTAssertTrue(WiBar.tab("Beta").waitForExistence(timeout: E2E.timeout))

        fixture.bringToFront("Alpha")
        expectSoon("Alpha was not highlighted") {
            WiBar.showsFocused("Alpha") && !WiBar.showsFocused("Beta")
        }

        fixture.bringToFront("Beta")
        expectSoon("Highlight did not follow the focus") {
            WiBar.showsFocused("Beta") && !WiBar.showsFocused("Alpha")
        }
    }

    func testQuittingAnAppRemovesItsTabs() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])
        _ = try launchFixture("B", windowsInOrder: ["Bravo"])

        fixture.send("quit", awaitAck: false)

        expectSoon("Tabs of a quit app stayed on the bar") {
            !WiBar.tab("Alpha").exists && !WiBar.tab("Beta").exists
        }
        XCTAssertEqual(WiBar.tabTitles(), ["Bravo"])
    }
}
