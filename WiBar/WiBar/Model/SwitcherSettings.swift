/// Window-switcher shortcut chosen in Settings. Raw values match the picker
/// order: 1 = ⌘Tab, 2 = ⌥Tab, 3 = ⌃Tab, 4 = a recorded custom combination
/// (stored under `SwitcherHotkey`'s keys).
enum SwitcherShortcut: Int, CaseIterable, Sendable {
    case commandTab = 1
    case optionTab = 2
    case controlTab = 3
    case custom = 4

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "switcherShortcut"
    static let `default`: SwitcherShortcut = .commandTab

    /// The stored shortcut; an unset or unknown value falls back to the default.
    static func stored(rawValue: Int) -> SwitcherShortcut {
        SwitcherShortcut(rawValue: rawValue) ?? .default
    }

    /// The fixed combination of a preset; nil for `.custom`.
    var presetHotkey: SwitcherHotkey? {
        switch self {
        case .commandTab: SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command])
        case .optionTab: SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.option])
        case .controlTab: SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.control])
        case .custom: nil
        }
    }

    /// The combination to listen for. A custom one that was never recorded
    /// or isn't usable falls back to the default preset.
    func hotkey(storedKeyCode: Int, storedModifiers: Int) -> SwitcherHotkey {
        let fallback = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command])
        if self != .custom { return presetHotkey ?? fallback }
        let custom = SwitcherHotkey(keyCode: UInt16(clamping: storedKeyCode),
                                    modifiers: SwitcherFlags(rawValue: UInt8(clamping: storedModifiers)))
        return custom.problem == nil ? custom : fallback
    }
}

/// Which windows the switcher lists. Raw values match the picker order:
/// 1 = every display, 2 = only the display under the mouse pointer,
/// 3 = only the frontmost app's windows (on every display).
enum SwitcherScope: Int, CaseIterable, Sendable {
    case allDisplays = 1
    case currentDisplay = 2
    case activeApp = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "switcherScope"
    static let `default`: SwitcherScope = .currentDisplay

    static func stored(rawValue: Int) -> SwitcherScope {
        SwitcherScope(rawValue: rawValue) ?? .default
    }
}

/// Master on/off for the window switcher. Stored in UserDefaults under
/// `enabledStorageKey`; off gives the system ⌘Tab back.
enum WindowSwitcher {
    static let enabledStorageKey = "switcherEnabled"
    static let enabledDefault = true

    /// The combination the switcher listens for, from its stored settings;
    /// nil while it is off.
    static func activeHotkey(enabled: Bool, shortcutRaw: Int,
                             storedKeyCode: Int, storedModifiers: Int) -> SwitcherHotkey? {
        guard enabled else { return nil }
        return SwitcherShortcut.stored(rawValue: shortcutRaw)
            .hotkey(storedKeyCode: storedKeyCode, storedModifiers: storedModifiers)
    }
}
