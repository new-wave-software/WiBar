import AppKit
import SwiftUI

/// The start menu's last column: running apps the taskbar shows no windows
/// for, with a "Close all" button above the list.
struct StartMenuNoWindowAppsColumn: View {
    let apps: [WindowlessApp]
    let dismiss: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 4) {
                StartMenuSectionHeader(title: lang[.appsWithoutWindows])
                Spacer(minLength: 0)
                Button(lang[.closeAll], action: closeAll)
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .hoverHighlight(cornerRadius: 4)
                    .padding(.trailing, 8)
                    .padding(.top, 4)
                    .disabled(apps.isEmpty)
            }
            ForEach(apps, id: \.pid) { app in
                NoWindowAppRow(app: app, dismiss: dismiss)
            }
        }
    }

    /// Quits every listed app, re-checking each one first: the list came from
    /// the last snapshot, and an app that has opened a window since (or that
    /// stopped answering) must not be quit out from under the user.
    private func closeAll() {
        for app in apps where RunningApps.hasNoWindows(pid: app.pid) {
            NSRunningApplication(processIdentifier: app.pid)?.terminate()
        }
        dismiss()
    }
}

#if DEBUG
#Preview {
    StartMenuNoWindowAppsColumn(
        apps: [WindowlessApp(pid: ProcessInfo.processInfo.processIdentifier,
                             appName: "Preview Host"),
               WindowlessApp(pid: 1, appName: "Another App")],
        dismiss: {})
        .padding(12)
        .frame(width: 200)
}

#Preview("Empty") {
    StartMenuNoWindowAppsColumn(apps: [], dismiss: {})
        .padding(12)
        .frame(width: 200)
}
#endif
