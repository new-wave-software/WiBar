import CoreGraphics
import XCTest

/// Keeps the VM's desktop to what the test put there. The bar lists every
/// window on the display, so a stray Finder window would turn up as a tab
/// in the middle of an ordering assertion.
@MainActor
enum Desktop {
    static func closeFinderWindows() {
        let finder = XCUIApplication(bundleIdentifier: "com.apple.finder")
        guard finder.windows.count > 0 else { return }
        finder.activate()
        finder.typeKey("w", modifierFlags: [.command, .option])
        E2E.wait(5) { finder.windows.count == 0 }
    }

    /// Titles of the fixtures' windows that are on screen, front to back, on
    /// every display. Read from the window server, so it is the order the
    /// user sees, whatever the apps believe.
    static func stackedTitles(of fixtures: [FixtureApp]) -> [String] {
        var titles: [Int: String] = [:]
        for window in fixtures.flatMap({ $0.state?.windows ?? [] }) {
            titles[window.number] = window.title
        }
        let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                              kCGNullWindowID) as? [[String: Any]] ?? []
        return list.compactMap { info in
            (info[kCGWindowNumber as String] as? Int).flatMap { titles[$0] }
        }
    }
}
