import AppKit
import SwiftUI

/// Opens the SwiftUI Settings scene and forces its window to the front.
///
/// As an accessory (`LSUIElement`) app, WiBar's cooperative `NSApp.activate()`
/// can be declined by the system, and `openSettings()` then leaves the window
/// buried behind other apps' windows (verified via CGWindowList: the window
/// exists on screen but sits below every full-size editor window).
/// `orderFrontRegardless()` lifts it above other apps without requiring the
/// activation request to be granted.
@MainActor
enum SettingsOpener {
    /// Opens Settings showing a specific pane. SettingsView reads the
    /// selection through @AppStorage, so seeding the key first also works when
    /// the window is already open.
    static func open(with openSettings: OpenSettingsAction, pane: SettingsPaneID) {
        UserDefaults.standard.set(pane.rawValue, forKey: SettingsPaneID.storageKey)
        open(with: openSettings)
    }

    static func open(with openSettings: OpenSettingsAction) {
        NSApp.activate()
        openSettings()
        // The window is created by openSettings() but ordered behind; hop the
        // run loop once so it exists before forcing it front.
        DispatchQueue.main.async {
            guard let window = NSApp.windows.first(where: {
                $0.identifier?.rawValue == "com_apple_SwiftUI_Settings_window"
            }) else { return }
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
    }
}
