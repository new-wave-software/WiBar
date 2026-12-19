import XCTest

/// Minimizing and restoring from the bar when there is more than one window
/// to choose from: several windows of one app, windows of several apps, and
/// both at once.
///
/// A click on the focused window's tab minimizes it and gives the focus to
/// what was underneath, whichever app that belongs to; a click on a minimized
/// window's tab brings back that window and no other.
final class MinimizeRestoreTests: E2ETestCase {
    private func minimized(_ title: String, of fixture: FixtureApp) -> Bool? {
        fixture.window(title)?.minimized
    }

    // MARK: - Several windows of one app

    func testMinimizingTheFocusedWindowHandsFocusToTheAppsOtherWindow() throws {
        try WiBar.launch()
        let app = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])

        clickToMinimize("Alpha 2", of: app)

        expectSoon("The app's other window did not take over") { app.hasFocus("Alpha 1") }
        XCTAssertEqual(minimized("Alpha 1", of: app), false)
        expectSoon("Bars do not highlight the window that took over: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles() == ["Alpha 1"]
        }
        XCTAssertFalse(WiBar.showsMinimized("Alpha 1"))
    }

    func testEveryWindowOfAnAppCanBeMinimizedAndBroughtBack() throws {
        try WiBar.launch()
        let app = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])

        clickToMinimize("Alpha 2", of: app)
        clickToMinimize("Alpha 1", of: app)
        XCTAssertEqual(minimized("Alpha 2", of: app), true)
        expectSoon("A tab is highlighted with every window minimized: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles().isEmpty
        }

        clickToRestore("Alpha 1", of: app)
        XCTAssertEqual(minimized("Alpha 2", of: app), true, "Restoring one window restored another")
        XCTAssertTrue(WiBar.showsMinimized("Alpha 2"))

        clickToRestore("Alpha 2", of: app)
        XCTAssertEqual(minimized("Alpha 1", of: app), false)
        expectStack(["Alpha 2", "Alpha 1"], of: [app], "Last restored window is not in front")
    }

    func testRestoringOneOfSeveralMinimizedWindowsLeavesTheOthersMinimized() throws {
        try WiBar.launch()
        let app = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2", "Alpha 3"])
        app.minimize("Alpha 1")
        app.minimize("Alpha 2")
        expectSoon("Tabs were not marked minimized") {
            WiBar.showsMinimized("Alpha 1") && WiBar.showsMinimized("Alpha 2")
        }

        clickToRestore("Alpha 1", of: app)

        XCTAssertEqual(minimized("Alpha 2", of: app), true, "Restoring one window restored another")
        XCTAssertEqual(minimized("Alpha 3", of: app), false)
        XCTAssertTrue(WiBar.showsMinimized("Alpha 2"))
        expectStack(["Alpha 1", "Alpha 3"], of: [app], "Restored window is not in front")
    }

    func testClickingAnotherWindowOfTheSameAppSwitchesToItWithoutMinimizing() throws {
        try WiBar.launch()
        let app = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2", "Alpha 3"])

        clickToFocus("Alpha 1", of: app)
        clickToFocus("Alpha 2", of: app)

        XCTAssertEqual(app.state?.windows.map(\.timesMinimized), [0, 0, 0],
                       "Switching between an app's windows minimized one")
        expectStack(["Alpha 2", "Alpha 1", "Alpha 3"], of: [app],
                    "Windows are not stacked in the order they were clicked")

        // Minimizing the one in front goes back to the one clicked before it.
        clickToMinimize("Alpha 2", of: app)
        expectSoon("Focus did not go back to the window underneath") { app.hasFocus("Alpha 1") }
        XCTAssertEqual(minimized("Alpha 3", of: app), false)
    }

    // MARK: - Windows of different apps

    func testMinimizingRevealsTheOtherAppsWindowUnderneath() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        clickToFocus("Alpha 1", of: first)

        clickToMinimize("Alpha 1", of: first)

        expectSoon("The other app's window did not take the focus") { second.hasFocus("Bravo 1") }
        XCTAssertEqual(first.state?.active, false, "App stayed active with its window minimized")
        expectSoon("Bars do not highlight the revealed window: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles() == ["Bravo 1"]
        }

        // The focus really moved: the revealed window now minimizes on a
        // click of its own, and with nothing left on screen the first one
        // still comes back.
        clickToMinimize("Bravo 1", of: second)
        expectSoon("A tab is highlighted with every window minimized: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles().isEmpty
        }
        clickToRestore("Alpha 1", of: first)
        XCTAssertEqual(minimized("Bravo 1", of: second), true, "Restoring one app's window restored another's")
    }

    func testMinimizingPrefersTheWindowUnderneathToTheAppsOwnOtherWindow() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        let all = [first, second]
        // One window of the first app in front of the second app's, the
        // other one behind it.
        clickToFocus("Alpha 1", of: first)
        expectStack(["Alpha 1", "Bravo 1", "Alpha 2"], of: all,
                    "A click on a tab brought more than that one window forward")

        clickToMinimize("Alpha 1", of: first)

        expectSoon("Focus did not go to the window underneath") { second.hasFocus("Bravo 1") }
        XCTAssertEqual(minimized("Alpha 2", of: first), false)
        expectStack(["Bravo 1", "Alpha 2"], of: all,
                    "The minimized window's app raised its other window over what was underneath")
        expectSoon("Bars do not highlight the revealed window: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles() == ["Bravo 1"]
        }
    }

    func testMinimizingKeepsTheFocusInTheAppWhenItsOwnWindowIsUnderneath() throws {
        try WiBar.launch()
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        let all = [first, second]
        expectStack(["Alpha 2", "Alpha 1", "Bravo 1"], of: all, "Windows did not open in order")

        clickToMinimize("Alpha 2", of: first)

        expectSoon("The app's other window did not take over") { first.hasFocus("Alpha 1") }
        XCTAssertEqual(second.state?.active, false, "Another app took the focus")
        expectStack(["Alpha 1", "Bravo 1"], of: all, "Windows left on screen changed order")
        expectSoon("Bars do not highlight the window that took over: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles() == ["Alpha 1"]
        }
    }

    func testRestoringAWindowBringsItInFrontOfAnotherApp() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        first.minimize("Alpha 1")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha 1") }
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        expectSoon("Bravo 1 never had the focus") { second.hasFocus("Bravo 1") }

        clickToRestore("Alpha 1", of: first)

        XCTAssertEqual(minimized("Bravo 1", of: second), false)
        expectStack(["Alpha 1", "Bravo 1"], of: [first, second], "Restored window is not in front")

        // It has the focus for real: the next click sends it away again and
        // the other app's window is back in charge.
        clickToMinimize("Alpha 1", of: first)
        expectSoon("The other app's window did not take the focus back") { second.hasFocus("Bravo 1") }
    }

    func testRestoringOneWindowOfABackgroundAppFocusesThatWindowOnly() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        first.minimize("Alpha 1")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha 1") }
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        expectSoon("Bravo 1 never had the focus") { second.hasFocus("Bravo 1") }

        clickToRestore("Alpha 1", of: first)

        XCTAssertEqual(first.window("Alpha 2")?.key, false)
        XCTAssertEqual(minimized("Bravo 1", of: second), false)
        expectStack(["Alpha 1", "Bravo 1", "Alpha 2"], of: [first, second],
                    "Restoring one window brought the app's other window forward too")
    }

    func testRepeatedClicksKeepTogglingBetweenTheWindowAndWhatIsUnderIt() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        clickToFocus("Alpha 1", of: first)

        for round in 1...3 {
            clickToMinimize("Alpha 1", of: first)
            expectSoon("Round \(round): the window underneath did not take the focus") {
                second.hasFocus("Bravo 1")
            }
            clickToRestore("Alpha 1", of: first)
            XCTAssertEqual(minimized("Bravo 1", of: second), false)
        }

        XCTAssertEqual(first.window("Alpha 1")?.timesMinimized, 3)
        XCTAssertEqual(second.window("Bravo 1")?.timesMinimized, 0,
                       "The window underneath was minimized along the way")
    }

    func testClickOnAHiddenAppsWindowShowsTheAppAgain() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        expectSoon("Bravo 1 never had the focus") { second.hasFocus("Bravo 1") }
        first.hide()
        XCTAssertTrue(first.wait { $0.hidden }, "Fixture did not hide")
        // A hidden app's windows are off screen like minimized ones.
        expectSoon("Tabs of a hidden app are not marked minimized") {
            WiBar.showsMinimized("Alpha 1") && WiBar.showsMinimized("Alpha 2")
        }

        Pointer.click(WiBar.tab("Alpha 1"))

        XCTAssertTrue(first.wait { !$0.hidden }, "Click did not show the hidden app")
        expectSoon("Clicked window of the hidden app did not get the focus") { first.hasFocus("Alpha 1") }
        expectSoon("Tabs still marked minimized") {
            !WiBar.showsMinimized("Alpha 1") && !WiBar.showsMinimized("Alpha 2")
        }
        XCTAssertEqual(first.state?.windows.map(\.timesMinimized), [0, 0])
    }

    // MARK: - Several apps with several windows each

    func testThreeAppsWithTwoWindowsEachMinimizeAndRestoreWindowByWindow() throws {
        try WiBar.launch()
        let layout = [("A", ["Alpha 1", "Alpha 2"]), ("B", ["Bravo 1", "Bravo 2"]),
                      ("C", ["Charlie 1", "Charlie 2"])]
        var fixtures: [FixtureApp] = []
        var owner: [String: FixtureApp] = [:]
        for (id, titles) in layout {
            let fixture = try launchFixture(id, windowsInOrder: titles)
            fixtures.append(fixture)
            titles.forEach { owner[$0] = fixture }
        }
        // Hop between the apps rather than emptying one after another.
        let order = ["Alpha 1", "Bravo 1", "Charlie 1", "Alpha 2", "Bravo 2", "Charlie 2"]
        func minimizedTitles() -> Set<String> {
            Set(order.filter { owner[$0]?.window($0)?.minimized == true })
        }

        for (index, title) in order.enumerated() {
            let fixture = try XCTUnwrap(owner[title])
            // Whatever was underneath the last one has the focus by now; it
            // may or may not be this one.
            if !E2E.wait(1, until: { fixture.hasFocus(title) }) {
                clickToFocus(title, of: fixture)
            }
            clickToMinimize(title, of: fixture)
            XCTAssertEqual(minimizedTitles(), Set(order.prefix(index + 1)),
                           "Minimizing \(title) left the wrong windows on screen")
        }
        expectSoon("A tab is highlighted with every window minimized: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles().isEmpty
        }
        expectStack([], of: fixtures, "Windows are on screen after all were minimized")

        for (index, title) in order.enumerated() {
            clickToRestore(title, of: try XCTUnwrap(owner[title]))
            XCTAssertEqual(minimizedTitles(), Set(order.suffix(from: index + 1)),
                           "Restoring \(title) left the wrong windows minimized")
        }
        expectStack(order.reversed(), of: fixtures,
                    "Windows are not stacked in the order they were restored")
    }

    // MARK: - Two clicks in a row

    func testDoubleClickMinimizesAndRestoresAnAppsOnlyWindowOnScreen() throws {
        try WiBar.launch()
        let app = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        expectSoon("Alpha 1 never had the focus") { app.hasFocus("Alpha 1") }

        Pointer.doubleClick(WiBar.tab("Alpha 1"))

        // The second click is not lost to the first one's animation: the
        // window goes down once and comes back.
        XCTAssertTrue(app.wait { $0.window("Alpha 1")?.timesMinimized == 1 },
                      "First click did not minimize the window")
        XCTAssertTrue(app.wait { $0.window("Alpha 1")?.minimized == false },
                      "Second click did not restore the window")
        expectSoon("Window did not get the focus back") { app.hasFocus("Alpha 1") }
        expectSoon("Bars do not show the window back: \(WiBar.focusedTabTitles())") {
            !WiBar.showsMinimized("Alpha 1") && WiBar.focusedTabTitles() == ["Alpha 1"]
        }
        XCTAssertEqual(app.window("Alpha 1")?.timesMinimized, 1)
    }

    func testDoubleClickEndsTheSameWayOverAnotherAppsWindow() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        clickToFocus("Alpha 1", of: first)

        Pointer.doubleClick(WiBar.tab("Alpha 1"))

        XCTAssertTrue(first.wait { $0.window("Alpha 1")?.timesMinimized == 1 },
                      "First click did not minimize the window")
        XCTAssertTrue(first.wait { $0.window("Alpha 1")?.minimized == false },
                      "Second click did not restore the window")
        expectSoon("Window did not get the focus back") { first.hasFocus("Alpha 1") }
        expectSoon("Bars do not show the window back: \(WiBar.focusedTabTitles())") {
            !WiBar.showsMinimized("Alpha 1") && WiBar.focusedTabTitles() == ["Alpha 1"]
        }
        XCTAssertEqual(first.window("Alpha 1")?.timesMinimized, 1)
        XCTAssertEqual(second.window("Bravo 1")?.timesMinimized, 0)
    }

    // MARK: - The right-click menu

    private func chooseFromMenu(of title: String, _ item: String) {
        Pointer.rightClick(WiBar.tab(title))
        XCTAssertTrue(WiBar.element(item).waitForExistence(timeout: E2E.timeout),
                      "Tab menu of \(title) does not offer \(item)")
        Pointer.click(WiBar.element(item))
    }

    func testMenuMinimizeOfTheFocusedWindowRevealsTheOtherApp() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        let all = [first, second]
        clickToFocus("Alpha 1", of: first)
        expectStack(["Alpha 1", "Bravo 1", "Alpha 2"], of: all,
                    "A click on a tab brought more than that one window forward")

        chooseFromMenu(of: "Alpha 1", WiBar.ID.menuMinimize)

        XCTAssertTrue(first.wait { $0.window("Alpha 1")?.minimized == true },
                      "Menu did not minimize the window")
        expectSoon("Focus did not go to the window underneath") { second.hasFocus("Bravo 1") }
        expectStack(["Bravo 1", "Alpha 2"], of: all,
                    "The minimized window's app raised its other window over what was underneath")
    }

    func testMenuMinimizeOfABackgroundWindowLeavesTheFocusAlone() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1"])
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1", "Bravo 2"])
        expectSoon("Bravo 2 never had the focus") { second.hasFocus("Bravo 2") }

        chooseFromMenu(of: "Alpha 1", WiBar.ID.menuMinimize)

        XCTAssertTrue(first.wait { $0.window("Alpha 1")?.minimized == true },
                      "Menu did not minimize the window")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha 1") }
        XCTAssertTrue(second.hasFocus("Bravo 2"), "Minimizing a background window moved the focus")
        XCTAssertEqual(WiBar.focusedTabTitles(), ["Bravo 2"])
        XCTAssertEqual(second.state?.windows.map(\.timesMinimized), [0, 0])
    }

    func testMenuRestoreOfABackgroundAppsWindowFocusesIt() throws {
        try WiBar.launch()
        let first = try launchFixture("A", windowsInOrder: ["Alpha 1", "Alpha 2"])
        first.minimize("Alpha 1")
        expectSoon("Tab was not marked minimized") { WiBar.showsMinimized("Alpha 1") }
        let second = try launchFixture("B", windowsInOrder: ["Bravo 1"])
        expectSoon("Bravo 1 never had the focus") { second.hasFocus("Bravo 1") }

        chooseFromMenu(of: "Alpha 1", WiBar.ID.menuRestore)

        XCTAssertTrue(first.wait { $0.window("Alpha 1")?.minimized == false },
                      "Menu did not restore the window")
        expectSoon("Restored window did not get the focus") { first.hasFocus("Alpha 1") }
        XCTAssertEqual(minimized("Bravo 1", of: second), false)
        expectSoon("Bars do not highlight the restored window: \(WiBar.focusedTabTitles())") {
            WiBar.focusedTabTitles() == ["Alpha 1"]
        }
    }
}
