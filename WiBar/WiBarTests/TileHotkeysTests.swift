import Testing
import Foundation
import CoreGraphics
@testable import WiBar

private let controlOption: SwitcherFlags = [.control, .option]

private func down(_ keyCode: UInt16, _ flags: SwitcherFlags, repeat isRepeat: Bool = false) -> SwitcherKeyEvent {
    .keyDown(keyCode: keyCode, flags: flags, isRepeat: isRepeat)
}

private func machine() -> TileKeyMachine {
    TileKeyMachine(bindings: TileHotkeys.bindings(stored: [:]))
}

struct TileHotkeysTests {
    @Test func defaultsAreDistinctAndCoverEveryAction() {
        let bindings = TileHotkeys.bindings(stored: [:])
        #expect(bindings.map(\.action) == TileHotkeyAction.allCases)
        #expect(bindings.first { $0.action == .left }?.hotkey
                == SwitcherHotkey(keyCode: SwitcherKeyCode.left, modifiers: controlOption))
        #expect(bindings.first { $0.action == .displayRight }?.hotkey
                == SwitcherHotkey(keyCode: SwitcherKeyCode.right, modifiers: [.control, .option, .command]))
    }

    @Test func packRoundTrips() {
        let hotkey = SwitcherHotkey(keyCode: 126, modifiers: [.command, .shift])
        #expect(TileHotkeys.unpack(TileHotkeys.pack(hotkey)) == hotkey)
    }

    @Test func unusableStoredValuesFallBackToTheDefault() {
        // Unset, no modifier, shift only, out of range.
        for packed in [0, 123, 123 | 8 << 16, -5, 1 << 40] {
            #expect(TileHotkeys.hotkey(for: .left, stored: ["left": packed])
                    == TileHotkeyAction.left.defaultHotkey)
        }
    }

    @Test func storedShortcutReplacesTheDefault() {
        let custom = SwitcherHotkey(keyCode: 4, modifiers: [.command, .control])
        let stored = TileHotkeys.storing(custom, for: .left, in: [:])
        #expect(TileHotkeys.hotkey(for: .left, stored: stored) == custom)
        #expect(TileHotkeys.hotkey(for: .right, stored: stored) == TileHotkeyAction.right.defaultHotkey)
        #expect(TileHotkeys.decode(TileHotkeys.encode(stored)) == stored)
    }

    @Test func storingTheDefaultDropsTheEntry() {
        let custom = SwitcherHotkey(keyCode: 4, modifiers: [.command])
        var stored = TileHotkeys.storing(custom, for: .up, in: [:])
        stored = TileHotkeys.storing(TileHotkeyAction.up.defaultHotkey, for: .up, in: stored)
        #expect(stored.isEmpty)
    }

    @Test func problems() {
        #expect(TileHotkeys.problem(SwitcherHotkey(keyCode: 4, modifiers: []), for: .left, stored: [:])
                == .needsModifier)
        #expect(TileHotkeys.problem(SwitcherHotkey(keyCode: 4, modifiers: [.shift]), for: .left, stored: [:])
                == .needsModifier)
        // Another action's default is taken; an action's own shortcut is not.
        #expect(TileHotkeys.problem(TileHotkeyAction.right.defaultHotkey, for: .left, stored: [:]) == .inUse)
        #expect(TileHotkeys.problem(TileHotkeyAction.left.defaultHotkey, for: .left, stored: [:]) == nil)
        #expect(TileHotkeys.problem(SwitcherHotkey(keyCode: 4, modifiers: [.command, .shift]),
                                    for: .left, stored: [:]) == nil)
    }

    @Test func theSwitchersShortcutAndItsShiftVariantAreTaken() {
        let commandTab = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command])
        let shifted = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command, .shift])
        #expect(TileHotkeys.problem(commandTab, for: .left, stored: [:], switcher: commandTab) == .usedBySwitcher)
        #expect(TileHotkeys.problem(shifted, for: .left, stored: [:], switcher: commandTab) == .usedBySwitcher)
        // Free while the switcher is off, and other modifiers never collide.
        #expect(TileHotkeys.problem(commandTab, for: .left, stored: [:]) == nil)
        #expect(TileHotkeys.problem(SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.option]),
                                    for: .left, stored: [:], switcher: commandTab) == nil)
    }

    @Test func aBindingOnTheSwitchersShortcutIsLeftToTheSwitcher() {
        let commandTab = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command])
        let stored = [TileHotkeyAction.layouts.rawValue: TileHotkeys.pack(commandTab)]
        #expect(TileHotkeys.bindings(stored: stored).contains { $0.action == .layouts })
        let bindings = TileHotkeys.bindings(stored: stored, switcher: commandTab)
        #expect(!bindings.contains { $0.action == .layouts })
        #expect(bindings.count == TileHotkeyAction.allCases.count - 1)
    }

    @Test func aDuplicateInStorageGoesToTheFirstAction() {
        let stored = ["right": TileHotkeys.pack(TileHotkeyAction.left.defaultHotkey)]
        let bindings = TileHotkeys.bindings(stored: stored)
        #expect(bindings.filter { $0.hotkey == TileHotkeyAction.left.defaultHotkey }.map(\.action) == [.left])
        #expect(!bindings.contains { $0.action == .right })
    }
}

struct TileKeyMachineTests {
    @Test func shortcutIsSwallowedAndReported() {
        var m = machine()
        let r = m.handle(down(SwitcherKeyCode.left, controlOption), mainThreadResponsive: true)
        #expect(r.swallow)
        #expect(r.action == .hotkey(.left))
    }

    @Test func modifiersMustMatchExactly() {
        var m = machine()
        #expect(m.handle(down(SwitcherKeyCode.left, [.control]), mainThreadResponsive: true).swallow == false)
        #expect(m.handle(down(SwitcherKeyCode.left, [.control, .option, .shift]),
                         mainThreadResponsive: true).swallow == false)
        // The extra ⌘ is a different binding, not the half-snap.
        #expect(m.handle(down(SwitcherKeyCode.left, [.control, .option, .command]),
                         mainThreadResponsive: true).action == .hotkey(.displayLeft))
    }

    @Test func repeatsAndKeyUpAreSwallowedSilently() {
        var m = machine()
        _ = m.handle(down(SwitcherKeyCode.up, controlOption), mainThreadResponsive: true)
        let again = m.handle(down(SwitcherKeyCode.up, controlOption, repeat: true), mainThreadResponsive: true)
        #expect(again.swallow)
        #expect(again.action == nil)
        #expect(m.handle(.keyUp(keyCode: SwitcherKeyCode.up), mainThreadResponsive: true).swallow)
        // Only the keyUp of a consumed press is consumed.
        #expect(m.handle(.keyUp(keyCode: SwitcherKeyCode.up), mainThreadResponsive: true).swallow == false)
    }

    @Test func nothingIsSwallowedWhileTheMainThreadHangs() {
        var m = machine()
        let r = m.handle(down(SwitcherKeyCode.left, controlOption), mainThreadResponsive: false)
        #expect(r.swallow == false)
        #expect(r.action == nil)
        // The press went to the system, so its repeats and release do too.
        #expect(m.handle(down(SwitcherKeyCode.left, controlOption, repeat: true),
                         mainThreadResponsive: true).swallow == false)
        #expect(m.handle(.keyUp(keyCode: SwitcherKeyCode.left), mainThreadResponsive: true).swallow == false)
    }

    @Test func otherKeysAndModifierChangesPass() {
        var m = machine()
        #expect(m.handle(down(0, controlOption), mainThreadResponsive: true).swallow == false)
        #expect(m.handle(.flagsChanged(controlOption), mainThreadResponsive: true).swallow == false)
    }

    @Test func escapeClosesThePickerOnlyWhileItIsOpen() {
        var m = machine()
        #expect(m.handle(down(SwitcherKeyCode.escape, []), mainThreadResponsive: true).swallow == false)
        m.pickerOpen = true
        let r = m.handle(down(SwitcherKeyCode.escape, []), mainThreadResponsive: true)
        #expect(r.swallow)
        #expect(r.action == .dismissPicker)
        #expect(m.handle(down(SwitcherKeyCode.escape, [.command]), mainThreadResponsive: true).swallow == false)
    }

    @Test func arrowsAndReturnDriveThePickerOnlyWhileItIsOpen() {
        var m = machine()
        #expect(m.handle(down(SwitcherKeyCode.left, []), mainThreadResponsive: true).swallow == false)
        #expect(m.handle(down(TileHotkeys.keyReturn, []), mainThreadResponsive: true).swallow == false)
        m.pickerOpen = true
        let move = m.handle(down(SwitcherKeyCode.down, []), mainThreadResponsive: true)
        #expect(move.swallow)
        #expect(move.action == .movePicker(.down))
        // A held arrow keeps moving; its release is swallowed too.
        #expect(m.handle(down(SwitcherKeyCode.down, [], repeat: true), mainThreadResponsive: true).action
                == .movePicker(.down))
        #expect(m.handle(.keyUp(keyCode: SwitcherKeyCode.down), mainThreadResponsive: true).swallow)
        #expect(m.handle(down(TileHotkeys.keyReturn, []), mainThreadResponsive: true).action == .confirmPicker)
        // With a modifier they belong to the app (or to a tiling shortcut).
        #expect(m.handle(down(SwitcherKeyCode.left, [.shift]), mainThreadResponsive: true).swallow == false)
        #expect(m.handle(down(SwitcherKeyCode.left, controlOption), mainThreadResponsive: true).action
                == .hotkey(.left))
    }

    @Test func pickerHighlightMovesThroughTheRows() {
        let sizes: [TileSize] = [.half, .quarter, .third]
        #expect(TilePickerNavigation.initial(current: nil, sizes: sizes) == .leftHalf)
        #expect(TilePickerNavigation.initial(current: .topRight, sizes: sizes) == .topRight)
        // A third is not offered here, so the highlight starts at the top.
        #expect(TilePickerNavigation.initial(current: .centerThird, sizes: [.half, .quarter]) == .leftHalf)
        #expect(TilePickerNavigation.moved(from: .leftHalf, .right, sizes: sizes) == .rightHalf)
        #expect(TilePickerNavigation.moved(from: .leftHalf, .left, sizes: sizes) == .leftHalf)
        #expect(TilePickerNavigation.moved(from: .bottomHalf, .right, sizes: sizes) == .bottomHalf)
        #expect(TilePickerNavigation.moved(from: .rightHalf, .down, sizes: sizes) == .topRight)
        #expect(TilePickerNavigation.moved(from: .bottomRight, .down, sizes: sizes) == .rightThird)
        #expect(TilePickerNavigation.moved(from: .centerThird, .up, sizes: sizes) == .bottomLeft)
        #expect(TilePickerNavigation.moved(from: .rightThird, .down, sizes: sizes) == .rightThird)
        #expect(TilePickerNavigation.moved(from: .leftHalf, .up, sizes: sizes) == .leftHalf)
        #expect(TilePickerNavigation.moved(from: nil, .down, sizes: sizes) == .leftHalf)
    }

    @Test func noBindingsSwallowNothing() {
        var m = TileKeyMachine()
        #expect(m.handle(down(SwitcherKeyCode.left, controlOption), mainThreadResponsive: true).swallow == false)
    }
}

struct TileHotkeyPlannerTests {
    private func step(_ action: TileHotkeyAction, _ slot: TileSlot?, maximized: Bool = false) -> TileStep? {
        TileHotkeyPlanner.step(action, slot: slot, isMaximized: maximized)
    }

    @Test func leftAndRightPickAHalf() {
        #expect(step(.left, nil) == .tile(.leftHalf))
        #expect(step(.right, nil) == .tile(.rightHalf))
        #expect(step(.right, nil, maximized: true) == .tile(.rightHalf))
        #expect(step(.left, .centerThird) == .tile(.leftHalf))
    }

    @Test func repeatedPressesCycleHalfFarHalfRestored() {
        #expect(step(.left, .leftHalf) == .tileAcross(.rightHalf, toRight: false))
        #expect(step(.left, .rightHalf) == .restore)
        #expect(step(.right, .rightHalf) == .tileAcross(.leftHalf, toRight: true))
        #expect(step(.right, .leftHalf) == .restore)
    }

    @Test func quartersSlideAcrossTheirRowThenOntoTheNextDisplay() {
        #expect(step(.left, .topRight) == .tile(.topLeft))
        #expect(step(.right, .bottomLeft) == .tile(.bottomRight))
        #expect(step(.left, .bottomLeft) == .tileAcross(.bottomRight, toRight: false))
        #expect(step(.right, .topRight) == .tileAcross(.topLeft, toRight: true))
    }

    @Test func cycleTargetWrapsAroundTheRowOfDisplays() {
        func screen(_ id: UInt32, x: CGFloat) -> ScreenInfo {
            ScreenInfo(id: id, frame: CGRect(x: x, y: 0, width: 1000, height: 800))
        }
        let screens = [screen(1, x: 0), screen(2, x: 1000), screen(3, x: -1000)]
        #expect(TileHotkeyPlanner.cycleTarget(of: 1, in: screens, toRight: true) == 2)
        #expect(TileHotkeyPlanner.cycleTarget(of: 2, in: screens, toRight: true) == 3)
        #expect(TileHotkeyPlanner.cycleTarget(of: 3, in: screens, toRight: false) == 2)
        // A single display wraps onto itself.
        #expect(TileHotkeyPlanner.cycleTarget(of: 1, in: [screen(1, x: 0)], toRight: false) == 1)
        #expect(TileHotkeyPlanner.cycleTarget(of: 9, in: screens, toRight: true) == 9)
    }

    @Test func upClimbsThenMaximizes() {
        #expect(step(.up, nil) == .maximize)
        #expect(step(.up, .leftHalf) == .tile(.topLeft))
        #expect(step(.up, .rightHalf) == .tile(.topRight))
        #expect(step(.up, .bottomRight) == .tile(.rightHalf))
        #expect(step(.up, .topLeft) == .maximize)
        #expect(step(.up, .topHalf) == .maximize)
    }

    @Test func downDescendsThenRestoresThenMinimizes() {
        #expect(step(.down, .leftHalf) == .tile(.bottomLeft))
        #expect(step(.down, .topRight) == .tile(.rightHalf))
        #expect(step(.down, .bottomLeft) == .restore)
        #expect(step(.down, .topHalf) == .restore)
        #expect(step(.down, nil, maximized: true) == .restore)
        #expect(step(.down, nil) == .minimize)
    }

    @Test func otherActionsHaveNoStep() {
        #expect(step(.layouts, nil) == nil)
        #expect(step(.displayLeft, .leftHalf) == nil)
    }

    @Test func neighborIsTheNearestDisplayOnThatSide() {
        func screen(_ id: UInt32, x: CGFloat) -> ScreenInfo {
            let frame = CGRect(x: x, y: 0, width: 1000, height: 800)
            return ScreenInfo(id: id, frame: frame, visibleFrame: frame)
        }
        let screens = [screen(1, x: 0), screen(2, x: 1000), screen(3, x: 2000), screen(4, x: -1000)]
        #expect(TileHotkeyPlanner.neighbor(of: 1, in: screens, toRight: true) == 2)
        #expect(TileHotkeyPlanner.neighbor(of: 1, in: screens, toRight: false) == 4)
        #expect(TileHotkeyPlanner.neighbor(of: 3, in: screens, toRight: true) == nil)
        #expect(TileHotkeyPlanner.neighbor(of: 9, in: screens, toRight: true) == nil)
    }
}
