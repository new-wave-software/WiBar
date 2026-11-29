import Foundation

/// A running regular app as seen by the system layer, before filtering.
struct RunningAppEntry: Equatable, Sendable {
    var pid: pid_t
    var appName: String
}

/// A running app the taskbar shows no windows for, for the start menu's
/// "Apps without windows" column.
struct WindowlessApp: Equatable, Sendable {
    var pid: pid_t
    var appName: String
}

/// Pure derivation of the start menu's "Apps without windows" list.
///
/// "No tracked window" is NOT the same as "no window": the bar deliberately
/// omits non-minimized windows on other Spaces (the CG list is on-screen only,
/// and the AX pass keeps only minimized/hidden-app windows). The list feeds a
/// "Close all" button, so an app only qualifies when the system layer has
/// *positively confirmed* it owns no windows at all — `windowless`. An app
/// whose AX tree could not be read is absent from that set and therefore kept
/// out of the list.
enum WindowlessApps {
    /// One entry per confirmed-windowless running app, sorted by app name
    /// (case-insensitive), then pid. Duplicate pids collapse to the first.
    static func select(running: [RunningAppEntry],
                       windows: [TrackedWindow],
                       windowless: Set<pid_t>) -> [WindowlessApp] {
        let busy = Set(windows.map(\.pid))
        var seen: Set<pid_t> = []
        return running
            .filter {
                windowless.contains($0.pid) && !busy.contains($0.pid)
                    && seen.insert($0.pid).inserted
            }
            .map { WindowlessApp(pid: $0.pid, appName: $0.appName) }
            .sorted { a, b in
                let (na, nb) = (a.appName.lowercased(), b.appName.lowercased())
                if na != nb { return na < nb }
                return a.pid < b.pid
            }
    }
}
