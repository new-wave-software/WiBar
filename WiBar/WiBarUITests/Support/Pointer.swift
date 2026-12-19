import XCTest

/// Mouse clicks that leave the frontmost app frontmost.
///
/// `XCUIElement.click()` first activates the app that owns the element. A
/// person clicking WiBar's bar does no such thing — its panels never take
/// activation — and what a tab click does depends on exactly that: clicking
/// the *focused* window's tab minimizes it, and a window stops being focused
/// the moment another app is activated. So clicks on WiBar are aimed at a
/// screen point by way of the app that is already frontmost, which XCUITest
/// then has no reason to activate.
@MainActor
enum Pointer {
    static func click(_ element: XCUIElement) {
        if let point = coordinate(at: center(of: element)) { point.click() } else { element.click() }
    }

    static func rightClick(_ element: XCUIElement) {
        if let point = coordinate(at: center(of: element)) { point.rightClick() } else { element.rightClick() }
    }

    /// Two clicks in quick succession, as an impatient or habitual
    /// double-click on a tab is.
    static func doubleClick(_ element: XCUIElement) {
        if let point = coordinate(at: center(of: element)) { point.doubleClick() } else { element.doubleClick() }
    }

    private static func center(of element: XCUIElement) -> CGPoint {
        let frame = element.frame
        return CGPoint(x: frame.midX, y: frame.midY)
    }

    /// A screen point (top-left origin, as XCUITest reports frames) expressed
    /// relative to the frontmost app's menu bar; nil when no app that the
    /// tests know is frontmost.
    private static func coordinate(at point: CGPoint) -> XCUICoordinate? {
        let candidates = FixtureApp.ids.map(FixtureApp.bundleID) + ["com.apple.finder"]
        // Asking XCUITest about an app that is not running raises an exception.
        for bundleID in candidates where !E2E.running(bundleID).isEmpty {
            let app = XCUIApplication(bundleIdentifier: bundleID)
            guard app.state == .runningForeground else { continue }
            let menuBar = app.menuBars.firstMatch
            guard menuBar.exists else { continue }
            let origin = menuBar.frame.origin
            return menuBar.coordinate(withNormalizedOffset: .zero)
                .withOffset(CGVector(dx: point.x - origin.x, dy: point.y - origin.y))
        }
        return nil
    }
}
