import Testing
import Foundation
import CoreGraphics
@testable import WiBar

private let area = CGRect(x: 0, y: 40, width: 1000, height: 760)

private func win(_ id: UInt32, frame: CGRect = .zero, bundleID: String? = nil,
                 minimized: Bool = false, fullScreen: Bool = false) -> TrackedWindow {
    TrackedWindow(id: id, pid: 100, bundleID: bundleID, appName: "App", title: "W\(id)",
                  frame: frame, screenID: 1, isMinimized: minimized, isFocused: false,
                  isFullScreen: fullScreen)
}

private func entry(_ slot: TileSlot, frame: CGRect, confirmed: Bool = true,
                   appliedAt: TimeInterval = 0, pid: Int32 = 100) -> TileEntry {
    TileEntry(slot: slot, screenID: 1, pid: pid, frame: frame, area: area, gap: 0,
              restoreFrame: nil, appliedAt: appliedAt, confirmed: confirmed)
}

struct TileSlotTests {
    @Test func halvesSplitTheAreaInCocoaOrientation() {
        #expect(TileSlot.leftHalf.frame(in: area) == CGRect(x: 0, y: 40, width: 500, height: 760))
        #expect(TileSlot.rightHalf.frame(in: area) == CGRect(x: 500, y: 40, width: 500, height: 760))
        // y grows upward: the top half is the upper band.
        #expect(TileSlot.topHalf.frame(in: area) == CGRect(x: 0, y: 420, width: 1000, height: 380))
        #expect(TileSlot.bottomRight.frame(in: area) == CGRect(x: 500, y: 40, width: 500, height: 380))
    }

    @Test func thirdsCoverTheWidthWithoutSeams() {
        let frames = TileSize.third.slots.map { $0.frame(in: area) }
        #expect(frames[0].minX == 0)
        #expect(frames[0].maxX == frames[1].minX)
        #expect(frames[1].maxX == frames[2].minX)
        #expect(frames[2].maxX == 1000)
    }

    @Test func offeredSizesFollowTheQuarterAndThirdSettings() {
        #expect(Tiling.offeredSizes(quarters: true, thirds: false) == [.half, .quarter])
        #expect(Tiling.offeredSizes(quarters: true, thirds: true) == [.half, .quarter, .third])
        #expect(Tiling.offeredSizes(quarters: false, thirds: true) == [.half, .third])
        #expect(Tiling.offeredSizes(quarters: false, thirds: false) == [.half])
    }

    @Test func gapSeparatesTilesAndInsetsTheEdgesEqually() {
        let left = TileSlot.leftHalf.frame(in: area, gap: 10)
        let right = TileSlot.rightHalf.frame(in: area, gap: 10)
        #expect(left.minX == 10)
        #expect(right.minX - left.maxX == 10)
        #expect(right.maxX == 990)
        #expect(left.minY == 50)
        #expect(left.maxY == 790)
    }

    @Test func touchingSlotsDoNotOverlap() {
        #expect(!TileSlot.leftHalf.overlaps(.rightHalf))
        #expect(!TileSlot.leftHalf.overlaps(.topRight))
        #expect(!TileSlot.leftThird.overlaps(.centerThird))
        #expect(TileSlot.leftHalf.overlaps(.topLeft))
        #expect(TileSlot.topHalf.overlaps(.leftHalf))
        #expect(TileSlot.centerThird.overlaps(.leftHalf))
    }

    @Test func everySlotBelongsToItsSize() {
        for slot in TileSlot.allCases {
            #expect(slot.size.slots.contains(slot))
        }
    }

    @Test func areaStopsAtTheBarButNeverBelowTheVisibleFrame() {
        let visible = CGRect(x: 0, y: 70, width: 1000, height: 700)
        #expect(Tiling.area(visibleFrame: visible, barTop: 110)
                == CGRect(x: 0, y: 110, width: 1000, height: 660))
        #expect(Tiling.area(visibleFrame: visible, barTop: 40) == visible)
        #expect(Tiling.area(visibleFrame: visible, barTop: nil) == visible)
    }

    @Test func oversizedWindowIsPulledBackInsideTheArea() {
        // Right half, but the app's minimum width is 700: it spills off the right.
        let wide = CGRect(x: 500, y: 40, width: 700, height: 760)
        #expect(Tiling.fitted(wide, in: area).minX == 300)
        // Bottom quarter with a minimum height of 500: it spills under the bar.
        let tall = CGRect(x: 0, y: -80, width: 500, height: 500)
        #expect(Tiling.fitted(tall, in: area).minY == 40)
        let fine = CGRect(x: 0, y: 40, width: 500, height: 760)
        #expect(Tiling.fitted(fine, in: area) == fine)
    }
    @Test func aFrameFillsTheAreaEdgeToEdgeWithinTolerance() {
        let area = CGRect(x: 0, y: 40, width: 1440, height: 835)
        #expect(Tiling.fills(area, area: area))
        #expect(Tiling.fills(area.insetBy(dx: 4, dy: 4), area: area))
        #expect(!Tiling.fills(area.insetBy(dx: 6, dy: 0), area: area))
        #expect(!Tiling.fills(TileSlot.leftHalf.frame(in: area), area: area))
    }

    @Test func defaultRestoreFrameIsCentredInsideTheArea() {
        let area = CGRect(x: 100, y: 40, width: 1000, height: 800)
        let frame = Tiling.defaultRestoreFrame(in: area)
        #expect(frame == CGRect(x: 250, y: 160, width: 700, height: 560))
    }
}

struct TilePlannerTests {
    @Test func firstHalfGoesLeftSecondTakesTheEmptyRight() {
        #expect(TilePlanner.freeSlot(of: .half, occupied: []) == .leftHalf)
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.leftHalf]) == .rightHalf)
    }

    @Test func quarterFillsTheSpaceBesideAHalf() {
        #expect(TilePlanner.freeSlot(of: .quarter, occupied: [.leftHalf]) == .topRight)
        #expect(TilePlanner.freeSlot(of: .quarter, occupied: [.leftHalf, .topRight]) == .bottomRight)
    }

    @Test func halfTakesTheSideLeftByTwoQuarters() {
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.topLeft, .bottomLeft]) == .rightHalf)
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.topLeft, .topRight]) == .bottomHalf)
    }

    @Test func fullDisplayFallsBackToTheLeastCoveredSlot() {
        // Left half taken, plus the top-right quarter: every half overlaps
        // something; the right half overlaps the least.
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.leftHalf, .topRight]) == .rightHalf)
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.leftHalf, .rightHalf]) == .leftHalf)
    }

    @Test func choosingTheSameSizeAgainMovesToTheNextFreeSlot() {
        #expect(TilePlanner.freeSlot(of: .half, occupied: [], current: .leftHalf) == .rightHalf)
        #expect(TilePlanner.freeSlot(of: .quarter, occupied: [.topRight], current: .topLeft) == .bottomLeft)
        // Nowhere else to go: it stays put.
        #expect(TilePlanner.freeSlot(of: .half, occupied: [.rightHalf], current: .leftHalf) == .leftHalf)
    }

    @Test func movingOntoAnOccupiedSlotSwaps() {
        let plan = TilePlanner.place(1, in: .rightHalf, assignments: [1: .leftHalf, 2: .rightHalf])
        #expect(plan.assignments == [1: .rightHalf, 2: .leftHalf])
        #expect(plan.evicted.isEmpty)
    }

    @Test func displacedTileMovesToAFreeSlotOfItsSize() {
        // 1 turns from the left half to the top half; the right half cannot
        // take the vacated left (it overlaps the top) and drops to the bottom.
        let plan = TilePlanner.place(1, in: .topHalf, assignments: [1: .leftHalf, 2: .rightHalf])
        #expect(plan.assignments == [1: .topHalf, 2: .bottomHalf])
        #expect(plan.evicted.isEmpty)
    }

    @Test func newHalfPushesQuartersToTheOtherSide() {
        let plan = TilePlanner.place(3, in: .leftHalf, assignments: [1: .topLeft, 2: .bottomRight])
        #expect(plan.assignments == [1: .topRight, 2: .bottomRight, 3: .leftHalf])
        #expect(plan.evicted.isEmpty)
    }

    @Test func tileWithNowhereToGoIsEvicted() {
        let plan = TilePlanner.place(3, in: .leftHalf, assignments: [1: .leftHalf, 2: .rightHalf])
        #expect(plan.assignments == [2: .rightHalf, 3: .leftHalf])
        #expect(plan.evicted == [1])
    }

    @Test func untouchedTilesKeepTheirSlots() {
        let plan = TilePlanner.place(3, in: .bottomRight, assignments: [1: .leftHalf, 2: .topRight])
        #expect(plan.assignments == [1: .leftHalf, 2: .topRight, 3: .bottomRight])
    }
}

struct TileLedgerTests {
    private let slotFrame = TileSlot.leftHalf.frame(in: area)
    private let running: Set<Int32> = [100]

    @Test func windowInPlaceIsConfirmed() {
        let result = TileLedger.reconciled([UInt32(1): entry(.leftHalf, frame: slotFrame, confirmed: false)],
                                           windows: [win(1, frame: slotFrame.offsetBy(dx: 2, dy: 0))],
                                           runningPIDs: running, now: 10)
        #expect(result[1]?.confirmed == true)
    }

    @Test func movedWindowLeavesTheLedger() {
        let result = TileLedger.reconciled([UInt32(1): entry(.leftHalf, frame: slotFrame)],
                                           windows: [win(1, frame: slotFrame.offsetBy(dx: 60, dy: 0))],
                                           runningPIDs: running, now: 10)
        #expect(result.isEmpty)
    }

    @Test func freshTileSurvivesAStaleFrameDuringTheGracePeriod() {
        let stale = CGRect(x: 80, y: 200, width: 900, height: 640)
        let entries: [UInt32: TileEntry] = [1: entry(.leftHalf, frame: slotFrame, confirmed: false, appliedAt: 10)]
        #expect(TileLedger.reconciled(entries, windows: [win(1, frame: stale)],
                                      runningPIDs: running, now: 10.5)[1] != nil)
        #expect(TileLedger.reconciled(entries, windows: [win(1, frame: stale)],
                                      runningPIDs: running, now: 13).isEmpty)
    }

    @Test func windowOnAnotherDesktopIsKeptWhileItsAppRuns() {
        let entries: [UInt32: TileEntry] = [1: entry(.leftHalf, frame: slotFrame)]
        #expect(TileLedger.reconciled(entries, windows: [], runningPIDs: running, now: 10) == entries)
        #expect(TileLedger.reconciled(entries, windows: [], runningPIDs: [], now: 10).isEmpty)
    }

    @Test func minimizedWindowWithUnreadableFrameIsKept() {
        let entries: [UInt32: TileEntry] = [1: entry(.leftHalf, frame: slotFrame)]
        let result = TileLedger.reconciled(entries, windows: [win(1, frame: .null, minimized: true)],
                                           runningPIDs: running, now: 10)
        #expect(result == entries)
    }

    @Test func fullScreenWindowLeavesTheLedger() {
        let result = TileLedger.reconciled([UInt32(1): entry(.leftHalf, frame: slotFrame)],
                                           windows: [win(1, frame: slotFrame, fullScreen: true)],
                                           runningPIDs: running, now: 10)
        #expect(result.isEmpty)
    }

    @Test func ledgerRoundTripsThroughJSON() throws {
        let entries: [UInt32: TileEntry] = [7: entry(.topRight, frame: slotFrame)]
        let data = try JSONEncoder().encode(entries)
        #expect(try JSONDecoder().decode([UInt32: TileEntry].self, from: data) == entries)
    }
}

struct TileGroupComposeTests {
    private func pin(_ bundleID: String) -> TaskbarPin {
        TaskbarPin(bundleID: bundleID, path: "/Applications/App.app", name: "App")
    }

    @Test func loneTiledWindowKeepsItsOwnTab() {
        let windows = [win(1), win(2)]
        let items = BarItems.compose(windows: windows, pins: [], isMainScreen: true,
                                     tiles: [2: .leftHalf])
        #expect(items == windows.map(BarItem.window))
    }

    @Test func tiledWindowsCollapseIntoOneGroupInReadingOrder() {
        let windows = [win(1), win(2), win(3), win(4)]
        let items = BarItems.compose(windows: windows, pins: [], isMainScreen: true,
                                     tiles: [2: .rightHalf, 4: .leftHalf])
        #expect(items.map(\.id) == ["w1", "tiles", "w3"])
        #expect(items[1].windowIDs == [4, 2])
    }

    @Test func groupSitsAmongFreeTabsAfterThePinnedRegion() {
        let windows = [win(1, bundleID: "a"), win(2, bundleID: "z"), win(3), win(4)]
        let items = BarItems.compose(windows: windows, pins: [pin("a"), pin("b")],
                                     isMainScreen: true, tiles: [1: .leftHalf, 4: .rightHalf])
        // Pinned app "a" has only a tiled window left, so its launcher shows.
        #expect(items.map(\.id) == ["pa", "pb", "tiles", "w2", "w3"])
    }

    @Test func groupHasAFixedWidth() {
        let group = BarItem.tileGroup([TileMember(window: win(1), slot: .leftHalf),
                                       TileMember(window: win(2), slot: .rightHalf)])
        #expect(group.minWidth == TileGroupMetrics.width)
        #expect(BarItem.window(win(1)).minWidth == BarOverflow.itemMinWidth)
    }

    @Test func memberIconAndTitleShrinkWithTheCell() {
        // Full bar (32 pt chip): halves are full size, quarters shrink.
        #expect(TileGroupMetrics.iconSize(cellHeight: 32) == 20)
        #expect(TileGroupMetrics.iconSize(cellHeight: 16) == 12)
        #expect(TileGroupMetrics.titleSize(iconSize: 20) == 12)
        #expect(TileGroupMetrics.titleSize(iconSize: 12) == 10)
        // Compact bar quarter: too short for text.
        #expect(TileGroupMetrics.iconSize(cellHeight: 9) == 6)
        #expect(TileGroupMetrics.titleSize(iconSize: 6) == nil)
    }
}

struct BarOverflowWidthsTests {
    @Test func matchesTheUniformFitForEqualWidths() {
        for total in 0...12 {
            for available in stride(from: CGFloat(0), through: 500, by: 37) {
                #expect(BarOverflow.visibleCount(widths: Array(repeating: 36, count: total),
                                                 available: available, spacing: 4)
                        == BarOverflow.visibleCount(total: total, available: available, spacing: 4))
            }
        }
    }

    @Test func wideItemOverflowsWithEverythingBehindIt() {
        // 36 + 4 + 150 + 4 + 36 = 230 does not fit in 200; after the chevron
        // (28 + 4) only the first tab fits ahead of the wide group.
        #expect(BarOverflow.visibleCount(widths: [36, 150, 36], available: 200, spacing: 4) == 1)
        #expect(BarOverflow.visibleCount(widths: [36, 150, 36], available: 230, spacing: 4) == 3)
    }
}
