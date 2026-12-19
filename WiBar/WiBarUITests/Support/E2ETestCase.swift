import XCTest

/// Base of every end-to-end test: refuses to run outside the test VM, starts
/// each test with no fixture apps and no WiBar, and leaves a screenshot
/// behind when a test fails.
@MainActor
class E2ETestCase: XCTestCase {
    override func setUp() async throws {
        _ = try E2E.requireVM()
        continueAfterFailure = false
        FixtureApp.killAll()
        WiBar.terminate()
        SecondDisplay.removeLeftovers()
        Desktop.closeFinderWindows()
    }

    override func tearDown() async throws {
        guard E2E.root != nil else { return }
        if (testRun?.failureCount ?? 0) > 0 {
            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "Screen at failure"
            shot.lifetime = .keepAlways
            add(shot)
        }
        FixtureApp.killAll()
        WiBar.terminate()
    }

    /// Starts a fixture and opens its windows one at a time, each only after
    /// the bar shows the one before. Windows that turn up together are listed
    /// in the system's stacking order; opened like this, their tabs are in
    /// the order given. WiBar must be running.
    func launchFixture(_ id: String, windowsInOrder titles: [String],
                       file: StaticString = #filePath, line: UInt = #line) throws -> FixtureApp {
        let fixture = try FixtureApp.launch(id, windows: Array(titles.prefix(1)), file: file, line: line)
        for (index, title) in titles.enumerated() {
            if index > 0 { fixture.open(title) }
            XCTAssertTrue(WiBar.tab(title).waitForExistence(timeout: E2E.timeout),
                          "No tab for \(title)", file: file, line: line)
        }
        return fixture
    }

    /// Asserts that `condition` comes true within `timeout`.
    func expectSoon(_ message: @autoclosure () -> String, timeout: TimeInterval = E2E.timeout,
                    file: StaticString = #filePath, line: UInt = #line,
                    _ condition: () -> Bool) {
        XCTAssertTrue(E2E.wait(timeout, until: condition), message(), file: file, line: line)
    }

    // MARK: - Tab clicks with a known outcome

    /// Clicks the tab of a window that is on screen without the focus and
    /// waits until the window has it and the bars say so.
    func clickToFocus(_ title: String, of fixture: FixtureApp,
                      file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(WiBar.tab(title).waitForExistence(timeout: E2E.timeout),
                      "No tab for \(title)", file: file, line: line)
        Pointer.click(WiBar.tab(title))
        expectSoon("Click on its tab did not focus \(title)", file: file, line: line) {
            fixture.hasFocus(title)
        }
        expectSoon("Bars do not highlight \(title) alone: \(WiBar.focusedTabTitles())",
                   file: file, line: line) { WiBar.focusedTabTitles() == [title] }
    }

    /// Clicks the tab of the window that has the focus and waits until the
    /// window is in the Dock and its tab says so.
    func clickToMinimize(_ title: String, of fixture: FixtureApp,
                         file: StaticString = #filePath, line: UInt = #line) {
        expectSoon("\(title) should have had the focus before the click", file: file, line: line) {
            fixture.hasFocus(title)
        }
        Pointer.click(WiBar.tab(title))
        XCTAssertTrue(fixture.wait { $0.window(title)?.minimized == true },
                      "Click on the focused \(title) did not minimize it", file: file, line: line)
        expectSoon("Tab of \(title) is not marked minimized", file: file, line: line) {
            WiBar.showsMinimized(title) && !WiBar.showsFocused(title)
        }
    }

    /// Clicks the tab of a minimized window and waits until the window is
    /// back with the focus and the bars say so.
    func clickToRestore(_ title: String, of fixture: FixtureApp,
                        file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertEqual(fixture.window(title)?.minimized, true,
                       "\(title) should have been minimized before the click", file: file, line: line)
        Pointer.click(WiBar.tab(title))
        XCTAssertTrue(fixture.wait { $0.window(title)?.minimized == false },
                      "Click on the minimized \(title) did not restore it", file: file, line: line)
        expectSoon("Restored \(title) did not get the focus", file: file, line: line) {
            fixture.hasFocus(title)
        }
        expectSoon("Bars do not show \(title) restored and focused: \(WiBar.focusedTabTitles())",
                   file: file, line: line) {
            !WiBar.showsMinimized(title) && WiBar.focusedTabTitles() == [title]
        }
    }

    /// Asserts the fixtures' on-screen windows settle in this order, front
    /// to back.
    func expectStack(_ titles: [String], of fixtures: [FixtureApp], _ message: String,
                     file: StaticString = #filePath, line: UInt = #line) {
        expectSoon("\(message): on screen, front to back, are \(Desktop.stackedTitles(of: fixtures))",
                   file: file, line: line) { Desktop.stackedTitles(of: fixtures) == titles }
    }
}
