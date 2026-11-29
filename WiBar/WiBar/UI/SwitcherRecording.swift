import Foundation

/// Messages between Settings' shortcut recorder and the switcher's event tap
/// (owned by AppDelegate). Recording goes through the tap so it sees key
/// combinations before the system acts on them.
enum SwitcherRecording {
    /// Settings wants the next key combination.
    static let start = Notification.Name("WiBar.switcherRecordingStart")
    /// Settings stopped waiting (button clicked again, pane closed).
    static let cancel = Notification.Name("WiBar.switcherRecordingCancel")
    /// Recording ended. userInfo carries `keyCodeKey`/`modifiersKey` as Ints,
    /// or is nil when it was cancelled or the tap isn't running.
    static let finished = Notification.Name("WiBar.switcherRecordingFinished")

    static let keyCodeKey = "keyCode"
    static let modifiersKey = "modifiers"

    @MainActor
    static func post(_ hotkey: SwitcherHotkey?) {
        let userInfo = hotkey.map { [keyCodeKey: Int($0.keyCode), modifiersKey: Int($0.modifiers.rawValue)] }
        NotificationCenter.default.post(name: finished, object: nil, userInfo: userInfo)
    }

    static func hotkey(from notification: Notification) -> SwitcherHotkey? {
        guard let keyCode = notification.userInfo?[keyCodeKey] as? Int,
              let modifiers = notification.userInfo?[modifiersKey] as? Int else { return nil }
        return SwitcherHotkey(keyCode: UInt16(clamping: keyCode),
                              modifiers: SwitcherFlags(rawValue: UInt8(clamping: modifiers)))
    }
}
