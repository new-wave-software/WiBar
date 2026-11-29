import SwiftUI

/// Settings' right-hand side: the pane the sidebar selected. Only the
/// General pane needs live AX-trust state; the rest read their own stored
/// preferences.
struct SettingsDetail: View {
    let pane: SettingsPaneID
    let accessibilityGranted: Bool

    var body: some View {
        switch pane {
        case .general: GeneralPane(accessibilityGranted: accessibilityGranted)
        case .bar: BarPane()
        case .buttons: ButtonsPane()
        case .switcher: SwitcherPane()
        case .tiling: TilingPane()
        case .feedback: FeedbackPane()
        }
    }
}

#if DEBUG
#Preview("General") {
    SettingsDetail(pane: .general, accessibilityGranted: true)
        .frame(width: 475, height: 450)
}

#Preview("General, not granted") {
    SettingsDetail(pane: .general, accessibilityGranted: false)
        .frame(width: 475, height: 450)
}
#endif
