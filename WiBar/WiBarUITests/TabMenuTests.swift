import XCTest

/// The right-click menu of a window tab, and pinning.
final class TabMenuTests: E2ETestCase {
    private func openMenu(for title: String) {
        XCTAssertTrue(WiBar.tab(title).waitForExistence(timeout: E2E.timeout))
        Pointer.rightClick(WiBar.tab(title))
        XCTAssertTrue(WiBar.element(WiBar.ID.menuClose).waitForExistence(timeout: E2E.timeout),
                      "Tab menu did not open")
    }

    func testMenuMinimizesAndRestores() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])

        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuMinimize))
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == true },
                      "Menu did not minimize the window")
        expectSoon("Menu stayed open") { !WiBar.element(WiBar.ID.menuClose).exists }

        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha") }
        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuRestore))
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == false },
                      "Menu did not restore the window")
    }

    func testMenuClosesTheWindow() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha", "Beta"])

        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuClose))

        XCTAssertTrue(fixture.wait { $0.window("Alpha") == nil }, "Menu did not close the window")
        expectSoon("Closed window's tab stayed on the bar") { !WiBar.tab("Alpha").exists }
        XCTAssertNotNil(fixture.window("Beta"))
    }

    func testMenuQuitsTheApp() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])

        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuQuitApp))

        expectSoon("App was not quit") { !fixture.isRunning }
        expectSoon("Tab of a quit app stayed on the bar") { !WiBar.tab("Alpha").exists }
    }

    func testClickElsewhereDismissesTheMenu() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])

        openMenu(for: "Alpha")
        XCUIApplication(bundleIdentifier: fixture.bundleID).windows["Alpha"].click()

        expectSoon("Menu stayed open") { !WiBar.element(WiBar.ID.menuClose).exists }
        XCTAssertEqual(fixture.window("Alpha")?.minimized, false)
    }

    func testPinnedAppStaysOnTheBarAndLaunches() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])

        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuPin))
        fixture.send("quit", awaitAck: false)
        expectSoon("App was not quit") { !fixture.isRunning }

        // With no window left the pin shows as a launcher.
        let pin = WiBar.pin(fixture.appName)
        XCTAssertTrue(pin.waitForExistence(timeout: E2E.timeout), "Pin launcher did not appear")

        Pointer.click(pin)
        expectSoon("Pin did not launch the app") { fixture.isRunning }
        // Started without arguments the fixture opens one "Untitled" window.
        XCTAssertTrue(WiBar.tab("Untitled").waitForExistence(timeout: E2E.timeout))
        expectSoon("Launcher stayed beside the app's tab") { !pin.exists }
    }

    func testUnpinRemovesTheLauncher() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        openMenu(for: "Alpha")
        Pointer.click(WiBar.element(WiBar.ID.menuPin))

        openMenu(for: "Alpha")
        XCTAssertTrue(WiBar.element(WiBar.ID.menuUnpin).exists, "Pinned app's menu offers no unpin")
        Pointer.click(WiBar.element(WiBar.ID.menuUnpin))
        fixture.send("quit", awaitAck: false)
        expectSoon("App was not quit") { !fixture.isRunning }

        expectSoon("Tab of a quit app stayed on the bar") { !WiBar.tab("Alpha").exists }
        XCTAssertFalse(WiBar.pin(fixture.appName).exists, "Unpinned app left a launcher")
    }
}
