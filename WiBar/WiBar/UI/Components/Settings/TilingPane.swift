import SwiftUI

/// Tiling settings: the feature switch, which sizes the Tile menu offers,
/// the gap between tiled windows, and the keyboard shortcuts.
struct TilingPane: View {
    @AppStorage(Tiling.enabledStorageKey) private var enabled = Tiling.enabledDefault
    @AppStorage(Tiling.quartersStorageKey) private var offersQuarters = Tiling.quartersDefault
    @AppStorage(Tiling.thirdsStorageKey) private var offersThirds = Tiling.thirdsDefault
    @AppStorage(Tiling.gapStorageKey) private var gap = Tiling.gapNone
    @AppStorage(TileHotkeys.enabledStorageKey) private var hotkeysEnabled = TileHotkeys.enabledDefault

    @CurrentLanguage private var lang

    /// Quarters, thirds and the gap apply to the shortcuts as well as the Tile menu.
    private var tilesAnything: Bool { enabled || hotkeysEnabled }

    var body: some View {
        PaneScaffold(title: lang[.tiling]) {
            Section {
                Toggle(isOn: $enabled) {
                    Text(lang[.tilingEnabled])
                    Text(lang[.tilingEnabledHelp])
                }
                Toggle(isOn: $offersQuarters) {
                    Text(lang[.tilingQuarters])
                    Text(lang[.tilingQuartersHelp])
                }
                .disabled(!tilesAnything)
                Toggle(isOn: $offersThirds) {
                    Text(lang[.tilingThirds])
                    Text(lang[.tilingThirdsHelp])
                }
                .disabled(!tilesAnything)
                Picker(lang[.tilingGap], selection: $gap) {
                    Text(lang[.tilingGapNone]).tag(Tiling.gapNone)
                    Text(lang[.tilingGapSmall]).tag(Tiling.gapSmall)
                    Text(lang[.tilingGapLarge]).tag(Tiling.gapLarge)
                }
                .pickerStyle(.segmented)
                .disabled(!tilesAnything)
            } footer: {
                Text(lang[.tilingFootnote])
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            TileShortcutsSection()
        }
    }
}

#if DEBUG
#Preview {
    TilingPane()
        .frame(width: 475, height: 450)
}
#endif
