import SwiftUI

/// Tiling pane section for the keyboard shortcuts: the on/off switch and one
/// recorder row per action. Click a row's button, then press the combination;
/// plain Esc (or clicking again) cancels. Recording goes through the event
/// tap, like the switcher's recorder.
struct TileShortcutsSection: View {
    @AppStorage(TileHotkeys.enabledStorageKey) private var enabled = TileHotkeys.enabledDefault
    @AppStorage(TileHotkeys.storageKey) private var storedData = Data()
    @AppStorage(WindowSwitcher.enabledStorageKey) private var switcherEnabled = WindowSwitcher.enabledDefault
    @AppStorage(SwitcherShortcut.storageKey) private var switcherShortcutRaw = SwitcherShortcut.default.rawValue
    @AppStorage(SwitcherHotkey.keyCodeStorageKey) private var switcherKeyCode = -1
    @AppStorage(SwitcherHotkey.modifiersStorageKey) private var switcherModifiers = 0
    @State private var recording: TileHotkeyAction?
    @State private var problem: (action: TileHotkeyAction, problem: TileHotkeys.Problem)?

    @CurrentLanguage private var lang

    private var stored: [String: Int] { TileHotkeys.decode(storedData) }

    /// The window switcher's shortcut while it is on: it wins any collision.
    private var switcher: SwitcherHotkey? {
        WindowSwitcher.activeHotkey(enabled: switcherEnabled, shortcutRaw: switcherShortcutRaw,
                                    storedKeyCode: switcherKeyCode, storedModifiers: switcherModifiers)
    }

    var body: some View {
        Section {
            Toggle(isOn: $enabled) {
                Text(lang[.tilingHotkeysEnabled])
                Text(lang[.tilingHotkeysHelp])
            }
            ForEach(TileHotkeyAction.allCases, id: \.self) { action in
                row(for: action)
            }
            .disabled(!enabled)
            LabeledContent("") {
                Button(lang[.restoreDefaultShortcuts]) {
                    cancel()
                    problem = nil
                    storedData = Data()
                }
                .disabled(!enabled || stored.isEmpty)
            }
        } header: {
            Text(lang[.tilingShortcuts])
        }
        .onReceive(NotificationCenter.default.publisher(for: SwitcherRecording.finished)) { note in
            guard let action = recording else { return }
            recording = nil
            guard let hotkey = SwitcherRecording.hotkey(from: note) else { return }
            if let found = TileHotkeys.problem(hotkey, for: action, stored: stored, switcher: switcher) {
                problem = (action, found)
            } else {
                storedData = TileHotkeys.encode(TileHotkeys.storing(hotkey, for: action, in: stored))
            }
        }
        .onChange(of: enabled) {
            if !enabled { cancel() }
        }
        .onDisappear { cancel() }
    }

    private func row(for action: TileHotkeyAction) -> some View {
        LabeledContent(label(for: action)) {
            VStack(alignment: .trailing, spacing: 4) {
                Button(title(for: action)) {
                    if recording == action { cancel() } else { start(action) }
                }
                if let problem, problem.action == action {
                    Text(message(for: problem.problem))
                        .font(.footnote)
                        .foregroundStyle(.red)
                } else if let switcher, TileHotkeys.collides(TileHotkeys.hotkey(for: action, stored: stored),
                                                             withSwitcher: switcher) {
                    // The switcher's shortcut was changed onto this one
                    // later; the tiling action is off until either moves.
                    Text(message(for: .usedBySwitcher))
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
    }

    private func title(for action: TileHotkeyAction) -> String {
        if recording == action { return lang[.pressShortcut] }
        let hotkey = TileHotkeys.hotkey(for: action, stored: stored)
        return hotkey.display(keyName: KeyName.name(for: hotkey.keyCode))
    }

    private func start(_ action: TileHotkeyAction) {
        // One recording at a time: the tap captures a single combination.
        cancel()
        problem = nil
        recording = action
        NotificationCenter.default.post(name: SwitcherRecording.start, object: nil)
    }

    private func cancel() {
        guard recording != nil else { return }
        recording = nil
        NotificationCenter.default.post(name: SwitcherRecording.cancel, object: nil)
    }

    private func label(for action: TileHotkeyAction) -> String {
        switch action {
        case .left: lang[.tileLeftHalf]
        case .right: lang[.tileRightHalf]
        case .up: lang[.tileHotkeyUp]
        case .down: lang[.tileHotkeyDown]
        case .layouts: lang[.tileHotkeyLayouts]
        case .displayLeft: lang[.tileHotkeyDisplayLeft]
        case .displayRight: lang[.tileHotkeyDisplayRight]
        }
    }

    private func message(for problem: TileHotkeys.Problem) -> String {
        switch problem {
        case .needsModifier: lang[.shortcutNeedsModifier]
        case .inUse: lang[.shortcutInUse]
        case .usedBySwitcher: lang[.shortcutUsedBySwitcher]
        }
    }
}

#if DEBUG
#Preview {
    Form {
        TileShortcutsSection()
    }
    .formStyle(.grouped)
    .frame(width: 475, height: 450)
}
#endif
