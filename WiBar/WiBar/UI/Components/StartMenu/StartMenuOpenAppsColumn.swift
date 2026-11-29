import SwiftUI

/// The start menu's rightmost column: one OpenAppRow per running app with
/// windows on the taskbar.
struct StartMenuOpenAppsColumn: View {
    let apps: [OpenApp]
    /// Bundle paths pinned to Start right now, forwarded to each row.
    let pinnedPaths: [String]
    let dismiss: () -> Void
    let togglePin: (String) -> Void

    @CurrentLanguage private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            StartMenuSectionHeader(title: lang[.openApps])
            ForEach(apps, id: \.pid) { app in
                OpenAppRow(app: app, pinnedPaths: pinnedPaths,
                           dismiss: dismiss, togglePin: togglePin)
            }
        }
    }
}

#if DEBUG
#Preview {
    StartMenuOpenAppsColumn(
        apps: [OpenApp(pid: ProcessInfo.processInfo.processIdentifier,
                       appName: "Preview Host", windowCount: 2)],
        pinnedPaths: [], dismiss: {}, togglePin: { _ in })
        .padding(12)
        .frame(width: 240)
}

#Preview("Empty") {
    StartMenuOpenAppsColumn(apps: [], pinnedPaths: [], dismiss: {},
                            togglePin: { _ in })
        .padding(12)
        .frame(width: 240)
}
#endif
