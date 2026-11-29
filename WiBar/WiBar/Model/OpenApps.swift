import Foundation

/// One running app owning at least one tracked window, for the start menu's
/// "Open apps" column.
struct OpenApp: Equatable, Sendable {
    var pid: pid_t
    var appName: String
    var windowCount: Int
}

/// Pure derivation of the start menu's "Open apps" list from tracked windows.
enum OpenApps {
    /// One entry per pid, sorted by app name (case-insensitive), then pid.
    static func select(from windows: [TrackedWindow]) -> [OpenApp] {
        var byPid: [pid_t: OpenApp] = [:]
        for window in windows {
            byPid[window.pid, default: OpenApp(pid: window.pid,
                                               appName: window.appName,
                                               windowCount: 0)].windowCount += 1
        }
        return byPid.values.sorted { a, b in
            let (na, nb) = (a.appName.lowercased(), b.appName.lowercased())
            if na != nb { return na < nb }
            return a.pid < b.pid
        }
    }
}
