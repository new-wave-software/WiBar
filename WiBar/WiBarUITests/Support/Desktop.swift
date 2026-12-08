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
}
