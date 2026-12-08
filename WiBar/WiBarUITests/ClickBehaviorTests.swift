import XCTest

/// What a click on a tab does to the real window.
final class ClickBehaviorTests: E2ETestCase {
    func testClickFocusesABackgroundWindow() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha", "Beta"])
        fixture.bringToFront("Beta")
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        Pointer.click(WiBar.tab("Alpha"))

        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.key == true },
                      "Clicked window did not become key")
        expectSoon("Bar did not highlight the clicked window") { WiBar.showsFocused("Alpha") }
    }

    func testClickBringsAnotherAppForward() throws {
        try WiBar.launch()
        let first = try FixtureApp.launch("A", windows: ["Alpha"])
        let second = try FixtureApp.launch("B", windows: ["Bravo"])
        XCTAssertTrue(second.wait { $0.active })
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        Pointer.click(WiBar.tab("Alpha"))

        XCTAssertTrue(first.wait { $0.active && $0.window("Alpha")?.key == true },
                      "Clicked window's app did not come forward")
    }

    func testClickOnTheFocusedWindowMinimizesIt() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }

        Pointer.click(WiBar.tab("Alpha"))

        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == true },
                      "Focused window was not minimized")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha") }
    }

    func testClickOnAMinimizedWindowRestoresIt() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))
        fixture.minimize("Alpha")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha") }

        Pointer.click(WiBar.tab("Alpha"))

        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == false },
                      "Minimized window was not restored")
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.key == true },
                      "Restored window did not become key")
        expectSoon("Tab still marked minimized") { !WiBar.showsMinimized("Alpha") }
    }

    func testMinimizeThenRestoreByDoubleRoundTrip() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha", "Beta"])
        fixture.bringToFront("Alpha")
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }

        Pointer.click(WiBar.tab("Alpha"))
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == true })
        Pointer.click(WiBar.tab("Alpha"))
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.minimized == false },
                      "Second click did not restore the window")
        XCTAssertEqual(fixture.window("Beta")?.minimized, false)
    }
}
