import AppKit
import SwiftUI

/// Row for one running app with no windows on the taskbar: click activates
/// the app, the trailing button quits it. Same metrics/hover as OpenAppRow.
struct NoWindowAppRow: View {
    let app: WindowlessApp
    let dismiss: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        HStack(spacing: 8) {
            Button(action: activate) {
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
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button(action: quit) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .frame(width: 16, height: 16)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help(L10n.quitApp(app.appName, lang))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .hoverHighlight()
    }

    private func activate() {
        if let running = NSRunningApplication(processIdentifier: app.pid) {
            running.unhide()
            running.activate()
        }
        dismiss()
    }

    private func quit() {
        NSRunningApplication(processIdentifier: app.pid)?.terminate()
    }
}

#if DEBUG
#Preview {
    NoWindowAppRow(app: WindowlessApp(pid: ProcessInfo.processInfo.processIdentifier,
                                      appName: "Preview Host"),
                   dismiss: {})
        .padding(12)
        .frame(width: 200)
}
#endif
