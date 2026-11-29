import SwiftUI

/// Settings row for the custom switcher shortcut: click, then press the
/// combination. Plain Esc (or clicking again) cancels.
struct SwitcherShortcutRecorder: View {
    @AppStorage(SwitcherHotkey.keyCodeStorageKey) private var keyCode = -1
    @AppStorage(SwitcherHotkey.modifiersStorageKey) private var modifiers = 0
    @AppStorage(TileHotkeys.enabledStorageKey) private var tilesEnabled = TileHotkeys.enabledDefault
    @AppStorage(TileHotkeys.storageKey) private var tileData = Data()
    @State private var recording = false
    @State private var problem: SwitcherHotkey.Problem?

    @CurrentLanguage private var lang

    private var stored: SwitcherHotkey? {
        guard keyCode >= 0 else { return nil }
        let hotkey = SwitcherHotkey(keyCode: UInt16(clamping: keyCode),
                                    modifiers: SwitcherFlags(rawValue: UInt8(clamping: modifiers)))
        return hotkey.problem == nil ? hotkey : nil
    }

    private var buttonTitle: String {
        if recording { return lang[.pressShortcut] }
        guard let stored else { return lang[.recordShortcut] }
        return stored.display(keyName: KeyName.name(for: stored.keyCode))
    }

    var body: some View {
        LabeledContent(lang[.customShortcut]) {
            VStack(alignment: .trailing, spacing: 4) {
                Button(buttonTitle) {
                    if recording { cancel() } else { start() }
                }
                if let problem {
                    Text(message(for: problem))
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: SwitcherRecording.finished)) { note in
            guard recording else { return }
            recording = false
            guard let hotkey = SwitcherRecording.hotkey(from: note) else { return }
            problem = hotkey.problem ?? (usedByTiling(hotkey) ? .usedByTiling : nil)
            if problem == nil {
                keyCode = Int(hotkey.keyCode)
                modifiers = Int(hotkey.modifiers.rawValue)
            }
        }
        .onDisappear {
            if recording { cancel() }
        }
    }

    private func start() {
        problem = nil
        recording = true
        NotificationCenter.default.post(name: SwitcherRecording.start, object: nil)
    }

    private func cancel() {
        recording = false
        NotificationCenter.default.post(name: SwitcherRecording.cancel, object: nil)
    }

    /// The tiling shortcuts answer first in the event tap, so one sharing the
    /// combination (or its ⇧ variant) would keep the switcher from opening.
    private func usedByTiling(_ hotkey: SwitcherHotkey) -> Bool {
        tilesEnabled && TileHotkeys.bindings(stored: TileHotkeys.decode(tileData))
            .contains { TileHotkeys.collides($0.hotkey, withSwitcher: hotkey) }
    }

    private func message(for problem: SwitcherHotkey.Problem) -> String {
        switch problem {
        case .needsModifier: lang[.shortcutNeedsModifier]
        case .shiftReserved: lang[.shortcutShiftReserved]
        case .reservedKey: lang[.shortcutKeyReserved]
        case .usedByTiling: lang[.shortcutUsedByTiling]
        }
    }
}
