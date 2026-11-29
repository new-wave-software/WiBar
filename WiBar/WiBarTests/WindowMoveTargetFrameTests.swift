import Testing
import CoreGraphics
@testable import WiBar

/// `WindowMove.targetFrame` — where a window lands when sent to another display.
struct WindowMoveTargetFrameTests {
    @Test func sameSizeScreensPreserveSizeAndRelativePosition() {
        let window = CGRect(x: 100, y: 150, width: 400, height: 300)
        let result = WindowMove.targetFrame(for: window, from: Fix.screenA, to: Fix.screenB)
        #expect(result == CGRect(x: 1100, y: 150, width: 400, height: 300))
    }

    @Test func smallerTargetScalesProportionally() {
        let small = ScreenInfo(id: 3, frame: CGRect(x: 1000, y: 0, width: 500, height: 400))
        let window = CGRect(x: 100, y: 200, width: 400, height: 300)
        let result = WindowMove.targetFrame(for: window, from: Fix.screenA, to: small)
        #expect(result == CGRect(x: 1050, y: 100, width: 200, height: 150))
    }

    @Test func visibleFrameIsUsedNotFullFrame() {
        // Both screens have a 25 pt menu-bar strip carved off the top; a window
        // at the visible origin stays at the visible origin.
        let source = ScreenInfo(id: 1, frame: Fix.screenA.frame,
                                visibleFrame: CGRect(x: 0, y: 0, width: 1000, height: 775))
        let target = ScreenInfo(id: 2, frame: Fix.screenB.frame,
                                visibleFrame: CGRect(x: 1000, y: 0, width: 1000, height: 775))
        let window = CGRect(x: 0, y: 0, width: 400, height: 300)
        let result = WindowMove.targetFrame(for: window, from: source, to: target)
        #expect(result == CGRect(x: 1000, y: 0, width: 400, height: 300))
    }

    @Test func resultAlwaysInsideTargetVisibleFrame() {
        // A window hanging half off the source screen still lands fully on target.
        let window = CGRect(x: 800, y: 600, width: 400, height: 300)
        let result = WindowMove.targetFrame(for: window, from: Fix.screenA, to: Fix.screenB)
        #expect(Fix.screenB.visibleFrame.contains(result))
    }

    @Test func oversizedWindowIsClampedToTarget() {
        let small = ScreenInfo(id: 3, frame: CGRect(x: 1000, y: 0, width: 500, height: 400))
        let window = CGRect(x: -100, y: -50, width: 1200, height: 900)
        let result = WindowMove.targetFrame(for: window, from: Fix.screenA, to: small)
        #expect(small.visibleFrame.contains(result))
        #expect(result.width <= small.visibleFrame.width)
        #expect(result.height <= small.visibleFrame.height)
    }

    @Test func degenerateSourceFallsBackToTargetVisibleFrame() {
        let zero = ScreenInfo(id: 9, frame: .zero)
        let window = CGRect(x: 10, y: 10, width: 400, height: 300)
        let result = WindowMove.targetFrame(for: window, from: zero, to: Fix.screenB)
        #expect(result == Fix.screenB.visibleFrame)
    }
}

/// `WindowMove.movedFrame` — the guarded entry point the move action uses.
/// A window whose AX geometry could not be read carries `.null`, which would
/// otherwise compute a zero-sized frame parked at the target's far edge.
struct WindowMoveValidationTests {
    @Test func nullFrameIsRejected() {
        #expect(WindowMove.movedFrame(for: .null, from: Fix.screenA, to: Fix.screenB) == nil)
    }

    @Test func infiniteFrameIsRejected() {
        #expect(WindowMove.movedFrame(for: .infinite, from: Fix.screenA, to: Fix.screenB) == nil)
    }

    @Test func zeroSizedFrameIsRejected() {
        let zeroSize = CGRect(x: 100, y: 100, width: 0, height: 300)
        #expect(WindowMove.movedFrame(for: zeroSize, from: Fix.screenA, to: Fix.screenB) == nil)
    }

    @Test func nonFiniteFrameIsRejected() {
        let nan = CGRect(x: CGFloat.nan, y: 100, width: 400, height: 300)
        #expect(WindowMove.movedFrame(for: nan, from: Fix.screenA, to: Fix.screenB) == nil)
    }

    @Test func usableFrameMatchesTargetFrame() {
        let window = CGRect(x: 100, y: 150, width: 400, height: 300)
        #expect(WindowMove.movedFrame(for: window, from: Fix.screenA, to: Fix.screenB)
                == WindowMove.targetFrame(for: window, from: Fix.screenA, to: Fix.screenB))
    }
}
