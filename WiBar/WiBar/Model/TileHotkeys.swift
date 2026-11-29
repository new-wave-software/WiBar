import CoreGraphics
import Foundation

/// What a tiling keyboard shortcut does to the focused window. Raw values are
/// persisted as the keys of the stored shortcut table. Read on the event-tap
/// thread, so it is nonisolated.
nonisolated enum TileHotkeyAction: String, CaseIterable, Sendable {
    case left, right, up, down
    /// Show the slot picker for the focused window.
    case layouts
    case displayLeft, displayRight

    /// ⌃⌥ + arrows, ⌃⌥Z for the picker, ⌃⌥⌘ + arrows across displays.
    var defaultHotkey: SwitcherHotkey {
        switch self {
        case .left: SwitcherHotkey(keyCode: SwitcherKeyCode.left, modifiers: [.control, .option])
        case .right: SwitcherHotkey(keyCode: SwitcherKeyCode.right, modifiers: [.control, .option])
        case .up: SwitcherHotkey(keyCode: SwitcherKeyCode.up, modifiers: [.control, .option])
        case .down: SwitcherHotkey(keyCode: SwitcherKeyCode.down, modifiers: [.control, .option])
        case .layouts: SwitcherHotkey(keyCode: TileHotkeys.keyZ, modifiers: [.control, .option])
        case .displayLeft:
            SwitcherHotkey(keyCode: SwitcherKeyCode.left, modifiers: [.control, .option, .command])
        case .displayRight:
            SwitcherHotkey(keyCode: SwitcherKeyCode.right, modifiers: [.control, .option, .command])
        }
    }
}

/// One tiling shortcut the event tap listens for.
nonisolated struct TileBinding: Equatable, Sendable {
    var hotkey: SwitcherHotkey
    var action: TileHotkeyAction
}

/// Settings and storage of the tiling shortcuts. They are independent of the
/// taskbar's Tile menu (`Tiling.enabledStorageKey`).
nonisolated enum TileHotkeys {
    /// UserDefaults key for the on/off switch (Bool); unset = on.
    static let enabledStorageKey = "tilingHotkeysEnabled"
    static let enabledDefault = true
    /// UserDefaults key for the customized shortcuts: JSON `[action: packed]`
    /// (Data). Actions missing from it use their default.
    static let storageKey = "tilingHotkeys"

    static let keyZ: UInt16 = 6
    static let keyReturn: UInt16 = 36
    /// Enter on the numeric keypad.
    static let keyEnter: UInt16 = 76

    enum Problem: Equatable, Sendable {
        /// Without ⌘, ⌥ or ⌃ plain typing would trigger it.
        case needsModifier
        /// Another tiling action already uses the combination.
        case inUse
        /// The window switcher listens for it (or for it without ⇧).
        case usedBySwitcher
    }

    /// Key code in the low 16 bits, modifiers above. Never 0 for a usable
    /// shortcut, since one always has a modifier.
    static func pack(_ hotkey: SwitcherHotkey) -> Int {
        Int(hotkey.keyCode) | Int(hotkey.modifiers.rawValue) << 16
    }

    static func unpack(_ packed: Int) -> SwitcherHotkey? {
        guard packed > 0, packed >> 16 <= Int(UInt8.max) else { return nil }
        let hotkey = SwitcherHotkey(keyCode: UInt16(packed & 0xFFFF),
                                    modifiers: SwitcherFlags(rawValue: UInt8(packed >> 16)))
        return hasModifier(hotkey) ? hotkey : nil
    }

    static func decode(_ data: Data) -> [String: Int] {
        (try? JSONDecoder().decode([String: Int].self, from: data)) ?? [:]
    }

    static func encode(_ stored: [String: Int]) -> Data {
        (try? JSONEncoder().encode(stored)) ?? Data()
    }

    /// The combination `action` listens for: the stored one when usable,
    /// else its default.
    static func hotkey(for action: TileHotkeyAction, stored: [String: Int]) -> SwitcherHotkey {
        stored[action.rawValue].flatMap(unpack) ?? action.defaultHotkey
    }

    /// Whether `hotkey` is one of the combinations the window switcher on
    /// `switcher` opens with: the shortcut itself or its ⇧ variant, which
    /// steps backwards.
    static func collides(_ hotkey: SwitcherHotkey, withSwitcher switcher: SwitcherHotkey) -> Bool {
        hotkey.keyCode == switcher.keyCode
            && hotkey.modifiers.subtracting(.shift) == switcher.modifiers.subtracting(.shift)
    }

    /// Every action's binding. A combination claimed twice (hand-edited
    /// defaults) goes to the first action in declaration order, and one the
    /// active window switcher (`switcher`, nil when it is off) opens with is
    /// left to the switcher.
    static func bindings(stored: [String: Int], switcher: SwitcherHotkey? = nil) -> [TileBinding] {
        var result: [TileBinding] = []
        for action in TileHotkeyAction.allCases {
            let hotkey = hotkey(for: action, stored: stored)
            guard !result.contains(where: { $0.hotkey == hotkey }) else { continue }
            if let switcher, collides(hotkey, withSwitcher: switcher) { continue }
            result.append(TileBinding(hotkey: hotkey, action: action))
        }
        return result
    }

    /// Why `hotkey` can't become `action`'s shortcut; nil when it can.
    /// `switcher` is the active window switcher's shortcut, nil when it is off.
    static func problem(_ hotkey: SwitcherHotkey, for action: TileHotkeyAction,
                        stored: [String: Int], switcher: SwitcherHotkey? = nil) -> Problem? {
        guard hasModifier(hotkey) else { return .needsModifier }
        if let switcher, collides(hotkey, withSwitcher: switcher) { return .usedBySwitcher }
        let taken = TileHotkeyAction.allCases.contains { other in
            other != action && self.hotkey(for: other, stored: stored) == hotkey
        }
        return taken ? .inUse : nil
    }

    /// `stored` with `hotkey` recorded for `action`; recording an action's
    /// default drops its entry.
    static func storing(_ hotkey: SwitcherHotkey, for action: TileHotkeyAction,
                        in stored: [String: Int]) -> [String: Int] {
        var stored = stored
        stored[action.rawValue] = hotkey == action.defaultHotkey ? nil : pack(hotkey)
        return stored
    }

    private static func hasModifier(_ hotkey: SwitcherHotkey) -> Bool {
        !hotkey.modifiers.isDisjoint(with: [.command, .option, .control])
    }
}

/// What the event tap reports for the tiling shortcuts.
nonisolated enum TileKeyAction: Equatable, Sendable {
    case hotkey(TileHotkeyAction)
    /// Plain Esc while the slot picker is open.
    case dismissPicker
    /// A plain arrow while the slot picker is open.
    case movePicker(TilePickerMove)
    /// Plain Return or Enter while the slot picker is open.
    case confirmPicker
}

/// A step of the slot picker's keyboard highlight.
nonisolated enum TilePickerMove: Sendable {
    case left, right, up, down

    init?(keyCode: UInt16) {
        switch keyCode {
        case SwitcherKeyCode.left: self = .left
        case SwitcherKeyCode.right: self = .right
        case SwitcherKeyCode.up: self = .up
        case SwitcherKeyCode.down: self = .down
        default: return nil
        }
    }
}

/// Keyboard navigation of the slot picker: one row of slots per offered size.
enum TilePickerNavigation {
    /// The slot highlighted when the picker opens: the window's own, else
    /// the first one offered.
    static func initial(current: TileSlot?, sizes: [TileSize]) -> TileSlot? {
        let offered = sizes.flatMap(\.slots)
        if let current, offered.contains(current) { return current }
        return offered.first
    }

    /// The slot one step from `slot`. Left and right stop at the row's ends;
    /// up and down land on the slot nearest above or below (rows differ in
    /// length) and stop at the first and last row.
    static func moved(from slot: TileSlot?, _ move: TilePickerMove, sizes: [TileSize]) -> TileSlot? {
        let rows = sizes.map(\.slots)
        guard let slot, let row = rows.firstIndex(where: { $0.contains(slot) }),
              let column = rows[row].firstIndex(of: slot)
        else { return initial(current: nil, sizes: sizes) }
        switch move {
        case .left: return rows[row][max(column - 1, 0)]
        case .right: return rows[row][min(column + 1, rows[row].count - 1)]
        case .up, .down:
            let target = min(max(row + (move == .up ? -1 : 1), 0), rows.count - 1)
            guard target != row else { return slot }
            let centre = (Double(column) + 0.5) / Double(rows[row].count)
            return rows[target][min(Int(centre * Double(rows[target].count)), rows[target].count - 1)]
        }
    }
}

/// Decides, per keyboard event on the event-tap thread, whether a tiling
/// shortcut consumes it. Pure: the tap owns one under its lock.
nonisolated struct TileKeyMachine: Sendable {
    var bindings: [TileBinding] = []
    /// The slot picker is on screen: plain Esc closes it, plain arrows move
    /// its highlight and Return applies the highlighted slot.
    var pickerOpen = false
    /// Keys whose keyDown was consumed, so their repeats and keyUp are too.
    private var held: Set<UInt16> = []

    /// A keyDown matching a binding exactly (same modifiers, nothing extra)
    /// is consumed and reported once; its auto-repeats are consumed silently,
    /// except a held picker arrow, which keeps moving the highlight.
    /// Nothing is consumed while the main thread can't act on it, so a hung
    /// WiBar never leaves dead shortcuts.
    mutating func handle(_ event: SwitcherKeyEvent,
                         mainThreadResponsive: Bool) -> (swallow: Bool, action: TileKeyAction?) {
        switch event {
        case let .keyDown(keyCode, flags, isRepeat):
            if isRepeat {
                guard held.contains(keyCode) else { return (false, nil) }
                let move = pickerOpen && flags.isEmpty ? TilePickerMove(keyCode: keyCode) : nil
                return (true, move.map(TileKeyAction.movePicker))
            }
            held.remove(keyCode)
            guard mainThreadResponsive else { return (false, nil) }
            if pickerOpen, flags.isEmpty, let action = Self.pickerAction(keyCode) {
                held.insert(keyCode)
                return (true, action)
            }
            guard let binding = bindings.first(where: {
                $0.hotkey.keyCode == keyCode && $0.hotkey.modifiers == flags
            }) else { return (false, nil) }
            held.insert(keyCode)
            return (true, .hotkey(binding.action))
        case let .keyUp(keyCode):
            return (held.remove(keyCode) != nil, nil)
        case .flagsChanged:
            return (false, nil)
        }
    }

    mutating func reset() {
        held = []
    }

    private static func pickerAction(_ keyCode: UInt16) -> TileKeyAction? {
        switch keyCode {
        case SwitcherKeyCode.escape: .dismissPicker
        case TileHotkeys.keyReturn, TileHotkeys.keyEnter: .confirmPicker
        default: TilePickerMove(keyCode: keyCode).map(TileKeyAction.movePicker)
        }
    }
}

/// What one arrow shortcut does to a window.
enum TileStep: Equatable, Sendable {
    case tile(TileSlot)
    /// Into that slot on the next display to the left or right, wrapping
    /// around the row of displays (`TileHotkeyPlanner.cycleTarget`).
    case tileAcross(TileSlot, toRight: Bool)
    case maximize
    /// Back to the frame it had before WiBar tiled or maximized it.
    case restore
    case minimize
}

/// The Windows-style snap ladder behind the arrow shortcuts.
enum TileHotkeyPlanner {
    /// Left/right pick that half, or slide a quarter across in its row.
    /// Pressed again at that edge the window carries on to the far side of
    /// the next display that way (of its own display when there is one
    /// only), and the arrow pointing away from a half restores it: left
    /// cycles left half → right half → restored, as Windows does.
    /// Up climbs: bottom quarter → half → top quarter, anything else
    /// maximizes. Down descends: maximized or otherwise tiled → restored,
    /// top quarter → half → bottom quarter, and an untiled window minimizes.
    /// nil for the actions that aren't arrows.
    static func step(_ action: TileHotkeyAction, slot: TileSlot?, isMaximized: Bool) -> TileStep? {
        switch action {
        case .left:
            switch slot {
            case .leftHalf: .tileAcross(.rightHalf, toRight: false)
            case .rightHalf: .restore
            case .topLeft: .tileAcross(.topRight, toRight: false)
            case .bottomLeft: .tileAcross(.bottomRight, toRight: false)
            case .topRight: .tile(.topLeft)
            case .bottomRight: .tile(.bottomLeft)
            default: .tile(.leftHalf)
            }
        case .right:
            switch slot {
            case .rightHalf: .tileAcross(.leftHalf, toRight: true)
            case .leftHalf: .restore
            case .topRight: .tileAcross(.topLeft, toRight: true)
            case .bottomRight: .tileAcross(.bottomLeft, toRight: true)
            case .topLeft: .tile(.topRight)
            case .bottomLeft: .tile(.bottomRight)
            default: .tile(.rightHalf)
            }
        case .up:
            switch slot {
            case .leftHalf: .tile(.topLeft)
            case .rightHalf: .tile(.topRight)
            case .bottomLeft: .tile(.leftHalf)
            case .bottomRight: .tile(.rightHalf)
            default: .maximize
            }
        case .down:
            switch slot {
            case .leftHalf: .tile(.bottomLeft)
            case .rightHalf: .tile(.bottomRight)
            case .topLeft: .tile(.leftHalf)
            case .topRight: .tile(.rightHalf)
            case .some: .restore
            case nil: isMaximized ? .restore : .minimize
            }
        case .layouts, .displayLeft, .displayRight:
            nil
        }
    }

    /// The display next to `screenID` on that side: the nearest one whose
    /// centre lies further left (or right). nil at the end of the row.
    static func neighbor(of screenID: UInt32, in screens: [ScreenInfo], toRight: Bool) -> UInt32? {
        guard let current = screens.first(where: { $0.id == screenID }) else { return nil }
        let origin = current.frame.midX
        let candidates = screens.filter {
            $0.id != screenID && (toRight ? $0.frame.midX > origin : $0.frame.midX < origin)
        }
        return candidates.min { abs($0.frame.midX - origin) < abs($1.frame.midX - origin) }?.id
    }

    /// Where a window leaving `screenID` over its left (or right) edge lands:
    /// the neighbor on that side, else the display at the other end of the
    /// row — `screenID` itself when it is the only one.
    static func cycleTarget(of screenID: UInt32, in screens: [ScreenInfo], toRight: Bool) -> UInt32 {
        guard screens.contains(where: { $0.id == screenID }) else { return screenID }
        if let next = neighbor(of: screenID, in: screens, toRight: toRight) { return next }
        let ends = screens.sorted { $0.frame.midX < $1.frame.midX }
        return (toRight ? ends.first : ends.last)?.id ?? screenID
    }
}
