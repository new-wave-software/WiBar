import SwiftUI

/// "Pinned" header plus one row per pinned app, each with an unpin context
/// menu. Renders nothing (including the trailing divider) when no pins exist.
struct StartMenuPinnedSection: View {
    let apps: [StartMenuApp]
    let dismiss: () -> Void
    let unpin: (String) -> Void

    @CurrentLanguage private var lang

    var body: some View {
        if !apps.isEmpty {
            StartMenuSectionHeader(title: lang[.pinned])
            ForEach(apps, id: \.url) { app in
                StartMenuAppRow(app: app, dismiss: dismiss)
                    .contextMenu {
                        Button(lang[.unpinFromStart]) { unpin(app.url.path) }
                    }
            }
            StartMenuSectionDivider()
        }
    }
}

#if DEBUG
#Preview("Two pins") {
    VStack(alignment: .leading, spacing: 2) {
        StartMenuPinnedSection(
            apps: [
                StartMenuApp(name: "Finder",
                             url: URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")),
                StartMenuApp(name: "Activity Monitor",
                             url: URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")),
            ],
            dismiss: {}, unpin: { _ in })
    }
    .padding(12)
    .frame(width: 264)
}

#Preview("Empty (renders nothing)") {
    VStack(alignment: .leading, spacing: 2) {
        StartMenuPinnedSection(apps: [], dismiss: {}, unpin: { _ in })
        Text("Next section starts here")
            .padding(.horizontal, 8)
    }
    .padding(12)
    .frame(width: 264)
}
#endif
