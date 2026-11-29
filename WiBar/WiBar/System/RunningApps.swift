import AppKit

/// The system's running-app list, narrowed to what the start menu needs.
/// Lives in the system layer because `NSWorkspace` is impure; the filtering
/// that consumes it (`WindowlessApps.select`) stays pure and tested.
enum RunningApps {
    /// Every running app with a regular activation policy — the apps a user
    /// thinks of as "open", excluding agents and accessories.
    static func regular() -> [RunningAppEntry] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .map { RunningAppEntry(pid: $0.processIdentifier,
                                   appName: $0.localizedName ?? "App") }
    }

    /// Re-checks, right now, that a process really owns no windows. The start
    /// menu's "Close all" quits apps, and the list it acts on was derived from
    /// a snapshot that may be up to a refresh old — a window opened since then
    /// (or on another Space) must veto the quit. An unreadable AX tree, or an
    /// app parked as unresponsive, answers false: unknown is never treated as
    /// safe to close.
    @MainActor
    static func hasNoWindows(pid: pid_t) -> Bool {
        let cooldowns = AXCooldowns.shared
        guard cooldowns.allows(pid: pid) else { return false }
        let result = AXUIElement.application(pid: pid).windowElementsResult()
        cooldowns.note(result.error, pid: pid)
        return result.value?.isEmpty ?? false
    }
}
