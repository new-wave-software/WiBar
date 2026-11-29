import Testing
import Foundation
import CoreGraphics
@testable import WiBar

/// Guard-specific fixtures: screen A with a 25 pt menu bar
/// (visibleFrame 0..775), bar top at y = 40.
enum GuardFix {
    static let visibleA = CGRect(x: 0, y: 0, width: 1000, height: 775)
    static let screenA = ScreenInfo(id: 1, frame: Fix.screenA.frame, visibleFrame: visibleA)
    static let screens = [screenA, Fix.screenB]
    static let barTops: [UInt32: CGFloat] = [1: 40]

    static func window(_ id: UInt32, frame: CGRect, screenID: UInt32 = 1,
                       minimized: Bool = false) -> TrackedWindow {
        TrackedWindow(id: id, pid: 100, bundleID: "com.example.alpha", appName: "Alpha",
                      title: "W", frame: frame, screenID: screenID,
                      isMinimized: minimized, isFocused: false)
    }
}

struct MaximizeGuardCorrectionTests {
    @Test func maximizedWindowIsRaisedToBarTop() {
        let w = GuardFix.window(1, frame: GuardFix.visibleA)
        let result = MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                               barTops: GuardFix.barTops)
        #expect(result == [MaximizeGuard.Correction(
            window: w, frame: CGRect(x: 0, y: 40, width: 1000, height: 735))])
    }

    @Test func nearMaximizedWithinToleranceIsCorrected() {
        // Every edge 4 pt inside the visible frame — still "maximized".
        let f = GuardFix.visibleA.insetBy(dx: 4, dy: 4)
        let w = GuardFix.window(1, frame: f)
        let result = MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                               barTops: GuardFix.barTops)
        #expect(result.count == 1)
        #expect(result.first?.frame == CGRect(x: 4, y: 40, width: 992, height: f.maxY - 40))
    }

    @Test func ordinaryWindowOverlappingBarIsUntouched() {
        let w = GuardFix.window(1, frame: CGRect(x: 100, y: 0, width: 600, height: 500))
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops).isEmpty)
    }

    @Test func windowTenPointsOffIsNotMaximized() {
        let w = GuardFix.window(1, frame: GuardFix.visibleA.insetBy(dx: 10, dy: 0))
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops).isEmpty)
    }

    @Test func minimizedWindowIsUntouched() {
        let w = GuardFix.window(1, frame: GuardFix.visibleA, minimized: true)
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops).isEmpty)
    }

    @Test func screenWithoutVisibleBarIsSkipped() {
        // Screen B (auto-hiding bar) has no barTops entry.
        let w = GuardFix.window(1, frame: Fix.screenB.frame, screenID: 2)
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops).isEmpty)
    }

    @Test func windowAlreadyAboveBarTopIsUntouched() {
        // Dock taller than the bar: visibleFrame bottom sits above barTop.
        let vf = CGRect(x: 0, y: 60, width: 1000, height: 715)
        let screen = ScreenInfo(id: 1, frame: Fix.screenA.frame, visibleFrame: vf)
        let w = GuardFix.window(1, frame: vf)
        #expect(MaximizeGuard.corrections(windows: [w], screens: [screen],
                                          barTops: [1: 40]).isEmpty)
    }

    @Test func correctedFrameYieldsNoFurtherCorrection() {
        let w = GuardFix.window(1, frame: GuardFix.visibleA)
        let corrected = MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                                  barTops: GuardFix.barTops)[0].frame
        let after = GuardFix.window(1, frame: corrected)
        #expect(MaximizeGuard.corrections(windows: [after], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops).isEmpty)
    }

    @Test func tallerBarReCorrectsAnAlreadyCorrectedWindow() {
        // Corrected for a 40 pt bar, the window no longer touches visibleFrame's
        // bottom edge — only the applied-frame memory keeps it eligible.
        let corrected = CGRect(x: 0, y: 40, width: 1000, height: 735)
        let w = GuardFix.window(1, frame: corrected)
        let result = MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                               barTops: [1: 56], applied: [1: corrected])
        #expect(result.map(\.frame) == [CGRect(x: 0, y: 56, width: 1000, height: 719)])
    }

    @Test func shorterBarGivesTheSpaceBack() {
        let corrected = CGRect(x: 0, y: 40, width: 1000, height: 735)
        let w = GuardFix.window(1, frame: corrected)
        let result = MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                               barTops: [1: 27], applied: [1: corrected])
        #expect(result.map(\.frame) == [CGRect(x: 0, y: 27, width: 1000, height: 748)])
    }

    @Test func correctedWindowTheUserResizedIsLeftAlone() {
        let corrected = CGRect(x: 0, y: 40, width: 1000, height: 735)
        let moved = GuardFix.window(1, frame: CGRect(x: 120, y: 90, width: 600, height: 400))
        #expect(MaximizeGuard.corrections(windows: [moved], screens: GuardFix.screens,
                                          barTops: [1: 56], applied: [1: corrected]).isEmpty)
    }

    @Test func appliedFrameOfAnotherWindowDoesNotLeak() {
        let corrected = CGRect(x: 0, y: 40, width: 1000, height: 735)
        let other = GuardFix.window(2, frame: corrected)
        #expect(MaximizeGuard.corrections(windows: [other], screens: GuardFix.screens,
                                          barTops: [1: 56], applied: [1: corrected]).isEmpty)
    }

    @Test func correctedWindowIsNotResentForTheSameBar() {
        let corrected = CGRect(x: 0, y: 40, width: 1000, height: 735)
        let w = GuardFix.window(1, frame: corrected)
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: GuardFix.barTops,
                                          applied: [1: corrected]).isEmpty)
    }

    @Test func correctionNeverReachesBelowTheVisibleFrame() {
        // Dock taller than the bar: the corrected bottom stays on visibleFrame.
        let vf = CGRect(x: 0, y: 60, width: 1000, height: 715)
        let screen = ScreenInfo(id: 1, frame: Fix.screenA.frame, visibleFrame: vf)
        let corrected = CGRect(x: 0, y: 80, width: 1000, height: 695)
        let w = GuardFix.window(1, frame: corrected)
        let result = MaximizeGuard.corrections(windows: [w], screens: [screen],
                                               barTops: [1: 40], applied: [1: corrected])
        #expect(result.map(\.frame) == [vf])
    }

    @Test func unknownScreenIsSkipped() {
        let w = GuardFix.window(1, frame: GuardFix.visibleA, screenID: 99)
        #expect(MaximizeGuard.corrections(windows: [w], screens: GuardFix.screens,
                                          barTops: [99: 40]).isEmpty)
    }
}

struct MaximizeGuardLedgerTests {
    private let maximized = GuardFix.window(1, frame: GuardFix.visibleA)
    private var correction: MaximizeGuard.Correction {
        MaximizeGuard.Correction(window: maximized,
                                 frame: CGRect(x: 0, y: 40, width: 1000, height: 735))
    }
    private func sent(attempts: Int, at time: TimeInterval) -> [UInt32: MaximizeGuard.Sent] {
        [1: MaximizeGuard.Sent(frame: correction.frame, attempts: attempts, lastSent: time)]
    }

    @Test func newCorrectionIsSentAndRemembered() {
        let plan = MaximizeGuard.filter([correction], windows: [maximized], ledger: [:], now: 10)
        #expect(plan.send == [correction])
        #expect(plan.ledger == sent(attempts: 1, at: 10))
    }

    @Test func snappedBackWindowIsNotResentImmediately() {
        // Still maximized right after the send: a zoom animation may still be
        // running and would undo an immediate retry too.
        let plan = MaximizeGuard.filter([correction], windows: [maximized],
                                        ledger: sent(attempts: 1, at: 10), now: 10.5)
        #expect(plan.send.isEmpty)
        #expect(plan.ledger == sent(attempts: 1, at: 10))
    }

    @Test func snappedBackWindowIsRetriedAfterInterval() {
        let plan = MaximizeGuard.filter([correction], windows: [maximized],
                                        ledger: sent(attempts: 1, at: 10), now: 11)
        #expect(plan.send == [correction])
        #expect(plan.ledger == sent(attempts: 2, at: 11))
    }

    @Test func persistentSnapBackIsNotFoughtForever() {
        let plan = MaximizeGuard.filter([correction], windows: [maximized],
                                        ledger: sent(attempts: MaximizeGuard.maxAttempts, at: 10),
                                        now: 100)
        #expect(plan.send.isEmpty)
        #expect(plan.ledger == sent(attempts: MaximizeGuard.maxAttempts, at: 10))
    }

    @Test func acceptedCorrectionClearsLedger() {
        // Window now sits at the corrected frame: the correction stuck.
        let settled = GuardFix.window(1, frame: correction.frame)
        let plan = MaximizeGuard.filter([], windows: [settled],
                                        ledger: sent(attempts: 1, at: 10), now: 11)
        #expect(plan.ledger.isEmpty)
    }

    @Test func reMaximizeAfterAcceptedCorrectionIsSentAgain() {
        let settled = GuardFix.window(1, frame: correction.frame)
        let cleared = MaximizeGuard.filter([], windows: [settled],
                                           ledger: sent(attempts: MaximizeGuard.maxAttempts, at: 10),
                                           now: 10.2).ledger
        let plan = MaximizeGuard.filter([correction], windows: [maximized], ledger: cleared,
                                        now: 10.4)
        #expect(plan.send == [correction])
    }

    @Test func unmaximizedWindowClearsExhaustedLedger() {
        // The guard gave up, then the user restored the window to a normal
        // size: a later re-maximize gets a fresh attempt budget.
        let restored = GuardFix.window(1, frame: CGRect(x: 100, y: 100, width: 500, height: 400))
        let cleared = MaximizeGuard.filter([], windows: [restored],
                                           ledger: sent(attempts: MaximizeGuard.maxAttempts, at: 10),
                                           now: 50).ledger
        #expect(cleared.isEmpty)
        let plan = MaximizeGuard.filter([correction], windows: [maximized], ledger: cleared, now: 51)
        #expect(plan.send == [correction])
    }

    @Test func unreachedSendDoesNotUseAnAttempt() {
        let ledger = MaximizeGuard.unreached(1, ledger: sent(attempts: 1, at: 10))
        #expect(ledger == sent(attempts: 0, at: 10))
        // Still spaced by retryInterval.
        #expect(MaximizeGuard.filter([correction], windows: [maximized], ledger: ledger,
                                     now: 10.5).send.isEmpty)
        #expect(MaximizeGuard.filter([correction], windows: [maximized], ledger: ledger,
                                     now: 11).send == [correction])
    }

    @Test func unreachedSendsNeverExhaustTheBudget() {
        var ledger: [UInt32: MaximizeGuard.Sent] = [:]
        for step in 0..<10 {
            let plan = MaximizeGuard.filter([correction], windows: [maximized], ledger: ledger,
                                            now: TimeInterval(10 + step))
            #expect(plan.send == [correction])
            ledger = MaximizeGuard.unreached(1, ledger: plan.ledger)
        }
    }

    @Test func vanishedWindowClearsLedger() {
        let plan = MaximizeGuard.filter([], windows: [], ledger: sent(attempts: 1, at: 10), now: 11)
        #expect(plan.ledger.isEmpty)
    }

    @Test func changedBarGeometryResendsDifferentCorrection() {
        // Same window, new bar top → different frame → send at once, with a
        // fresh attempt budget, despite the exhausted old entry.
        let taller = MaximizeGuard.Correction(
            window: maximized, frame: CGRect(x: 0, y: 56, width: 1000, height: 719))
        let plan = MaximizeGuard.filter([taller], windows: [maximized],
                                        ledger: sent(attempts: MaximizeGuard.maxAttempts, at: 10),
                                        now: 10.1)
        #expect(plan.send == [taller])
        #expect(plan.ledger == [1: MaximizeGuard.Sent(frame: taller.frame, attempts: 1,
                                                      lastSent: 10.1)])
    }
}

struct ScreenInfoVisibleFrameTests {
    @Test func visibleFrameDefaultsToFrame() {
        let screen = ScreenInfo(id: 7, frame: CGRect(x: 0, y: 0, width: 1000, height: 800))
        #expect(screen.visibleFrame == screen.frame)
    }

    @Test func visibleFrameCanDiffer() {
        let vf = CGRect(x: 0, y: 0, width: 1000, height: 775)
        let screen = ScreenInfo(id: 7, frame: CGRect(x: 0, y: 0, width: 1000, height: 800),
                                visibleFrame: vf)
        #expect(screen.visibleFrame == vf)
    }
}
