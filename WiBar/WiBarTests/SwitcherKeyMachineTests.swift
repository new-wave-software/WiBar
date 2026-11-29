import Testing
@testable import WiBar

struct SwitcherKeyMachineTests {
    typealias Result = (swallow: Bool, action: SwitcherAction?)

    static func tab(_ flags: SwitcherFlags, repeat isRepeat: Bool = false) -> SwitcherKeyEvent {
        .keyDown(keyCode: SwitcherKeyCode.tab, flags: flags, isRepeat: isRepeat)
    }

    static func feed(_ machine: inout SwitcherKeyMachine, _ event: SwitcherKeyEvent,
                     responsive: Bool = true, hasEntries: Bool = true) -> Result {
        machine.handle(event, mainThreadResponsive: responsive, hasEntries: hasEntries)
    }

    static let commandTab = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command])

    static func active() -> SwitcherKeyMachine {
        var m = SwitcherKeyMachine(hotkey: commandTab)
        _ = feed(&m, tab([.command]))
        return m
    }

    @Test func commandTabBegins() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([.command]))
        #expect(r.swallow)
        #expect(r.action == .begin(reverse: false))
        #expect(m.isActive)
    }

    @Test func shiftBeginsReversed() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        #expect(Self.feed(&m, Self.tab([.command, .shift])).action == .begin(reverse: true))
    }

    @Test func plainTabPassesThrough() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([]))
        #expect(!r.swallow)
        #expect(r.action == nil)
    }

    @Test func extraModifierDoesNotTrigger() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([.command, .option]))
        #expect(!r.swallow)
        #expect(r.action == nil)
        #expect(!m.isActive)
    }

    @Test func wrongModifierDoesNotTrigger() {
        var m = SwitcherKeyMachine(hotkey: SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.option]))
        let r = Self.feed(&m, Self.tab([.command]))
        #expect(!r.swallow)
        #expect(r.action == nil)
    }

    @Test func unresponsiveMainThreadPassesThrough() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([.command]), responsive: false)
        #expect(!r.swallow)
        #expect(r.action == nil)
        #expect(!m.isActive)
    }

    @Test func tabWithNoEntriesPassesThrough() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([.command]), hasEntries: false)
        #expect(!r.swallow)
        #expect(r.action == nil)
    }

    @Test func repeatTabAdvances() {
        var m = Self.active()
        let r = Self.feed(&m, Self.tab([.command], repeat: true))
        #expect(r.swallow)
        #expect(r.action == .move(.next))
    }

    @Test func shiftTabGoesBack() {
        var m = Self.active()
        #expect(Self.feed(&m, Self.tab([.command, .shift])).action == .move(.previous))
    }

    @Test func arrowsMove() {
        var m = Self.active()
        let r = Self.feed(&m, .keyDown(keyCode: SwitcherKeyCode.down, flags: [.command], isRepeat: false))
        #expect(r.swallow)
        #expect(r.action == .move(.down))
    }

    @Test func releaseCommits() {
        var m = Self.active()
        let r = Self.feed(&m, .flagsChanged([]))
        #expect(!r.swallow)
        #expect(r.action == .commit)
        #expect(!m.isActive)
    }

    @Test func shiftReleaseDoesNotCommit() {
        var m = Self.active()
        let r = Self.feed(&m, .flagsChanged([.command]))
        #expect(!r.swallow)
        #expect(r.action == nil)
        #expect(m.isActive)
    }

    @Test func escapeCancels() {
        var m = Self.active()
        let r = Self.feed(&m, .keyDown(keyCode: SwitcherKeyCode.escape, flags: [.command], isRepeat: false))
        #expect(r.swallow)
        #expect(r.action == .cancel)
        #expect(!m.isActive)
    }

    @Test func otherKeyCancelsAndPasses() {
        var m = Self.active()
        let r = Self.feed(&m, .keyDown(keyCode: 0, flags: [.command], isRepeat: false))
        #expect(!r.swallow)
        #expect(r.action == .cancel)
        #expect(!m.isActive)
    }

    @Test func tabKeyUpSwallowedWhileActive() {
        var m = Self.active()
        #expect(Self.feed(&m, .keyUp(keyCode: SwitcherKeyCode.tab)).swallow)
        var idle = SwitcherKeyMachine(hotkey: Self.commandTab)
        #expect(!Self.feed(&idle, .keyUp(keyCode: SwitcherKeyCode.tab)).swallow)
    }

    @Test func resetReturnsToIdle() {
        var m = Self.active()
        m.reset()
        #expect(!m.isActive)
    }

    @Test func passThroughPersistsUntilModifierReleased() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        #expect(!Self.feed(&m, Self.tab([.command]), responsive: false).swallow)
        // Main thread recovered, ⌘ still held: the system switcher owns this hold.
        let again = Self.feed(&m, Self.tab([.command]))
        #expect(!again.swallow)
        #expect(again.action == nil)
        _ = Self.feed(&m, .flagsChanged([]))
        #expect(Self.feed(&m, Self.tab([.command])).action == .begin(reverse: false))
    }

    @Test func idleRepeatDoesNotBegin() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        let r = Self.feed(&m, Self.tab([.command], repeat: true))
        #expect(!r.swallow)
        #expect(r.action == nil)
        #expect(!m.isActive)
    }

    // MARK: Custom shortcuts

    static let optionGrave = SwitcherHotkey(keyCode: 50, modifiers: [.option])   // ⌥`

    @Test func customKeyBegins() {
        var m = SwitcherKeyMachine(hotkey: Self.optionGrave)
        #expect(Self.feed(&m, .keyDown(keyCode: 50, flags: [.option], isRepeat: false)).action == .begin(reverse: false))
    }

    @Test func customKeyAdvancesAndShiftGoesBack() {
        var m = SwitcherKeyMachine(hotkey: Self.optionGrave)
        _ = Self.feed(&m, .keyDown(keyCode: 50, flags: [.option], isRepeat: false))
        #expect(Self.feed(&m, .keyDown(keyCode: 50, flags: [.option], isRepeat: false)).action == .move(.next))
        #expect(Self.feed(&m, .keyDown(keyCode: 50, flags: [.option, .shift], isRepeat: false)).action == .move(.previous))
        #expect(Self.feed(&m, .keyUp(keyCode: 50)).swallow)
    }

    @Test func customKeyIgnoresTabTrigger() {
        var m = SwitcherKeyMachine(hotkey: Self.optionGrave)
        #expect(Self.feed(&m, Self.tab([.option])).action == nil)
    }

    @Test func multiModifierCommitsWhenOneReleased() {
        let hotkey = SwitcherHotkey(keyCode: SwitcherKeyCode.tab, modifiers: [.command, .option])
        var m = SwitcherKeyMachine(hotkey: hotkey)
        #expect(Self.feed(&m, Self.tab([.command, .option])).action == .begin(reverse: false))
        #expect(Self.feed(&m, .flagsChanged([.command])).action == .commit)
    }

    // MARK: Recording

    @Test func recordingCapturesNextCombo() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        m.startRecording()
        #expect(Self.feed(&m, .flagsChanged([.option])).swallow == false)
        let r = Self.feed(&m, .keyDown(keyCode: 50, flags: [.option], isRepeat: false))
        #expect(r.swallow)
        #expect(r.action == .recorded(Self.optionGrave))
        #expect(!m.isRecording)
    }

    @Test func recordingCapturesCurrentShortcutWithoutStartingSession() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        m.startRecording()
        let r = Self.feed(&m, Self.tab([.command]))
        #expect(r.action == .recorded(Self.commandTab))
        #expect(!m.isActive)
    }

    @Test func plainEscapeCancelsRecording() {
        var m = SwitcherKeyMachine(hotkey: Self.commandTab)
        m.startRecording()
        let r = Self.feed(&m, .keyDown(keyCode: SwitcherKeyCode.escape, flags: [], isRepeat: false))
        #expect(r.swallow)
        #expect(r.action == .recordingCancelled)
        #expect(!m.isRecording)
    }
}
