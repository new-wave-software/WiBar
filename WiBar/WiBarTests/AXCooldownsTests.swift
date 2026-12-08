import Testing
import ApplicationServices
@testable import WiBar

/// Maps AX request outcomes onto the pure `AXBackoff` table with an injected
/// clock: only a timeout parks an app, any answer frees it.
@MainActor
struct AXCooldownsTests {
    @Test func timeoutParksThePid() {
        var now: TimeInterval = 10
        let cooldowns = AXCooldowns(clock: { now })
        #expect(cooldowns.note(.cannotComplete, pid: 100))
        #expect(!cooldowns.allows(pid: 100))
        #expect(cooldowns.allows(pid: 200))
        now += AXBackoff.firstCooldown
        #expect(cooldowns.allows(pid: 100))
    }

    @Test func answerFreesTheParkedPid() {
        let cooldowns = AXCooldowns(clock: { 10 })
        cooldowns.note(.cannotComplete, pid: 100)
        #expect(!cooldowns.note(.success, pid: 100))
        #expect(cooldowns.allows(pid: 100))
    }

    @Test func ordinaryErrorsChangeNothing() {
        let cooldowns = AXCooldowns(clock: { 10 })
        cooldowns.note(.cannotComplete, pid: 100)
        #expect(!cooldowns.note(.attributeUnsupported, pid: 100))
        #expect(!cooldowns.allows(pid: 100))
        #expect(!cooldowns.note(.apiDisabled, pid: 200))
        #expect(cooldowns.allows(pid: 200))
    }

    @Test func animatingAppIsSkippedForThePause() throws {
        var now: TimeInterval = 10
        let cooldowns = AXCooldowns(clock: { now })
        #expect(cooldowns.animationRemaining(pid: 100) == nil)
        cooldowns.noteAnimating(pid: 100)
        #expect(!cooldowns.allows(pid: 100))
        let remaining = try #require(cooldowns.animationRemaining(pid: 100))
        #expect(abs(remaining - AXBackoff.animationPause) < 0.0001)
        now += AXBackoff.animationPause
        #expect(cooldowns.allows(pid: 100))
        #expect(cooldowns.animationRemaining(pid: 100) == nil)
    }

    @Test func pruneDropsDeadProcesses() {
        let cooldowns = AXCooldowns(clock: { 10 })
        cooldowns.note(.cannotComplete, pid: 100)
        cooldowns.prune(livePIDs: [])
        #expect(cooldowns.allows(pid: 100))
    }
}
