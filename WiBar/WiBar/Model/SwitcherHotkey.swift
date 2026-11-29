/// A window-switcher shortcut: modifiers held plus a trigger key, pressed
/// again (⇧ to go back) while the modifiers stay down. Read on the event-tap
/// thread, so it is nonisolated.
nonisolated struct SwitcherHotkey: Equatable, Sendable {
    var keyCode: UInt16
    var modifiers: SwitcherFlags

    /// UserDefaults keys for the custom shortcut; stored as Ints.
    static let keyCodeStorageKey = "switcherCustomKeyCode"
    static let modifiersStorageKey = "switcherCustomModifiers"

    enum Problem: Equatable, Sendable {
        /// Without ⌘, ⌥ or ⌃ there is no hold to release, and plain typing would trigger it.
        case needsModifier
        /// ⇧ is how the switcher steps backwards.
        case shiftReserved
        /// Esc and the arrows navigate inside the switcher.
        case reservedKey
        /// A tiling shortcut already uses it (or its ⇧ variant). Never
        /// returned by `problem`: only Settings knows the tiling shortcuts.
        case usedByTiling
    }

    /// Why this combination can't be a switcher shortcut; nil when it can.
    var problem: Problem? {
        if modifiers.isDisjoint(with: [.command, .option, .control]) { return .needsModifier }
        if modifiers.contains(.shift) { return .shiftReserved }
        let reserved: Set<UInt16> = [SwitcherKeyCode.escape, SwitcherKeyCode.left, SwitcherKeyCode.right,
                                     SwitcherKeyCode.up, SwitcherKeyCode.down]
        if reserved.contains(keyCode) { return .reservedKey }
        return nil
    }

    /// Modifier symbols in the order macOS menus use (⌃⌥⇧⌘), then the key.
    func display(keyName: String) -> String {
        var symbols = ""
        if modifiers.contains(.control) { symbols += "⌃" }
        if modifiers.contains(.option) { symbols += "⌥" }
        if modifiers.contains(.shift) { symbols += "⇧" }
        if modifiers.contains(.command) { symbols += "⌘" }
        return "\(symbols) \(keyName)"
    }

    /// Names for keys that type no visible character (or the same one on every
    /// layout); nil means ask the keyboard layout.
    static func specialKeyName(_ keyCode: UInt16) -> String? {
        switch keyCode {
        case 48: "Tab"
        case 123: "←"
        case 124: "→"
        case 125: "↓"
        case 126: "↑"
        case 49: "Space"
        case 36: "↩"
        case 51: "⌫"
        case 117: "⌦"
        case 115: "↖"
        case 119: "↘"
        case 116: "⇞"
        case 121: "⇟"
        case 122: "F1"
        case 120: "F2"
        case 99: "F3"
        case 118: "F4"
        case 96: "F5"
        case 97: "F6"
        case 98: "F7"
        case 100: "F8"
        case 101: "F9"
        case 109: "F10"
        case 103: "F11"
        case 111: "F12"
        default: nil
        }
    }
}
