import Testing
@testable import WiBar

struct SwitcherHotkeyTests {
    @Test func validComboPasses() {
        #expect(SwitcherHotkey(keyCode: 50, modifiers: [.option]).problem == nil)
        #expect(SwitcherHotkey(keyCode: 48, modifiers: [.command, .control]).problem == nil)
    }

    @Test func needsCommandOptionOrControl() {
        #expect(SwitcherHotkey(keyCode: 48, modifiers: []).problem == .needsModifier)
        #expect(SwitcherHotkey(keyCode: 48, modifiers: [.shift]).problem == .needsModifier)
    }

    @Test func shiftIsReserved() {
        #expect(SwitcherHotkey(keyCode: 48, modifiers: [.command, .shift]).problem == .shiftReserved)
    }

    @Test func navigationKeysAreReserved() {
        for key in [SwitcherKeyCode.escape, SwitcherKeyCode.left, SwitcherKeyCode.right,
                    SwitcherKeyCode.up, SwitcherKeyCode.down] {
            #expect(SwitcherHotkey(keyCode: key, modifiers: [.command]).problem == .reservedKey)
        }
    }

    @Test func displayOrdersModifiersLikeMacOS() {
        let hotkey = SwitcherHotkey(keyCode: 48, modifiers: [.command, .option, .control])
        #expect(hotkey.display(keyName: "Tab") == "⌃⌥⌘ Tab")
    }

    @Test func specialKeyNames() {
        #expect(SwitcherHotkey.specialKeyName(48) == "Tab")
        #expect(SwitcherHotkey.specialKeyName(49) == "Space")
        #expect(SwitcherHotkey.specialKeyName(122) == "F1")
        #expect(SwitcherHotkey.specialKeyName(0) == nil)
    }
}
