import Testing
import Foundation
import CoreGraphics
@testable import WiBar

struct PinLaunchPlacementTests {
    // A 1000×800 screen whose visible frame starts above a 40 pt bar.
    private let visible = CGRect(x: 2000, y: 40, width: 1000, height: 760)

    @Test func centersWindowInVisibleFrame() {
        let frame = PinLaunch.placement(size: CGSize(width: 400, height: 300), in: visible)
        #expect(frame == CGRect(x: 2300, y: 270, width: 400, height: 300))
    }

    @Test func sizeIsNeverChanged() {
        let size = CGSize(width: 1600, height: 1200)
        let frame = PinLaunch.placement(size: size, in: visible)
        #expect(frame.size == size)
    }

    @Test func oversizedWidthKeepsLeftEdgeInside() {
        let frame = PinLaunch.placement(size: CGSize(width: 1600, height: 300), in: visible)
        #expect(frame.minX == visible.minX)
    }

    @Test func oversizedHeightKeepsTopEdgeInside() {
        let frame = PinLaunch.placement(size: CGSize(width: 400, height: 1200), in: visible)
        // Cocoa coordinates: the top edge is origin.y + height.
        #expect(frame.maxY == visible.maxY)
    }

    @Test func exactFitFillsVisibleFrame() {
        let frame = PinLaunch.placement(size: visible.size, in: visible)
        #expect(frame == visible)
    }
}

struct PinLaunchNewWindowIDTests {
    @Test func picksTheWindowAbsentFromBefore() {
        #expect(PinLaunch.newWindowID(before: [1, 2], after: [1, 2, 7]) == 7)
    }

    @Test func firstEverWindowCountsAsNew() {
        #expect(PinLaunch.newWindowID(before: [], after: [3]) == 3)
    }

    @Test func nilWhenNothingNew() {
        #expect(PinLaunch.newWindowID(before: [1, 2], after: [1, 2]) == nil)
    }

    @Test func nilWhenWindowsOnlyDisappeared() {
        #expect(PinLaunch.newWindowID(before: [1, 2], after: [1]) == nil)
    }

    @Test func ignoresDisappearedWindowsWhenANewOneExists() {
        #expect(PinLaunch.newWindowID(before: [1, 2], after: [5]) == 5)
    }
}

/// Two overlapping pin clicks share a `before` baseline; the claim set is what
/// keeps them from picking the same new window.
struct PinLaunchClaimTests {
    @Test func claimedIDIsSkipped() {
        #expect(PinLaunch.newWindowID(before: [1], after: [1, 2, 3], claimed: [2]) == 3)
    }

    @Test func allNewIDsClaimedGivesNil() {
        #expect(PinLaunch.newWindowID(before: [1], after: [1, 2], claimed: [2]) == nil)
    }

    @Test func claimingDoesNotAffectUnrelatedIDs() {
        #expect(PinLaunch.newWindowID(before: [], after: [5], claimed: [9]) == 5)
    }
}
