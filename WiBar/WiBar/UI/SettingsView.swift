import SwiftUI
import ApplicationServices
import Combine

/// The Settings window: the system's floating sidebar listing the panes,
/// beside the selected pane's controls.
struct SettingsView: View {
    @AppStorage(SettingsPaneID.storageKey) private var selectedRaw = SettingsPaneID.general.rawValue
    @State private var accessibilityGranted = AXIsProcessTrusted()

    // AX trust has no change notification; poll while the view is visible.
    private let statusTimer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var selected: SettingsPaneID { SettingsPaneID.stored(rawValue: selectedRaw) }

    var body: some View {
        // The system's split view draws the floating glass sidebar itself,
        // with the traffic lights inside it and corners that follow the
        // window's. The sidebar is always shown and has a fixed width.
        NavigationSplitView(columnVisibility: .constant(.all)) {
            SettingsSidebar(selected: selected,
                            accessibilityGranted: accessibilityGranted) { pane in
                selectedRaw = pane.rawValue
            }
            .frame(width: 204)
            .navigationSplitViewColumnWidth(204)
            .toolbar(removing: .sidebarToggle)
        } detail: {
            SettingsDetail(pane: selected, accessibilityGranted: accessibilityGranted)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .toolbar(removing: .title)
        }
        .frame(width: 700, height: 520)
        .onReceive(statusTimer) { _ in
            accessibilityGranted = AXIsProcessTrusted()
        }
    }
}

#if DEBUG
#Preview {
    SettingsView()
}
#endif
