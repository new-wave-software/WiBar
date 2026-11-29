import SwiftUI

private let pinnedAppPathsKey = "pinnedAppPaths"

/// Windows 10-style start menu content, three columns on the same material
/// as the bar: apps ("Pinned", "WiBar actions") on the left, places
/// ("System", "Finder") in the middle, running apps on the right.
struct StartMenuView: View {
    var tracker: WindowTracker
    let style: BarStyle
    /// The space the display leaves for the menu: its width caps the columns,
    /// its height caps the panel and turns the content into a scroll view.
    let maxSize: CGSize
    var dismiss: () -> Void
    var onSizeChange: (CGSize) -> Void

    /// Bundle paths of pinned apps, in pin order. Read once per menu open
    /// (the panel recreates this view each time it opens).
    @State private var pinnedPaths: [String] =
        UserDefaults.standard.stringArray(forKey: pinnedAppPathsKey) ?? []

    @Environment(\.openSettings) private var openSettings

    private var width: CGFloat { StartMenuLayout.width(available: maxSize.width) }
    private var columns: StartMenuLayout.Columns { StartMenuLayout.columns(forWidth: width) }

    var body: some View {
        // The columns are as long as the user's app list; on a short display
        // the menu scrolls rather than growing off the top of the screen.
        ScrollView(.vertical) {
            menuContent
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(width: width)
        .frame(maxHeight: maxSize.height > 0 ? maxSize.height : nil)
        .barSurface(style: style,
                    cornerRadius: style == .liquidGlass ? 16 : 10,
                    topRoundedOnly: true)
    }

    private var menuContent: some View {
        HStack(alignment: .top, spacing: 8) {
            StartMenuAppsColumn(
                pinnedApps: PinnedApps.resolveFromDisk(paths: pinnedPaths),
                sortByApp: {
                    tracker.sortByApp()
                    dismiss()
                },
                unpin: togglePin,
                dismiss: dismiss,
                openSettings: {
                    SettingsOpener.open(with: openSettings)
                    dismiss()
                },
                sendFeedback: {
                    SettingsOpener.open(with: openSettings, pane: .feedback)
                    dismiss()
                })
                .frame(width: columns.apps, alignment: .leading)
            Divider()
            StartMenuPlacesColumn(dismiss: dismiss)
                .frame(width: columns.places, alignment: .leading)
            Divider()
            StartMenuOpenAppsColumn(apps: OpenApps.select(from: tracker.windows),
                                    pinnedPaths: pinnedPaths,
                                    dismiss: dismiss,
                                    togglePin: togglePin)
                .frame(maxWidth: .infinity, alignment: .leading)
            Divider()
            StartMenuNoWindowAppsColumn(
                apps: WindowlessApps.select(running: RunningApps.regular(),
                                            windows: tracker.windows,
                                            windowless: tracker.windowlessPIDs),
                dismiss: dismiss)
                .frame(width: columns.noWindows, alignment: .leading)
        }
        .padding(10)
        .frame(width: width, alignment: .leading)
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { newSize in
            // Report what the panel should be, not what the content wants: the
            // height is capped by the display and the rest scrolls.
            onSizeChange(CGSize(
                width: width,
                height: maxSize.height > 0 ? min(newSize.height, maxSize.height)
                                           : newSize.height))
        }
    }

    private func togglePin(_ path: String) {
        pinnedPaths = PinnedApps.toggling(path, in: pinnedPaths)
        UserDefaults.standard.set(pinnedPaths, forKey: pinnedAppPathsKey)
    }
}

#if DEBUG
#Preview("Liquid Glass") {
    StartMenuView(tracker: PreviewData.tracker(), style: .liquidGlass,
                  maxSize: CGSize(width: 1400, height: 900),
                  dismiss: {}, onSizeChange: { _ in })
        .padding(20)
        .background { PreviewWallpaper() }
}

#Preview("Classic") {
    StartMenuView(tracker: PreviewData.tracker(), style: .classic,
                  maxSize: CGSize(width: 700, height: 420),
                  dismiss: {}, onSizeChange: { _ in })
        .padding(20)
}
#endif
