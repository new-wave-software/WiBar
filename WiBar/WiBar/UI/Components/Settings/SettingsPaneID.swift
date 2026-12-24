import SwiftUI

/// Sidebar destinations. Raw values are persisted via @AppStorage so the
/// window reopens on the last-viewed pane.
enum SettingsPaneID: String, CaseIterable {
    case general, bar, buttons, switcher, tiling, feedback

    static let storageKey = "settingsSelectedPane"

    /// The stored pane. Panes that were merged into another one resolve to
    /// where their settings live now; anything unknown opens General.
    static func stored(rawValue: String) -> SettingsPaneID {
        switch rawValue {
        case "startMenu": .buttons
        case "permissions": .general
        default: SettingsPaneID(rawValue: rawValue) ?? .general
        }
    }

    var systemImage: String {
        switch self {
        case .general: "gearshape"
        case .bar: "rectangle.bottomthird.inset.filled"
        case .buttons: "rectangle.grid.1x2"
        case .switcher: "rectangle.on.rectangle"
        case .tiling: "rectangle.split.2x1"
        case .feedback: "bubble.left.and.text.bubble.right"
        }
    }

    func label(_ lang: AppLanguage.Resolved) -> String {
        switch self {
        case .general: lang[.general]
        case .bar: lang[.bar]
        case .buttons: lang[.taskbarButtons]
        case .switcher: lang[.windowSwitcher]
        case .tiling: lang[.tiling]
        case .feedback: lang[.feedback]
        }
    }

    /// Names of the settings inside the pane, so sidebar search finds a pane
    /// by what it contains as well as by its own name.
    private var searchKeys: [L10n.Key] {
        switch self {
        case .general: [.launchAtLogin, .language, .permissions, .accessibility, .resetSettings,
                        .linkWebsite, .linkLatestVersion]
        case .bar: [.look, .appearance, .style, .styleLiquidGlass, .styleClassic, .barTint, .size,
                    .compactOnSecondary, .hideBar, .dockLayout, .dockAutoHide, .dockRevealDelay, .maximizedRespectBar]
        case .buttons: [.alwaysOrderByApp, .tabTitle, .longTitles, .showTooltips,
                        .minimizeEffect, .startMenu]
        case .switcher: [.switcherShortcut, .switcherScope]
        case .tiling: [.tilingEnabled, .tilingQuarters, .tilingThirds, .tilingGap, .tilingShortcuts]
        case .feedback: [.feedbackEmailUs, .feedbackSystemInfo]
        }
    }

    /// Whether the pane belongs in the sidebar for a search query. An empty
    /// query matches every pane.
    func matches(_ query: String, _ lang: AppLanguage.Resolved) -> Bool {
        let query = query.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return true }
        return ([label(lang)] + searchKeys.map { lang[$0] })
            .contains { $0.localizedCaseInsensitiveContains(query) }
    }
}

/// Sidebar sections: the bar itself, window management, then the app.
/// Display order only — `SettingsPaneID` raw values are what persist.
enum SettingsPaneGroup: CaseIterable {
    case taskbar, windows, app

    var panes: [SettingsPaneID] {
        switch self {
        case .taskbar: [.bar, .buttons]
        case .windows: [.switcher, .tiling]
        case .app: [.general, .feedback]
        }
    }

    func label(_ lang: AppLanguage.Resolved) -> String {
        switch self {
        case .taskbar: lang[.groupTaskbar]
        case .windows: lang[.groupWindows]
        case .app: lang[.groupApp]
        }
    }
}
