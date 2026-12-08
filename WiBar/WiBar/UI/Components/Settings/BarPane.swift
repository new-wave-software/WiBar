import SwiftUI

/// Bar settings: a live preview, then how the bar looks (theme, style, tint,
/// size) and where it sits (hiding, Dock layout, maximize guard).
struct BarPane: View {
    @AppStorage(AppearanceMode.storageKey) private var appearanceRaw = AppearanceMode.auto.rawValue
    @AppStorage(BarScale.storageKey) private var barScaleRaw = BarScale.default.rawValue
    @AppStorage(BarStyle.storageKey) private var barStyleRaw = BarStyle.default.rawValue
    @AppStorage(BarTint.storageKey) private var barTint = BarTint.default
    @AppStorage(BarScale.compactOnSecondaryStorageKey) private var compactOnSecondary = BarScale.compactOnSecondaryDefault
    @AppStorage(BarAutoHide.storageKey) private var autoHideRaw = BarAutoHide.off.rawValue
    @AppStorage(MaximizeGuard.disabledStorageKey) private var maximizeGuardDisabled = false
    @AppStorage(DockLayout.storageKey) private var dockLayoutRaw = DockLayout.default.rawValue

    /// Mirror the Dock's own preferences, which stay the source of truth.
    @State private var dockAutoHide = DockAutoHide.systemDefault
    @State private var dockRevealDelay = DockRevealDelay.systemDefault

    @CurrentLanguage private var lang

    private var style: BarStyle { BarStyle(rawValue: barStyleRaw) ?? .default }

    var body: some View {
        PaneScaffold(title: lang[.bar]) {
            BarPreview()
        } content: {
            Section(lang[.look]) {
                Picker(lang[.appearance], selection: $appearanceRaw) {
                    Text(lang[.appearanceAuto]).tag(AppearanceMode.auto.rawValue)
                    Text(lang[.appearanceLight]).tag(AppearanceMode.light.rawValue)
                    Text(lang[.appearanceDark]).tag(AppearanceMode.dark.rawValue)
                }
                Picker(lang[.style], selection: $barStyleRaw) {
                    Text(lang[.styleLiquidGlass]).tag(BarStyle.liquidGlass.rawValue)
                    Text(lang[.styleClassic]).tag(BarStyle.classic.rawValue)
                }
                .pickerStyle(.segmented)
                if style == .liquidGlass {
                    Slider(value: $barTint, in: BarTint.range) {
                        Text(lang[.barTint])
                    } minimumValueLabel: {
                        Text(lang[.tintClear])
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } maximumValueLabel: {
                        Text(lang[.tintSolid])
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Picker(lang[.size], selection: $barScaleRaw) {
                    Text(lang[.sizeNormal]).tag(BarScale.full.rawValue)
                    Text(lang[.sizeCompact]).tag(BarScale.compact.rawValue)
                    Text(lang[.sizeMatchDock]).tag(BarScale.dock.rawValue)
                }
                .pickerStyle(.segmented)
                Toggle(lang[.compactOnSecondary], isOn: $compactOnSecondary)
            }
            Section(lang[.behavior]) {
                Picker(lang[.hideBar], selection: $autoHideRaw) {
                    Text(lang[.hideOff]).tag(BarAutoHide.off.rawValue)
                    Text(lang[.hideSecondaryDisplays]).tag(BarAutoHide.secondaryDisplays.rawValue)
                    Text(lang[.hideAllDisplays]).tag(BarAutoHide.allDisplays.rawValue)
                }
                Picker(selection: $dockLayoutRaw) {
                    Text(lang[.dockCover]).tag(DockLayout.cover.rawValue)
                    Text(lang[.dockBehind]).tag(DockLayout.behind.rawValue)
                    Text(lang[.dockAbove]).tag(DockLayout.above.rawValue)
                    Text(lang[.dockAround]).tag(DockLayout.around.rawValue)
                } label: {
                    Text(lang[.dockLayout])
                    Text(lang[.dockLayoutHelp])
                }
                Toggle(isOn: Binding(
                    get: { dockAutoHide },
                    set: { hides in
                        DockPreferences.setAutoHide(hides)
                        dockAutoHide = DockPreferences.autoHide
                    })) {
                    Text(lang[.dockAutoHide])
                    Text(lang[.dockAutoHideHelp])
                }
                Picker(selection: Binding(
                    get: { dockRevealDelay },
                    set: { delay in
                        DockPreferences.setRevealDelay(delay)
                        dockRevealDelay = DockPreferences.revealDelay
                    })) {
                    Text(lang[.delaySystemDefault]).tag(DockRevealDelay.systemDefault)
                    Text(lang[.delayNone]).tag(DockRevealDelay.none)
                    Text(lang[.delayHalfSecond]).tag(DockRevealDelay.halfSecond)
                    Text(lang[.delayOneSecond]).tag(DockRevealDelay.oneSecond)
                    Text(lang[.delayTwoSeconds]).tag(DockRevealDelay.twoSeconds)
                    Text(lang[.delayThreeSeconds]).tag(DockRevealDelay.threeSeconds)
                } label: {
                    Text(lang[.dockRevealDelay])
                    Text(lang[.dockRevealDelayHelp])
                }
                .disabled(!dockAutoHide)
                // Stored inverted ("disabled") so unset defaults to on.
                Toggle(isOn: Binding(
                    get: { !maximizeGuardDisabled },
                    set: { maximizeGuardDisabled = !$0 })) {
                    Text(lang[.maximizedRespectBar])
                    Text(lang[.maximizedRespectBarHelp])
                }
            }
        }
        .onAppear {
            dockAutoHide = DockPreferences.autoHide
            dockRevealDelay = DockPreferences.revealDelay
        }
    }
}

#if DEBUG
#Preview {
    BarPane()
        .frame(width: 488, height: 520)
}
#endif
