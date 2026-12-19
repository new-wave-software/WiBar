import AppKit
import XCTest

/// WiBar as the tests see it: started the way a user starts it, driven and
/// inspected only through what it puts on screen.
@MainActor
enum WiBar {
    static let bundleID = "com.new-wave-software.WiBar"
    static let app = XCUIApplication(bundleIdentifier: bundleID)

    /// Copies of the app's `AccessibilityID` values (UI tests cannot import
    /// the app module).
    enum ID {
        static let startButton = "bar.start"
        static let overflowButton = "bar.overflow"
        static let pin = "bar.pin"
        static let windowTab = "bar.window"
        static let menuMinimize = "tabmenu.minimize"
        static let menuRestore = "tabmenu.restore"
        static let menuClose = "tabmenu.close"
        static let menuPin = "tabmenu.pin"
        static let menuUnpin = "tabmenu.unpin"
        static let menuQuitApp = "tabmenu.quit"
        static let menuMoveToDisplay = "tabmenu.display"
        static let startOrderByApp = "start.orderByApp"
        static let startSettings = "start.settings"
        static let startQuit = "start.quit"
        static let permissionButton = "permission.openSettings"
    }

    /// Preferences every test starts from: English, no tooltips popping up
    /// under the pointer, the Start button on the bar's left edge, and the
    /// Dock left alone (the VM image already hides it; without this WiBar
    /// would restart the Dock on its first start).
    static let baseDefaults: [String: Any] = [
        "appLanguage": 1,
        "showTooltips": false,
        "dockDefaultsApplied": true,
        "startMenuMode": 3,
        "startMenuPosition": 2,
    ]

    /// What a first start looks like: nothing chosen yet, bar the two
    /// settings that keep the run quiet and readable.
    static let freshInstallDefaults: [String: Any] = [
        "appLanguage": 1,
        "dockDefaultsApplied": true,
    ]

    static var isRunning: Bool { !E2E.running(bundleID).isEmpty }

    /// Starts WiBar from a clean slate with `defaults` on top of the base
    /// preferences, through LaunchServices — never as a child of the test
    /// runner, which would lend it the runner's privileges.
    static func launch(defaults: [String: Any] = [:], base: [String: Any]? = nil,
                       file: StaticString = #filePath, line: UInt = #line) throws {
        let root = try E2E.requireVM()
        terminate()
        resetDefaults((base ?? baseDefaults).merging(defaults) { _, new in new })
        E2E.open(root.appendingPathComponent("WiBar.app"), background: true)
        XCTAssertTrue(E2E.wait { isRunning }, "WiBar did not start", file: file, line: line)
    }

    static func terminate() {
        E2E.kill(bundleID)
    }

    /// Replaces WiBar's whole preference domain. Must run while it is not.
    static func resetDefaults(_ values: [String: Any]) {
        E2E.run("/usr/bin/defaults", "delete", bundleID)
        for (key, value) in values {
            switch value {
            case let flag as Bool:
                E2E.run("/usr/bin/defaults", "write", bundleID, key, "-bool", flag ? "true" : "false")
            case let number as Int:
                E2E.run("/usr/bin/defaults", "write", bundleID, key, "-int", String(number))
            case let number as Double:
                E2E.run("/usr/bin/defaults", "write", bundleID, key, "-float", String(number))
            default:
                E2E.run("/usr/bin/defaults", "write", bundleID, key, "-string", "\(value)")
            }
        }
    }

    // MARK: - The bar

    /// Every window tab on every bar.
    static var tabs: XCUIElementQuery {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier BEGINSWITH %@", ID.windowTab))
    }

    /// The tab of the window titled `title`.
    static func tab(_ title: String) -> XCUIElement {
        tabs.matching(NSPredicate(format: "label == %@", title)).firstMatch
    }

    /// Titles of the tabs, left to right.
    static func tabTitles() -> [String] {
        tabs.allElementsBoundByIndex
            .map { (title: $0.label, x: $0.frame.minX) }
            .sorted { $0.x < $1.x }
            .map(\.title)
    }

    /// Whether the bar draws the window's tab as the focused one.
    static func showsFocused(_ title: String) -> Bool {
        tab(title).identifier.contains(".focused")
    }

    /// Whether the bar draws the window's tab as minimized.
    static func showsMinimized(_ title: String) -> Bool {
        tab(title).identifier.contains(".minimized")
    }

    /// Titles of the tabs the bars draw as focused; never more than one
    /// when the bars are right.
    static func focusedTabTitles() -> [String] {
        tabs.matching(NSPredicate(format: "identifier CONTAINS %@", ".focused"))
            .allElementsBoundByIndex.map(\.label)
    }

    /// The x position of a window's tab, in screen points from the main
    /// display's left edge — which tells the bars of two displays apart.
    static func tabX(_ title: String) -> CGFloat { tab(title).frame.midX }

    static func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    static func pin(_ appName: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "identifier == %@ AND label == %@", ID.pin, appName))
            .firstMatch
    }
}
