import Foundation

/// An app bundle shown as a row in the start menu's Pinned section.
struct StartMenuApp: Equatable, Sendable {
    var name: String
    var url: URL
}

/// Pure pin-list semantics for the start menu's Pinned section: toggling a
/// path pins it (appends) if absent, or unpins it (removes) if present.
enum PinnedApps {
    static func toggling(_ path: String, in paths: [String]) -> [String] {
        if paths.contains(path) {
            return paths.filter { $0 != path }
        }
        return paths + [path]
    }

    /// Pinned rows resolved from stored paths. A bundle missing on disk is
    /// skipped at render time but stays in the stored list, so a temporarily
    /// unmounted volume doesn't lose pins. `exists` and `displayName` are
    /// injected to keep this testable without touching the filesystem.
    static func resolve(paths: [String],
                        exists: (String) -> Bool,
                        displayName: (String) -> String) -> [StartMenuApp] {
        paths
            .filter(exists)
            .map { StartMenuApp(name: displayName($0),
                                url: URL(fileURLWithPath: $0)) }
    }

    /// `resolve` against the real filesystem — the app's call site. The
    /// injectable overload above is what the tests drive.
    static func resolveFromDisk(paths: [String]) -> [StartMenuApp] {
        resolve(paths: paths,
                exists: { FileManager.default.fileExists(atPath: $0) },
                displayName: { FileManager.default.displayName(atPath: $0) })
    }
}
