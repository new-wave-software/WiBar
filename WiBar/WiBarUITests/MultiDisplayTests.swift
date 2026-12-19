import CoreGraphics
import XCTest

/// One bar per monitor, each listing its own monitor's windows.
///
/// The second monitor is virtual (`SecondDisplay`), to the right of the VM's
/// own display with their top edges aligned. XCUITest reports positions from
/// the main display's top-left corner, so anything at or beyond the main
/// display's width is on the second one.
final class MultiDisplayTests: E2ETestCase {
    private var display: SecondDisplay?
    private let mainWidth = Double(CGDisplayBounds(CGMainDisplayID()).width)
    private let mainHeight = Double(CGDisplayBounds(CGMainDisplayID()).height)

    override func tearDown() async throws {
        display?.detach()
        try await super.tearDown()
    }

    /// Puts a fixture window on the second display. The fixture takes Cocoa
    /// coordinates: origin at the main display's bottom-left, y upward.
    private func moveToSecondDisplay(_ title: String, of fixture: FixtureApp) {
        // The fixture hears of a new display on its own schedule; until it
        // has, a frame out there does not hold. Ask again if it didn't.
        var moved = false
        for _ in 0..<3 where !moved {
            fixture.setFrame(title, x: mainWidth + 120,
                             y: mainHeight - SecondDisplay.height + 240, width: 420, height: 300)
            moved = fixture.wait(3) { $0.screenCount == 2 && $0.window(title)?.screenIndex == 1 }
        }
        XCTAssertTrue(moved, "\(title) did not move to the second display")
    }

    private func onSecondBar(_ title: String) -> Bool {
        WiBar.tab(title).exists && WiBar.tabX(title) >= mainWidth
    }

    private func onMainBar(_ title: String) -> Bool {
        WiBar.tab(title).exists && WiBar.tabX(title) < mainWidth
    }

    func testEachDisplayListsItsOwnWindows() throws {
        try WiBar.launch()
        display = try SecondDisplay.attach()
        let fixture = try launchFixture("A", windowsInOrder: ["Here", "There"])

        moveToSecondDisplay("There", of: fixture)

        expectSoon("Window on the second display is not on that display's bar") { onSecondBar("There") }
        XCTAssertTrue(onMainBar("Here"), "Window on the main display left the main bar")
        XCTAssertEqual(WiBar.tabs.matching(NSPredicate(format: "label == %@", "There")).count, 1,
                       "A window is listed on more than one bar")
    }

    func testWindowDraggedAcrossMovesBetweenBars() throws {
        try WiBar.launch()
        display = try SecondDisplay.attach()
        let fixture = try launchFixture("A", windowsInOrder: ["Rover"])
        XCTAssertTrue(onMainBar("Rover"))

        moveToSecondDisplay("Rover", of: fixture)
        expectSoon("Tab did not follow the window to the second display") { onSecondBar("Rover") }

        fixture.setFrame("Rover", x: 100, y: 300, width: 420, height: 300)
        expectSoon("Tab did not follow the window back") { onMainBar("Rover") }
    }

    func testBarAppearsWhenADisplayIsPluggedInWhileRunning() throws {
        try WiBar.launch()
        let fixture = try launchFixture("A", windowsInOrder: ["Rover"])

        display = try SecondDisplay.attach()
        moveToSecondDisplay("Rover", of: fixture)

        expectSoon("No bar on a display plugged in after WiBar started") { onSecondBar("Rover") }
    }

    func testTabMenuSendsAWindowToTheOtherDisplay() throws {
        try WiBar.launch()
        display = try SecondDisplay.attach()
        let fixture = try launchFixture("A", windowsInOrder: ["Rover"])

        Pointer.rightClick(WiBar.tab("Rover"))
        let chip = WiBar.element(WiBar.ID.menuMoveToDisplay)
        XCTAssertTrue(chip.waitForExistence(timeout: E2E.timeout),
                      "Tab menu offers no other display")
        Pointer.click(chip)

        XCTAssertTrue(fixture.wait { $0.window("Rover")?.screenIndex == 1 },
                      "Menu did not move the window to the other display")
        expectSoon("Tab did not follow the window") { onSecondBar("Rover") }
    }

    func testMinimizingRevealsTheWindowOnTheSameDisplay() throws {
        try WiBar.launch()
        display = try SecondDisplay.attach()
        let under = try launchFixture("B", windowsInOrder: ["Under"])
        let aside = try launchFixture("C", windowsInOrder: ["Aside"])
        moveToSecondDisplay("Aside", of: aside)
        expectSoon("Window never reached the second bar") { onSecondBar("Aside") }
        let front = try launchFixture("A", windowsInOrder: ["Front"])
        front.setFrame("Front", x: 160, y: 260, width: 420, height: 300)
        XCTAssertTrue(front.wait { $0.window("Front")?.screenIndex == 0 })
        expectSoon("Windows of the main display are not on its bar") {
            onMainBar("Front") && onMainBar("Under")
        }
        // The window on the other display was used after the one underneath.
        expectStack(["Front", "Aside", "Under"], of: [front, aside, under], "Windows did not open in order")

        clickToMinimize("Front", of: front)

        expectSoon("Focus did not go to the window underneath on the same display") {
            under.hasFocus("Under")
        }
        XCTAssertEqual(aside.state?.active, false, "Focus jumped to the other display")
    }

    func testSingleDisplayMenuOffersNoMove() throws {
        try WiBar.launch()
        _ = try launchFixture("A", windowsInOrder: ["Rover"])

        Pointer.rightClick(WiBar.tab("Rover"))
        XCTAssertTrue(WiBar.element(WiBar.ID.menuClose).waitForExistence(timeout: E2E.timeout))

        XCTAssertFalse(WiBar.element(WiBar.ID.menuMoveToDisplay).exists)
    }

    func testWindowsComeBackWhenTheDisplayIsUnplugged() throws {
        try WiBar.launch()
        display = try SecondDisplay.attach()
        let fixture = try launchFixture("A", windowsInOrder: ["Here", "There"])
        moveToSecondDisplay("There", of: fixture)
        expectSoon("Window never reached the second bar") { onSecondBar("There") }

        display?.detach()

        XCTAssertTrue(fixture.wait { $0.screenCount == 1 && $0.window("There")?.screenIndex == 0 },
                      "Window stayed on a display that is gone")
        expectSoon("Tab of a window from the unplugged display is missing from the main bar") {
            onMainBar("There") && onMainBar("Here")
        }
    }
}
