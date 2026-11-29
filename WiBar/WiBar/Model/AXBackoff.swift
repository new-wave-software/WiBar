import Foundation

/// Per-process cooldown for Accessibility reads.
///
/// AX is synchronous IPC: a hung app answers nothing until the messaging
/// timeout expires, once per snapshot, forever. After a timed-out read its pid
/// is parked for `cooldown` seconds and skipped entirely, so one unresponsive
/// app costs one timeout every few seconds rather than one per refresh.
///
/// Pure and time-injected (`now` is a monotonic clock reading, e.g.
/// `ProcessInfo.processInfo.systemUptime`).
struct AXBackoff: Equatable {
    static let cooldown: TimeInterval = 5

    private var blockedUntil: [pid_t: TimeInterval] = [:]

    init() {}

    /// True when this pid may be queried now.
    func allows(pid: pid_t, at now: TimeInterval) -> Bool {
        guard let until = blockedUntil[pid] else { return true }
        return now >= until
    }

    /// Parks `pid` for `cooldown` seconds. Call on `.cannotComplete`, the AX
    /// error for an app that did not answer in time.
    mutating func noteTimeout(pid: pid_t, at now: TimeInterval) {
        blockedUntil[pid] = now + Self.cooldown
    }

    /// An app that answered is trusted again immediately.
    mutating func noteSuccess(pid: pid_t) {
        blockedUntil[pid] = nil
    }

    /// Drops entries for processes that are no longer running, so the table
    /// cannot grow without bound across a long uptime.
    mutating func prune(livePIDs: Set<pid_t>) {
        blockedUntil = blockedUntil.filter { livePIDs.contains($0.key) }
    }

    /// Pids currently parked — the snapshot must not claim these apps are
    /// windowless just because it skipped them.
    func blockedPIDs(at now: TimeInterval) -> Set<pid_t> {
        Set(blockedUntil.filter { now < $0.value }.keys)
    }
}
