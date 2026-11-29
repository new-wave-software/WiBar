import AppKit
import SwiftUI

/// Row for one running app: click opens a menu
/// ("Show all windows" / "Close app" / pin-to-Start). Same metrics/hover as
/// MenuRow.
struct OpenAppRow: View {
    let app: OpenApp
    /// Bundle paths pinned to Start right now, used to pick pin vs unpin.
    let pinnedPaths: [String]
    let dismiss: () -> Void
    /// Pins the app's bundle path if absent, unpins it if present.
    let togglePin: (String) -> Void

    @CurrentLanguage private var lang

    /// nil for a running process without a bundle (it cannot be pinned).
    private var bundlePath: String? {
        NSRunningApplication(processIdentifier: app.pid)?.bundleURL?.path
    }

    var body: some View {
        Menu {
            Button(lang[.showAllWindows]) {
                if let running = NSRunningApplication(processIdentifier: app.pid) {
                    running.unhide()
                    running.activate()
                }
                dismiss()
            }
            Button(lang[.closeApp]) {
                NSRunningApplication(processIdentifier: app.pid)?.terminate()
                dismiss()
            }
            if let bundlePath {
                Divider()
                Button(pinnedPaths.contains(bundlePath) ? lang[.unpinFromStart]
                                                        : lang[.pinToStart]) {
                    togglePin(bundlePath)
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(nsImage: NSRunningApplication(processIdentifier: app.pid)?.icon
                    ?? NSImage(named: NSImage.applicationIconName) ?? NSImage())
                    .resizable()
                    .frame(width: 20, height: 20)
                Text(app.appName)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .hoverHighlight()
    }
}

#if DEBUG
#Preview {
    OpenAppRow(app: OpenApp(pid: ProcessInfo.processInfo.processIdentifier,
                            appName: "Preview Host", windowCount: 2),
               pinnedPaths: [], dismiss: {}, togglePin: { _ in })
        .padding(12)
        .frame(width: 240)
}
#endif
