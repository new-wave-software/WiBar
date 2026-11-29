import AppKit

/// Static launch targets for the start menu's right column. Titles are L10n
/// keys resolved at render time so they follow the language setting.
enum StartMenuLinks {
    struct Item {
        let titleKey: L10n.Key
        let url: URL
        /// Named system image shown instead of the file's own icon.
        var iconName: NSImage.Name? = nil

        var icon: NSImage {
            iconName.flatMap(NSImage.init(named:))
                ?? NSWorkspace.shared.icon(forFile: url.path)
        }
    }

    /// Launched as applications (NSWorkspace.openApplication).
    static let systemApps: [Item] = [
        Item(titleKey: .activityMonitor,
             url: URL(fileURLWithPath:
                "/System/Applications/Utilities/Activity Monitor.app")),
        Item(titleKey: .missionControl,
             url: URL(fileURLWithPath: "/System/Applications/Mission Control.app")),
    ]

    /// Opened in Finder (NSWorkspace.open). "Recents" is Finder's canned
    /// search; opening it shows the Recents view. ~/.Trash is TCC-protected,
    /// so asking for its file icon yields a generic document; use the system
    /// trash image instead.
    static let finderPlaces: [Item] = {
        let home = FileManager.default.homeDirectoryForCurrentUser
        return [
            Item(titleKey: .downloads,
                 url: home.appendingPathComponent("Downloads", isDirectory: true)),
            Item(titleKey: .documents,
                 url: home.appendingPathComponent("Documents", isDirectory: true)),
            Item(titleKey: .applications,
                 url: URL(fileURLWithPath: "/Applications", isDirectory: true)),
            Item(titleKey: .home, url: home),
            Item(titleKey: .recents,
                 url: URL(fileURLWithPath:
                    "/System/Library/CoreServices/Finder.app/Contents/Resources/MyLibraries/myDocuments.cannedSearch")),
            Item(titleKey: .trash,
                 url: home.appendingPathComponent(".Trash", isDirectory: true),
                 iconName: NSImage.trashEmptyName),
        ]
    }()
}
