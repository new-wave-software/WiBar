import SwiftUI

/// Window switcher settings: its shortcut (or off) and which windows it
/// lists. One picker covers what is stored as two values — the on/off
/// switch and the shortcut.
struct SwitcherPane: View {
    @AppStorage(WindowSwitcher.enabledStorageKey) private var enabled = WindowSwitcher.enabledDefault
    @AppStorage(SwitcherShortcut.storageKey) private var shortcutRaw = SwitcherShortcut.default.rawValue
    @AppStorage(SwitcherScope.storageKey) private var scopeRaw = SwitcherScope.default.rawValue

    @CurrentLanguage private var lang

    /// Picker tag for "Off"; no `SwitcherShortcut` raw value is 0.
    private static let offTag = 0

    var body: some View {
        PaneScaffold(title: lang[.windowSwitcher]) {
            Section {
                Picker(lang[.switcherShortcut], selection: shortcutSelection) {
                    Text(lang[.showOff]).tag(Self.offTag)
                    Divider()
                    ForEach(SwitcherShortcut.allCases, id: \.self) { shortcut in
                        Text(label(for: shortcut)).tag(shortcut.rawValue)
                    }
                }
                if enabled, SwitcherShortcut.stored(rawValue: shortcutRaw) == .custom {
                    SwitcherShortcutRecorder()
                }
                Picker(lang[.switcherScope], selection: $scopeRaw) {
                    Text(lang[.scopeAllDisplays]).tag(SwitcherScope.allDisplays.rawValue)
                    Text(lang[.scopeCurrentDisplay]).tag(SwitcherScope.currentDisplay.rawValue)
                    Text(lang[.scopeActiveApp]).tag(SwitcherScope.activeApp.rawValue)
                }
                .disabled(!enabled)
            } footer: {
                Text(lang[.switcherFootnote])
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// Turning the switcher off keeps the stored shortcut, so the tiling
    /// shortcuts' collision checks and a later re-enable still see it.
    private var shortcutSelection: Binding<Int> {
        Binding(
            get: { enabled ? SwitcherShortcut.stored(rawValue: shortcutRaw).rawValue : Self.offTag },
            set: { tag in
                if tag == Self.offTag {
                    enabled = false
                } else {
                    shortcutRaw = tag
                    enabled = true
                }
            })
    }

    /// Presets show their keys, which read the same in every language.
    private func label(for shortcut: SwitcherShortcut) -> String {
        guard let hotkey = shortcut.presetHotkey else { return lang[.shortcutCustom] }
        return hotkey.display(keyName: "Tab")
    }
}

#if DEBUG
#Preview {
    SwitcherPane()
        .frame(width: 488, height: 520)
}
#endif
