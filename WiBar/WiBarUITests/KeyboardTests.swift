import XCTest

/// The keyboard event tap: the window switcher and the tiling shortcuts.
final class KeyboardTests: E2ETestCase {
    /// Types a shortcut the way a user does — into whatever is frontmost —
    /// so it has to pass WiBar's event tap to do anything.
    private func press(_ key: XCUIKeyboardKey, _ modifiers: XCUIElement.KeyModifierFlags,
                       in fixture: FixtureApp) {
        XCUIApplication(bundleIdentifier: fixture.bundleID).typeKey(key, modifierFlags: modifiers)
    }

    func testCommandTabSwitchesToThePreviousWindow() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha", "Beta"])
        XCTAssertTrue(WiBar.tab("Beta").waitForExistence(timeout: E2E.timeout))
        // Visit Alpha, then Beta: Alpha is now the previous window.
        fixture.bringToFront("Alpha")
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }
        fixture.bringToFront("Beta")
        expectSoon("Beta never showed as focused") { WiBar.showsFocused("Beta") }

        press(.tab, .command, in: fixture)

        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.key == true },
                      "⌘Tab did not switch to the previous window")
    }

    func testCommandTabSwitchesBetweenWindowsOfDifferentApps() throws {
        try WiBar.launch()
        let first = try FixtureApp.launch("A", windows: ["Alpha"])
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }
        let second = try FixtureApp.launch("B", windows: ["Bravo"])
        expectSoon("Bravo never showed as focused") { WiBar.showsFocused("Bravo") }

        press(.tab, .command, in: second)

        XCTAssertTrue(first.wait { $0.active && $0.window("Alpha")?.key == true },
                      "⌘Tab did not bring the previous window's app forward")
    }

    func testSwitcherTurnedOffLeavesCommandTabToTheSystem() throws {
        try WiBar.launch(defaults: ["switcherEnabled": false])
        let fixture = try launchFixture("A", windowsInOrder: ["Alpha", "Beta"])
        fixture.bringToFront("Alpha")
        fixture.bringToFront("Beta")
        expectSoon("Beta never showed as focused") { WiBar.showsFocused("Beta") }

        press(.tab, .command, in: fixture)

        // The system's ⌘Tab switches apps, never between one app's windows:
        // the fixture loses the front to Finder instead of showing Alpha.
        XCTAssertTrue(fixture.wait { !$0.active }, "⌘Tab did not reach the system's app switcher")
        XCTAssertNotEqual(fixture.window("Alpha")?.key, true,
                          "WiBar still switched windows with its switcher turned off")
    }

    func testTilingShortcutsCycleThroughHalvesLikeWindows() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }
        let screen = try XCTUnwrap(fixture.state?.screen)
        let original = try XCTUnwrap(fixture.window("Alpha")?.frame)
        func frame() -> String { String(describing: fixture.window("Alpha")?.frame) }

        press(.leftArrow, [.control, .option], in: fixture)
        XCTAssertTrue(fixture.wait { state in
            guard let frame = state.window("Alpha")?.frame else { return false }
            return abs(frame.x - screen.x) <= 16 && abs(frame.maxX - screen.midX) <= 16
        }, "⌃⌥← did not tile to the left half: \(frame())")

        // The arrow pointing away from a half restores the window…
        press(.rightArrow, [.control, .option], in: fixture)
        XCTAssertTrue(fixture.wait { $0.window("Alpha")?.frame == original },
                      "⌃⌥→ did not restore the left-tiled window: \(frame())")

        // …and once more tiles it to the other side.
        press(.rightArrow, [.control, .option], in: fixture)
        XCTAssertTrue(fixture.wait { state in
            guard let frame = state.window("Alpha")?.frame else { return false }
            return abs(frame.x - screen.midX) <= 16 && abs(frame.maxX - screen.maxX) <= 16
        }, "⌃⌥→ did not tile to the right half: \(frame())")
    }

    func testTiledWindowStaysClearOfTheBar() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        expectSoon("Alpha never showed as focused") { WiBar.showsFocused("Alpha") }
        let screen = try XCTUnwrap(fixture.state?.screen)

        press(.leftArrow, [.control, .option], in: fixture)
        XCTAssertTrue(fixture.wait { state in
            guard let frame = state.window("Alpha")?.frame else { return false }
            return abs(frame.maxX - screen.midX) <= 16
        })

        // Cocoa coordinates: the bar sits at the bottom, so the window's
        // bottom edge must be above it.
        let tab = WiBar.tab("Alpha")
        let barHeight = tab.frame.height
        let bottom = try XCTUnwrap(fixture.window("Alpha")?.frame.y)
        XCTAssertGreaterThanOrEqual(bottom, screen.y + barHeight,
                                    "Tiled window reaches under the bar")
    }
}
