/// Modifier state of one keyboard event, reduced to what the switcher reads.
nonisolated struct SwitcherFlags: OptionSet, Sendable {
    let rawValue: UInt8
    static let command = SwitcherFlags(rawValue: 1 << 0)
    static let option = SwitcherFlags(rawValue: 1 << 1)
    static let control = SwitcherFlags(rawValue: 1 << 2)
    static let shift = SwitcherFlags(rawValue: 1 << 3)

    nonisolated init(rawValue: UInt8) { self.rawValue = rawValue }
}

nonisolated enum SwitcherKeyEvent: Sendable {
    case keyDown(keyCode: UInt16, flags: SwitcherFlags, isRepeat: Bool)
    case keyUp(keyCode: UInt16)
    case flagsChanged(SwitcherFlags)
}

nonisolated enum SwitcherAction: Equatable, Sendable {
    case begin(reverse: Bool)
    case move(SwitcherMove)
    case commit
    case cancel
    /// Settings is recording a shortcut and this combination was pressed.
    case recorded(SwitcherHotkey)
    /// Recording ended with a plain Esc.
    case recordingCancelled
}

/// Virtual key codes (kVK_*) the switcher reacts to.
nonisolated enum SwitcherKeyCode {
    static let tab: UInt16 = 48
    static let escape: UInt16 = 53
    static let left: UInt16 = 123
    static let right: UInt16 = 124
    static let down: UInt16 = 125
    static let up: UInt16 = 126
}

/// Decides, per keyboard event on the event-tap thread, whether the switcher
/// consumes it and what the switcher should do. Pure: the tap owns one under
/// a lock and supplies the main-thread liveness and entry count.
nonisolated struct SwitcherKeyMachine: Sendable {
    var hotkey: SwitcherHotkey
    private(set) var isActive = false
    /// Settings asked for the next key combination; it is captured here, ahead
    /// of the system, so even system shortcuts such as ⌘` can be recorded.
    private(set) var isRecording = false
    /// A press in this modifier hold already went to the system switcher;
    /// keep handing the hold to it so both switchers never show at once.
    private var passedThrough = false

    init(hotkey: SwitcherHotkey) {
        self.hotkey = hotkey
    }

    /// Recording: the next keyDown is consumed and reported (plain Esc cancels).
    /// Idle: only the shortcut (⇧ allowed, no other modifier) starts a
    /// session, and only when the main thread can serve it and there is
    /// something to switch to — otherwise the event passes through, so a hung
    /// WiBar never leaves a dead shortcut. Once one press of a hold has passed
    /// through (or the first one seen is an auto-repeat), the rest of that
    /// hold passes through too. Active: the trigger key (⇧ to go back),
    /// arrows and Esc are consumed, any other key cancels and passes through,
    /// and releasing any of the shortcut's modifiers commits. Modifier
    /// changes are never consumed.
    mutating func handle(_ event: SwitcherKeyEvent, mainThreadResponsive: Bool,
                         hasEntries: Bool) -> (swallow: Bool, action: SwitcherAction?) {
        if isRecording {
            guard case let .keyDown(keyCode, flags, _) = event else { return (false, nil) }
            isRecording = false
            if keyCode == SwitcherKeyCode.escape && flags.isEmpty { return (true, .recordingCancelled) }
            return (true, .recorded(SwitcherHotkey(keyCode: keyCode, modifiers: flags)))
        }
        let held = hotkey.modifiers
        guard isActive else {
            if case let .flagsChanged(flags) = event, !flags.isSuperset(of: held) {
                passedThrough = false
            }
            guard case let .keyDown(keyCode, flags, isRepeat) = event, keyCode == hotkey.keyCode,
                  flags.subtracting(.shift) == held else { return (false, nil) }
            guard !passedThrough, !isRepeat, mainThreadResponsive, hasEntries else {
                passedThrough = true
                return (false, nil)
            }
            isActive = true
            return (true, .begin(reverse: flags.contains(.shift)))
        }
        switch event {
        case let .keyDown(keyCode, flags, _):
            switch keyCode {
            case hotkey.keyCode: return (true, .move(flags.contains(.shift) ? .previous : .next))
            case SwitcherKeyCode.left: return (true, .move(.left))
            case SwitcherKeyCode.right: return (true, .move(.right))
            case SwitcherKeyCode.up: return (true, .move(.up))
            case SwitcherKeyCode.down: return (true, .move(.down))
            case SwitcherKeyCode.escape:
                isActive = false
                return (true, .cancel)
            default:
                isActive = false
                return (false, .cancel)
            }
        case let .keyUp(keyCode):
            let ours: Set<UInt16> = [hotkey.keyCode, SwitcherKeyCode.escape, SwitcherKeyCode.left,
                                     SwitcherKeyCode.right, SwitcherKeyCode.up, SwitcherKeyCode.down]
            return (ours.contains(keyCode), nil)
        case let .flagsChanged(flags):
            guard !flags.isSuperset(of: held) else { return (false, nil) }
            isActive = false
            return (false, .commit)
        }
    }

    mutating func reset() {
        isActive = false
        passedThrough = false
    }

    mutating func startRecording() {
        reset()
        isRecording = true
    }

    mutating func cancelRecording() {
        isRecording = false
    }
}
