import AppKit
import SwiftUI

/// "WiBar actions" section: order windows by app, hide WiBar, toggle bar
/// size, open Settings, send feedback, quit.
struct StartMenuActionsSection: View {
    let sortByApp: () -> Void
    let hideWiBar: () -> Void
    let toggleBarSize: () -> Void
    let openSettings: () -> Void
    let sendFeedback: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        StartMenuSectionHeader(title: lang[.wibarActions])
        MenuRow(title: lang[.orderWindowsByApp], action: sortByApp) {
            Image(systemName: "square.grid.3x1.below.line.grid.1x2")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.orderByApp)
        MenuRow(title: lang[.hideWiBar], action: hideWiBar) {
            Image(systemName: "eye.slash")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.hideWiBar)
        MenuRow(title: lang[.toggleBarSize], action: toggleBarSize) {
            Image(systemName: "rectangle.compress.vertical")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.toggleBarSize)
        MenuRow(title: lang[.settings], action: openSettings) {
            Image(systemName: "gearshape")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.settings)
        MenuRow(title: lang[.feedback], action: sendFeedback) {
            Image(systemName: "bubble.left.and.text.bubble.right")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.feedback)
        MenuRow(title: lang[.quitWiBar], action: {
            NSApp.terminate(nil)
        }) {
            Image(systemName: "power")
        }
        .accessibilityIdentifier(AccessibilityID.StartMenu.quit)
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 2) {
        StartMenuActionsSection(sortByApp: {}, hideWiBar: {}, toggleBarSize: {},
                                openSettings: {}, sendFeedback: {})
    }
    .padding(12)
    .frame(width: 264)
}
#endif
