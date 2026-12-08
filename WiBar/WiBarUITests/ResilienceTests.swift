import XCTest

/// WiBar must stay usable while an app it watches stops answering.
final class ResilienceTests: E2ETestCase {
    func testBarKeepsWorkingWhileAnAppHangs() throws {
        try WiBar.launch()
        let frozen = try FixtureApp.launch("A", windows: ["Frozen"])
        let healthy = try FixtureApp.launch("B", windows: ["Bravo"])
        XCTAssertTrue(WiBar.tab("Frozen").waitForExistence(timeout: E2E.timeout))
        XCTAssertTrue(WiBar.tab("Bravo").waitForExistence(timeout: E2E.timeout))

        frozen.hang(seconds: 12)

        // A new window of a healthy app still shows up promptly…
        healthy.open("Charlie")
        XCTAssertTrue(WiBar.tab("Charlie").waitForExistence(timeout: 6),
                      "Bar stopped tracking while another app hung")
        // …and clicks still act on healthy windows.
        Pointer.click(WiBar.tab("Bravo"))
        XCTAssertTrue(healthy.wait(6) { $0.window("Bravo")?.key == true },
                      "Click was not carried out while another app hung")
        // The hung app's tab is kept, not dropped.
        XCTAssertTrue(WiBar.tab("Frozen").exists, "Hung app's tab vanished")
    }

    func testHungAppIsTrackedAgainOnceItRecovers() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        fixture.hang(seconds: 4)
        // Queued behind the hang; carried out when the app wakes up.
        fixture.send("open", ["title": "After"], awaitAck: false)

        XCTAssertTrue(WiBar.tab("After").waitForExistence(timeout: 20),
                      "Bar never picked the recovered app up again")
        XCTAssertTrue(WiBar.tab("Alpha").exists)
    }

    func testWiBarSurvivesAnAppCrash() throws {
        try WiBar.launch()
        let fixture = try FixtureApp.launch("A", windows: ["Alpha"])
        _ = try FixtureApp.launch("B", windows: ["Bravo"])
        XCTAssertTrue(WiBar.tab("Alpha").waitForExistence(timeout: E2E.timeout))

        E2E.kill(fixture.bundleID)

        expectSoon("Tab of a killed app stayed on the bar") { !WiBar.tab("Alpha").exists }
        XCTAssertTrue(WiBar.isRunning)
        XCTAssertTrue(WiBar.tab("Bravo").exists)
    }
}
