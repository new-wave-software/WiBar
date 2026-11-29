import Testing
import Foundation
@testable import WiBar

/// Per-pid cooldown that keeps one hung app from costing a messaging timeout
/// on every refresh.
struct AXBackoffTests {
    @Test func unknownPidIsAllowed() {
        #expect(AXBackoff().allows(pid: 100, at: 0))
    }

    @Test func timeoutBlocksForTheCooldown() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        #expect(!backoff.allows(pid: 100, at: 10))
        #expect(!backoff.allows(pid: 100, at: 10 + AXBackoff.cooldown - 0.1))
        #expect(backoff.allows(pid: 100, at: 10 + AXBackoff.cooldown))
    }

    @Test func otherPidsAreUnaffected() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        #expect(backoff.allows(pid: 200, at: 10))
    }

    @Test func successClearsTheCooldownImmediately() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.noteSuccess(pid: 100)
        #expect(backoff.allows(pid: 100, at: 10))
    }

    @Test func blockedPidsListsOnlyLiveCooldowns() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        #expect(backoff.blockedPIDs(at: 11) == [100])
        #expect(backoff.blockedPIDs(at: 10 + AXBackoff.cooldown).isEmpty)
    }

    @Test func pruneDropsDeadProcesses() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.noteTimeout(pid: 200, at: 10)
        backoff.prune(livePIDs: [200])
        #expect(backoff.allows(pid: 100, at: 11))
        #expect(!backoff.allows(pid: 200, at: 11))
    }
}
