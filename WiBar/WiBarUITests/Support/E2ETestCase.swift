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
}
