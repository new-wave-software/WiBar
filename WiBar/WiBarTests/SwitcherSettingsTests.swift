import Testing
@testable import WiBar

struct SwitcherSettingsTests {
    @Test func shortcutDefaultsToCommandTab() {
        #expect(SwitcherShortcut.stored(rawValue: 0) == .commandTab)
        #expect(SwitcherShortcut.stored(rawValue: 2) == .optionTab)
        #expect(SwitcherShortcut.optionTab.presetHotkey == SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.option]))
        #expect(SwitcherShortcut.stored(rawValue: 4) == .custom)
        #expect(SwitcherShortcut.custom.presetHotkey == nil)
    }

    @Test func scopeDefaultsToCurrentDisplay() {
        #expect(SwitcherScope.stored(rawValue: 0) == .currentDisplay)
        #expect(SwitcherScope.stored(rawValue: 1) == .allDisplays)
        #expect(SwitcherScope.stored(rawValue: 99) == .currentDisplay)
        #expect(SwitcherScope.stored(rawValue: 2) == .currentDisplay)
        #expect(SwitcherScope.stored(rawValue: 3) == .activeApp)
    }

    @Test func storageKeysAreDistinct() {
        let keys = [SwitcherShortcut.storageKey, SwitcherScope.storageKey, WindowSwitcher.enabledStorageKey,
                    SwitcherHotkey.keyCodeStorageKey, SwitcherHotkey.modifiersStorageKey]
        #expect(Set(keys).count == 5)
    }

    @Test func switcherStringsTranslated() {
        #expect(L10n.string(.windowSwitcher, .english) == "Window Switcher")
        #expect(L10n.string(.windowSwitcher, .japanese) == "ウインドウスイッチャー")
    }

    @Test func customHotkeyFallsBackToDefaultWhenUnsetOrInvalid() {
        let valid = SwitcherHotkey(keyCode: 50, modifiers: [.option])
        #expect(SwitcherShortcut.custom.hotkey(storedKeyCode: 50, storedModifiers: Int(valid.modifiers.rawValue)) == valid)
        #expect(SwitcherShortcut.custom.hotkey(storedKeyCode: 0, storedModifiers: 0)
                == SwitcherShortcut.default.presetHotkey)
        #expect(SwitcherShortcut.optionTab.hotkey(storedKeyCode: 50, storedModifiers: 2)
                == SwitcherShortcut.optionTab.presetHotkey)
    }
}
