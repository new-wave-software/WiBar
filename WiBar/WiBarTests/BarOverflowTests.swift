import Testing
import CoreGraphics
@testable import WiBar

/// Every item past the bar's width goes to the overflow menu, whose button is
/// paid for before any tab is placed — so the start button and the menu are
/// reachable no matter how many windows are open.
struct BarOverflowTests {
    private let spacing: CGFloat = 4

    @Test func nothingToShow() {
        #expect(BarOverflow.visibleCount(total: 0, available: 1000, spacing: spacing) == 0)
    }

    @Test func everythingFits() {
        // 10 tabs at 36 pt + 9 gaps = 396.
        #expect(BarOverflow.visibleCount(total: 10, available: 396, spacing: spacing) == 10)
        #expect(BarOverflow.visibleCount(total: 10, available: 1000, spacing: spacing) == 10)
    }

    @Test func oneTooManyLeavesRoomForTheButton() {
        // 10 tabs need 396; with 395 available, the chevron (28 + 4) is taken
        // out first, leaving 363 → floor((363 + 4) / 40) = 9 tabs.
        #expect(BarOverflow.visibleCount(total: 10, available: 395, spacing: spacing) == 9)
    }

    @Test func overflowNeverShowsEveryItemInline() {
        // A count that "fits" the post-button budget still leaves one item for
        // the menu: a chevron with an empty menu would be a dead control.
        #expect(BarOverflow.visibleCount(total: 2, available: 75, spacing: spacing) == 1)
    }

    @Test func tooNarrowForASingleTabShowsOnlyTheMenu() {
        #expect(BarOverflow.visibleCount(total: 30, available: 60, spacing: spacing) == 0)
    }

    @Test func nonPositiveWidthIsHandled() {
        #expect(BarOverflow.visibleCount(total: 5, available: 0, spacing: spacing) == 0)
        #expect(BarOverflow.visibleCount(total: 5, available: -100, spacing: spacing) == 0)
    }

    @Test func thirtyTabsOnAThousandPointBar() {
        // The review's case: 30 tabs need 1196 pt, the bar has ~988 after
        // padding and the start button.
        let visible = BarOverflow.visibleCount(total: 30, available: 988, spacing: spacing)
        #expect(visible == 24)
        #expect(BarOverflow.width(for: visible, spacing: spacing)
                <= 988 - BarOverflow.buttonWidth - spacing)
    }

    @Test func widthCountsGapsBetweenItemsOnly() {
        #expect(BarOverflow.width(for: 0, spacing: spacing) == 0)
        #expect(BarOverflow.width(for: 1, spacing: spacing) == 36)
        #expect(BarOverflow.width(for: 3, spacing: spacing) == 116)
    }

    // MARK: split bar (wings around the Dock)

    private func leading(_ count: Int, leading: CGFloat, trailing: CGFloat) -> Int {
        BarOverflow.leadingCount(widths: Array(repeating: 36, count: count),
                                 comfortableWidths: Array(repeating: 140, count: count),
                                 leadingAvailable: leading, trailingAvailable: trailing,
                                 spacing: spacing)
    }

    @Test func leftWingTakesEverythingThatFitsComfortably() {
        // 3 tabs at 140 + 2 gaps = 428.
        #expect(leading(3, leading: 428, trailing: 400) == 3)
        #expect(leading(2, leading: 428, trailing: 400) == 2)
    }

    @Test func leftWingStopsAtTheComfortableWidthWhileTheRightHasRoom() {
        // 3 fit comfortably on the left; the other 2 need 76 on the right.
        #expect(leading(5, leading: 430, trailing: 400) == 3)
    }

    @Test func leftWingIsSqueezedOnceTheRightWingIsFull() {
        // Right wing holds 5 at their minimum (196); 12 tabs leave 7 for the
        // left, more than its comfortable 3 and within its capacity of 10.
        #expect(leading(12, leading: 430, trailing: 196) == 7)
    }

    @Test func leftWingNeverTakesMoreThanFitsAtMinimumWidth() {
        // Capacity at 36 pt + gaps in 430 is 10; the rest overflows on the right.
        #expect(leading(40, leading: 430, trailing: 196) == 10)
    }

    @Test func wideItemsUseTheirOwnWidths() {
        // A 190 pt tile group then tabs: 190 + 4 + 140 = 334 fits, a third does not.
        let count = BarOverflow.leadingCount(widths: [190, 36, 36], comfortableWidths: [190, 140, 140],
                                             leadingAvailable: 340, trailingAvailable: 400,
                                             spacing: spacing)
        #expect(count == 2)
    }

    // MARK: rows (wings as tall as the Dock)

    private func lines(_ count: Int, _ lines: [CGFloat]) -> [Int] {
        BarOverflow.lineCounts(widths: Array(repeating: 36, count: count),
                               comfortableWidths: Array(repeating: 140, count: count),
                               lines: lines, spacing: spacing)
    }

    @Test func rowsFillInOrderAtTheComfortableWidth() {
        // 284 pt holds 2 comfortable tabs (140 + 4 + 140). Two rows per wing:
        // 7 tabs go 2, 2, 2 and the last row gets the seventh.
        #expect(lines(7, [284, 284, 284, 284]) == [2, 2, 2])
        #expect(lines(3, [284, 284, 284, 284]) == [2, 1, 0])
    }

    @Test func earlierRowsSqueezeOnlyWhenTheLaterOnesAreFull() {
        // 284 pt holds 2 comfortable tabs, or 7 at 36 pt (7 × 36 + 6 × 4 =
        // 276). The first row takes one more tab for each one the second
        // could not hold, and stops at its own 7 even if the rest overflows.
        #expect(lines(9, [284, 284]) == [2])
        #expect(lines(10, [284, 284]) == [3])
        #expect(lines(16, [284, 284]) == [7])
    }

    @Test func aSingleLineHasNoCuts() {
        #expect(lines(5, [284]) == [])
    }
}
