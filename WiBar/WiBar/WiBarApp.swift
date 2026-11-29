import SwiftUI

@main
struct WiBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("WiBar", image: "MenuBarIcon") {
            MenuBarContent()
        }
        Settings {
            SettingsView()
        }
    }
}

/// `SettingsLink` opens the Settings scene without activating the app, and as an
/// accessory (`LSUIElement`) app WiBar's windows stay behind the frontmost app's —
/// the settings window opens (or is already open) but never comes forward.
/// SettingsOpener forces the window front regardless of activation.
private struct MenuBarContent: View {
    @Environment(\.openSettings) private var openSettings
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue

    private var lang: AppLanguage.Resolved {
        AppLanguage.resolve(storedRaw: languageRaw,
                            preferredLanguageCodes: Locale.preferredLanguages)
    }

    var body: some View {
        Button(lang[.settingsEllipsis]) {
            SettingsOpener.open(with: openSettings)
        }
        Button(lang[.sendFeedbackEllipsis]) {
            SettingsOpener.open(with: openSettings, pane: .feedback)
        }
        Divider()
        Button(lang[.quitWiBar]) { NSApp.terminate(nil) }
    }
}
