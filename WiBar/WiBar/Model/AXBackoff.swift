import Foundation

/// Per-process cooldown for Accessibility reads.
///
/// AX is synchronous IPC: a hung app answers nothing until the messaging
/// timeout expires, once per snapshot, forever. After a timed-out read its pid
/// is parked and skipped entirely, so one unresponsive app costs a timeout
/// every few seconds rather than one per refresh.
///
/// Most timeouts are not hangs, though: an app answers nothing for the half
/// second one of its windows takes to animate into or out of the Dock. The
/// first timeout therefore parks only briefly, and the park grows towards
/// `longestCooldown` while the app keeps failing to answer. An animation the
/// taskbar started itself is announced up front (`notePause`), so nothing has
/// to time out to find out about it.
///
/// Pure and time-injected (`now` is a monotonic clock reading, e.g.
/// `ProcessInfo.processInfo.systemUptime`).
struct AXBackoff: Equatable {
    /// Park length after the first timeout, long enough to outlast a
    /// minimize or restore animation that was already under way.
    static let firstCooldown: TimeInterval = 0.5
    /// Park length for an app that keeps timing out.
    static let longestCooldown: TimeInterval = 5
    /// How long an app is left alone after being told to minimize or restore
    /// a window. The Dock's genie animation measures about 0.55 s.
    static let animationPause: TimeInterval = 0.65

    /// Park length after `timeouts` consecutive timeouts: doubles from
    /// `firstCooldown` up to `longestCooldown`.
    static func cooldown(afterTimeouts timeouts: Int) -> TimeInterval {
        let doublings = Double(max(timeouts, 1) - 1)
        return min(firstCooldown * pow(2, min(doublings, 16)), longestCooldown)
    }

    private struct Park: Equatable {
        var until: TimeInterval
        /// Timeouts since the app last answered; zero for a pause that no
        /// timeout has confirmed.
        var timeouts: Int
    }

    private var parks: [pid_t: Park] = [:]

    init() {}

    /// True when this pid may be queried now.
    func allows(pid: pid_t, at now: TimeInterval) -> Bool {
        guard let park = parks[pid] else { return true }
        return now >= park.until
    }

    /// Parks `pid`, for longer each time in a row. Call on `.cannotComplete`,
    /// the AX error for an app that did not answer in time. Further timeouts
    /// reported while the park lasts belong to the same stall and change
    /// nothing.
    mutating func noteTimeout(pid: pid_t, at now: TimeInterval) {
        let park = parks[pid]
        if let park, park.timeouts > 0, now < park.until { return }
        let timeouts = (park?.timeouts ?? 0) + 1
        let until = now + Self.cooldown(afterTimeouts: timeouts)
        parks[pid] = Park(until: max(until, park?.until ?? until), timeouts: timeouts)
    }

    /// Leaves `pid` alone for `duration`: it was just told to do something
    /// it cannot answer during. Not a timeout, so the next real one still
    /// parks only briefly.
    mutating func notePause(pid: pid_t, for duration: TimeInterval, at now: TimeInterval) {
        let park = parks[pid]
        parks[pid] = Park(until: max(now + duration, park?.until ?? 0), timeouts: park?.timeouts ?? 0)
    }

    /// Seconds left of a pause announced with `notePause`; nil when the pid
    /// is free, or parked because it actually timed out.
    func pauseRemaining(pid: pid_t, at now: TimeInterval) -> TimeInterval? {
        guard let park = parks[pid], park.timeouts == 0, now < park.until else { return nil }
        return park.until - now
    }

    /// An app that answered is trusted again immediately.
    mutating func noteSuccess(pid: pid_t) {
        parks[pid] = nil
    }

    /// Drops entries for processes that are no longer running, so the table
    /// cannot grow without bound across a long uptime.
    mutating func prune(livePIDs: Set<pid_t>) {
        parks = parks.filter { livePIDs.contains($0.key) }
    }

    /// Pids currently parked — the snapshot must not claim these apps are
    /// windowless just because it skipped them.
    func blockedPIDs(at now: TimeInterval) -> Set<pid_t> {
        Set(parks.filter { now < $0.value.until }.keys)
    }
}
