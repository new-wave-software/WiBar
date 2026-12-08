import ApplicationServices
import Foundation

/// The process-wide `AXBackoff` table. Every AX call site — the refresh loop,
/// click actions, the pin opener, the start menu — asks it before messaging an
/// app and reports what came back, so a hang discovered by a click is skipped
/// by the next refresh and vice versa.
///
/// Only the clock is impure; it is injected so the mapping can be unit-tested.
@MainActor
final class AXCooldowns {
    static let shared = AXCooldowns()

    private var backoff = AXBackoff()
    private let clock: () -> TimeInterval

    init(clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.clock = clock
    }

    /// True when `pid` may be messaged now.
    func allows(pid: pid_t) -> Bool {
        backoff.allows(pid: pid, at: clock())
    }

    /// Records the outcome of one AX request to `pid`. A timeout
    /// (`.cannotComplete`) parks the app, briefly at first and for longer
    /// while it keeps timing out; any answer — success or an ordinary
    /// error such as a missing attribute — proves it responsive again. Returns
    /// whether the request timed out, so callers can stop sending follow-ups
    /// that would each cost another full messaging timeout.
    @discardableResult
    func note(_ error: AXError, pid: pid_t) -> Bool {
        switch error {
        case .success:
            backoff.noteSuccess(pid: pid)
            return false
        case .cannotComplete:
            backoff.noteTimeout(pid: pid, at: clock())
            return true
        default:
            return false
        }
    }

    /// `pid` was just told to minimize or restore a window and answers
    /// nothing until the animation ends: skip it meanwhile instead of
    /// finding out through a timeout.
    func noteAnimating(pid: pid_t) {
        backoff.notePause(pid: pid, for: AXBackoff.animationPause, at: clock())
    }

    /// Seconds until an app announced with `noteAnimating` can answer again;
    /// nil when it is not in such a pause.
    func animationRemaining(pid: pid_t) -> TimeInterval? {
        backoff.pauseRemaining(pid: pid, at: clock())
    }

    /// Forgets processes that are no longer running.
    func prune(livePIDs: Set<pid_t>) {
        backoff.prune(livePIDs: livePIDs)
    }
}
