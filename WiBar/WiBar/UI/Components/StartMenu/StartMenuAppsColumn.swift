import SwiftUI

/// The start menu's left column: the user's pinned apps above the fixed
/// "WiBar actions" list. Every action is supplied by the caller so this
/// column owns no storage of its own.
struct StartMenuAppsColumn: View {
    let pinnedApps: [StartMenuApp]
    let sortByApp: () -> Void
    let unpin: (String) -> Void
    let dismiss: () -> Void
    let openSettings: () -> Void
    let sendFeedback: () -> Void

    /// Toggles that only touch stored preferences; the column runs them
    /// itself and then dismisses, so the menu closes on every action.
    private let actions = StartMenuActions()

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            StartMenuPinnedSection(apps: pinnedApps, dismiss: dismiss, unpin: unpin)
            StartMenuActionsSection(
                sortByApp: sortByApp,
                hideWiBar: {
                    actions.toggleAutoHide()
                    dismiss()
                },
                toggleBarSize: {
                    actions.toggleBarSize()
                    dismiss()
                },
                openSettings: openSettings,
                sendFeedback: sendFeedback)
        }
    }
}

#if DEBUG
#Preview("With pins") {
    StartMenuAppsColumn(
        pinnedApps: [
            StartMenuApp(name: "Finder",
                         url: URL(fileURLWithPath: "/System/Library/CoreServices/Finder.app")),
            StartMenuApp(name: "Activity Monitor",
                         url: URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app")),
        ],
        sortByApp: {}, unpin: { _ in }, dismiss: {},
        openSettings: {}, sendFeedback: {})
        .padding(12)
        .frame(width: 264)
}

#Preview("No pins") {
    StartMenuAppsColumn(pinnedApps: [], sortByApp: {}, unpin: { _ in },
                        dismiss: {}, openSettings: {}, sendFeedback: {})
        .padding(12)
        .frame(width: 264)
}
#endif
