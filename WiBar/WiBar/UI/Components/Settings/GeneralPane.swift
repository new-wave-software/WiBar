import SwiftUI
import ServiceManagement

/// General settings: launch at login, language, the Accessibility
/// permission WiBar runs on, and links to the website and latest release.
struct GeneralPane: View {
    let accessibilityGranted: Bool

    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled
    @State private var confirmingReset = false

    @CurrentLanguage private var lang

    var body: some View {
        PaneScaffold(title: lang[.general]) {
            Section {
                Toggle(lang[.launchAtLogin], isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, enable in
                        do {
                            if enable {
                                try SMAppService.mainApp.register()
                            } else {
                                try SMAppService.mainApp.unregister()
                            }
                        } catch {
                            launchAtLogin = SMAppService.mainApp.status == .enabled
                        }
                    }
                Picker(lang[.language], selection: $languageRaw) {
                    Text(lang[.languageSystem]).tag(AppLanguage.system.rawValue)
                    // Each language is named in itself so it stays findable
                    // when the UI is in the other one.
                    Text("English").tag(AppLanguage.english.rawValue)
                    Text("日本語").tag(AppLanguage.japanese.rawValue)
                }
            }
            PermissionsSection(accessibilityGranted: accessibilityGranted)
            LinksSection()
            Section {
                Button(lang[.resetSettings]) { confirmingReset = true }
            } footer: {
                Text(lang[.resetSettingsHelp])
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .confirmationDialog(lang[.resetSettingsConfirmTitle], isPresented: $confirmingReset) {
            Button(lang[.resetSettingsConfirm], role: .destructive) {
                SettingsReset.keys.forEach(UserDefaults.standard.removeObject(forKey:))
                DockPreferences.resetToDefaults()
            }
            Button(lang[.cancel], role: .cancel) {}
        } message: {
            Text(lang[.resetSettingsHelp])
        }
    }
}

#if DEBUG
#Preview("Granted") {
    GeneralPane(accessibilityGranted: true)
        .frame(width: 488, height: 520)
}

#Preview("Not granted") {
    GeneralPane(accessibilityGranted: false)
        .frame(width: 488, height: 520)
}
#endif
