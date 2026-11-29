import SwiftUI

/// The Start menu's one setting: where its button shows. A single picker
/// covers what is stored as two values — the mode (off, menu bar, bar) and
/// the bar edge.
struct StartButtonSection: View {
    @AppStorage(StartMenuMode.storageKey) private var startMenuModeRaw = 0
    @AppStorage(StartMenuPosition.storageKey) private var startMenuPositionRaw = StartMenuPosition.off.rawValue

    @CurrentLanguage private var lang

    private enum Placement: Hashable {
        case off, menuBar, barLeft, barRight
    }

    var body: some View {
        Section(lang[.startMenu]) {
            Picker(lang[.show], selection: placement) {
                Text(lang[.showOff]).tag(Placement.off)
                Text(lang[.showInMenuBar]).tag(Placement.menuBar)
                Text(lang[.showInBarLeft]).tag(Placement.barLeft)
                Text(lang[.showInBarRight]).tag(Placement.barRight)
            }
        }
    }

    /// Reads through the legacy derivations so pre-existing setups show
    /// their real state. Leaving the bar keeps the stored edge, so coming
    /// back to it lands on the same side.
    private var placement: Binding<Placement> {
        Binding(
            get: {
                switch StartMenuMode.resolve(storedRaw: startMenuModeRaw,
                                             legacyPositionRaw: startMenuPositionRaw) {
                case .off: .off
                case .menuBar: .menuBar
                case .bar:
                    StartMenuPosition.effectiveBarEdge(rawValue: startMenuPositionRaw) == .right
                        ? .barRight : .barLeft
                }
            },
            set: { placement in
                switch placement {
                case .off:
                    startMenuModeRaw = StartMenuMode.off.rawValue
                case .menuBar:
                    startMenuModeRaw = StartMenuMode.menuBar.rawValue
                case .barLeft:
                    startMenuPositionRaw = StartMenuPosition.left.rawValue
                    startMenuModeRaw = StartMenuMode.bar.rawValue
                case .barRight:
                    startMenuPositionRaw = StartMenuPosition.right.rawValue
                    startMenuModeRaw = StartMenuMode.bar.rawValue
                }
            })
    }
}

#if DEBUG
#Preview {
    Form {
        StartButtonSection()
    }
    .formStyle(.grouped)
    .frame(width: 488, height: 200)
}
#endif
