import Testing
import Foundation
@testable import WiBar

/// Per-pid cooldown that keeps one hung app from costing a messaging timeout
/// on every refresh.
struct AXBackoffTests {
    @Test func unknownPidIsAllowed() {
        #expect(AXBackoff().allows(pid: 100, at: 0))
    }

    @Test func firstTimeoutBlocksBriefly() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        #expect(!backoff.allows(pid: 100, at: 10))
        #expect(!backoff.allows(pid: 100, at: 10 + AXBackoff.firstCooldown - 0.1))
        #expect(backoff.allows(pid: 100, at: 10 + AXBackoff.firstCooldown))
    }

    @Test func cooldownDoublesUpToTheLongest() {
        #expect(AXBackoff.cooldown(afterTimeouts: 1) == AXBackoff.firstCooldown)
        #expect(AXBackoff.cooldown(afterTimeouts: 2) == AXBackoff.firstCooldown * 2)
        #expect(AXBackoff.cooldown(afterTimeouts: 3) == AXBackoff.firstCooldown * 4)
        #expect(AXBackoff.cooldown(afterTimeouts: 50) == AXBackoff.longestCooldown)
    }

    @Test func timeoutsInARowBlockForLonger() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        let retry = 10 + AXBackoff.firstCooldown
        backoff.noteTimeout(pid: 100, at: retry)
        #expect(!backoff.allows(pid: 100, at: retry + AXBackoff.firstCooldown))
        #expect(backoff.allows(pid: 100, at: retry + AXBackoff.cooldown(afterTimeouts: 2)))
    }

    @Test func timeoutsDuringOneParkCountOnce() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.noteTimeout(pid: 100, at: 10.1)
        backoff.noteTimeout(pid: 100, at: 10.2)
        #expect(backoff.allows(pid: 100, at: 10 + AXBackoff.firstCooldown))
    }

    @Test func anAnswerResetsTheEscalation() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.noteTimeout(pid: 100, at: 11)
        backoff.noteSuccess(pid: 100)
        backoff.noteTimeout(pid: 100, at: 20)
        #expect(backoff.allows(pid: 100, at: 20 + AXBackoff.firstCooldown))
    }

    @Test func pauseBlocksWithoutCountingAsATimeout() {
        var backoff = AXBackoff()
        backoff.notePause(pid: 100, for: 0.6, at: 10)
        #expect(!backoff.allows(pid: 100, at: 10.5))
        #expect(backoff.allows(pid: 100, at: 10.6))
        // The first real timeout afterwards still parks only briefly.
        backoff.noteTimeout(pid: 100, at: 11)
        #expect(backoff.allows(pid: 100, at: 11 + AXBackoff.firstCooldown))
    }

    @Test func pauseRemainingCountsDownAndIgnoresTimeoutParks() throws {
        var backoff = AXBackoff()
        #expect(backoff.pauseRemaining(pid: 100, at: 10) == nil)
        backoff.notePause(pid: 100, for: 0.6, at: 10)
        let remaining = try #require(backoff.pauseRemaining(pid: 100, at: 10.2))
        #expect(abs(remaining - 0.4) < 0.0001)
        #expect(backoff.pauseRemaining(pid: 100, at: 10.6) == nil)
        backoff.noteTimeout(pid: 200, at: 10)
        #expect(backoff.pauseRemaining(pid: 200, at: 10.1) == nil)
    }

    @Test func timeoutDuringAPauseNeverShortensIt() {
        var backoff = AXBackoff()
        backoff.notePause(pid: 100, for: 2, at: 10)
        backoff.noteTimeout(pid: 100, at: 10.1)
        #expect(!backoff.allows(pid: 100, at: 11.9))
        #expect(backoff.allows(pid: 100, at: 12))
        #expect(backoff.pauseRemaining(pid: 100, at: 11) == nil)
    }

    @Test func pauseNeverShortensAPark() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.notePause(pid: 100, for: 0.1, at: 10)
        #expect(!backoff.allows(pid: 100, at: 10.2))
        #expect(backoff.allows(pid: 100, at: 10 + AXBackoff.firstCooldown))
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
        #expect(backoff.blockedPIDs(at: 10.1) == [100])
        #expect(backoff.blockedPIDs(at: 10 + AXBackoff.firstCooldown).isEmpty)
    }

    @Test func pruneDropsDeadProcesses() {
        var backoff = AXBackoff()
        backoff.noteTimeout(pid: 100, at: 10)
        backoff.noteTimeout(pid: 200, at: 10)
        backoff.prune(livePIDs: [200])
        #expect(backoff.allows(pid: 100, at: 10.1))
        #expect(!backoff.allows(pid: 200, at: 10.1))
    }
}
