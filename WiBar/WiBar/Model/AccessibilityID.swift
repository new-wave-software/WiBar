/// Accessibility identifiers of WiBar's controls: stable, language-independent
/// handles for UI automation. The end-to-end tests (`WiBarUITests`) find
/// elements by these, so renaming one means updating the tests' copy in
/// `WiBarUITests/Support/WiBarApp.swift`.
enum AccessibilityID {
    static let startButton = "bar.start"
    static let overflowButton = "bar.overflow"
    static let pin = "bar.pin"

    /// Prefix of every window tab's identifier.
    static let windowTab = "bar.window"

    /// A window tab's identifier. Identifiers are never spoken, so the tab's
    /// state rides along as suffixes: automation can tell which tab the bar
    /// draws as focused or minimized without reading pixels.
    static func windowTab(focused: Bool, minimized: Bool) -> String {
        windowTab + (focused ? ".focused" : "") + (minimized ? ".minimized" : "")
    }

    /// Rows of a window tab's right-click menu.
    enum TabMenu {
        static let bringToFront = "tabmenu.front"
        static let restore = "tabmenu.restore"
        static let minimize = "tabmenu.minimize"
        static let close = "tabmenu.close"
        static let pin = "tabmenu.pin"
        static let unpin = "tabmenu.unpin"
        static let quitApp = "tabmenu.quit"
        /// The "move to display" chips, one per other display.
        static let moveToDisplay = "tabmenu.display"
    }

    /// Rows of the Start menu's "WiBar actions" section.
    enum StartMenu {
        static let orderByApp = "start.orderByApp"
        static let hideWiBar = "start.hide"
        static let toggleBarSize = "start.toggleSize"
        static let settings = "start.settings"
        static let feedback = "start.feedback"
        static let quit = "start.quit"
    }

    /// The first-run permission window's call to action.
    static let permissionButton = "permission.openSettings"
}
