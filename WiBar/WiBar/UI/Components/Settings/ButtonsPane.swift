import SwiftUI

/// Everything on the bar: the window buttons (grouping, titles, tooltips,
/// the minimize effect a click plays) and the Start button.
struct ButtonsPane: View {
    @AppStorage(TitleStyle.storageKey) private var titleStyleRaw = TitleStyle.titleOnly.rawValue
    @AppStorage(TitleTruncation.storageKey) private var titleTruncationRaw = TitleTruncation.default.rawValue
    @AppStorage(WindowGrouping.alwaysByAppStorageKey) private var alwaysOrderByApp = WindowGrouping.alwaysByAppDefault
    @AppStorage(BarTooltips.storageKey) private var showTooltips = BarTooltips.defaultValue

    /// Mirrors the Dock's own preference, which stays the source of truth.
    @State private var minimizeEffect = MinimizeEffect.systemDefault

    @CurrentLanguage private var lang

    var body: some View {
        PaneScaffold(title: lang[.taskbarButtons]) {
            Section {
                Toggle(lang[.alwaysOrderByApp], isOn: $alwaysOrderByApp)
                Picker(lang[.tabTitle], selection: $titleStyleRaw) {
                    Text(lang[.titleTitleOnly]).tag(TitleStyle.titleOnly.rawValue)
                    Text(lang[.titleRaw]).tag(TitleStyle.rawTitle.rawValue)
                    Text(lang[.titleAppAndTitle]).tag(TitleStyle.appAndTitle.rawValue)
                    Text(lang[.titleAppOnly]).tag(TitleStyle.appOnly.rawValue)
                }
                Picker(lang[.longTitles], selection: $titleTruncationRaw) {
                    Text(lang[.trimMiddle]).tag(TitleTruncation.middle.rawValue)
                    Text(lang[.trimEnd]).tag(TitleTruncation.end.rawValue)
                }
                Toggle(lang[.showTooltips], isOn: $showTooltips)
                Picker(selection: Binding(
                    get: { minimizeEffect },
                    set: { effect in
                        DockPreferences.setMinimizeEffect(effect)
                        minimizeEffect = DockPreferences.minimizeEffect
                    })) {
                    Text(lang[.effectGenie]).tag(MinimizeEffect.genie)
                    Text(lang[.effectScale]).tag(MinimizeEffect.scale)
                    Text(lang[.effectSuck]).tag(MinimizeEffect.suck)
                } label: {
                    Text(lang[.minimizeEffect])
                    Text(lang[.minimizeEffectHelp])
                }
            }
            StartButtonSection()
        }
        .onAppear { minimizeEffect = DockPreferences.minimizeEffect }
    }
}

#if DEBUG
#Preview {
    ButtonsPane()
        .frame(width: 488, height: 520)
}
#endif
