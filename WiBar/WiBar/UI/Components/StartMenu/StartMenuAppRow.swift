import AppKit
import SwiftUI

/// MenuRow for an app bundle on disk: shows its Finder icon and launches it
/// on click, then dismisses the menu.
struct StartMenuAppRow: View {
    let app: StartMenuApp
    let dismiss: () -> Void

    var body: some View {
        MenuRow(title: app.name, action: {
            NSWorkspace.shared.openApplication(
                at: app.url, configuration: NSWorkspace.OpenConfiguration())
            dismiss()
        }) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: app.url.path))
                .resizable()
        }
    }
}

#if DEBUG
#Preview {
    StartMenuAppRow(
        app: StartMenuApp(name: "Finder",
                          url: URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")),
        dismiss: {})
        .padding(12)
        .frame(width: 240)
}
#endif
