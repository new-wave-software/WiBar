import Testing
@testable import WiBar

struct BadgeFormatTests {
    @Test func plainNumberShowsCount() {
        #expect(BadgeFormat.indicator(for: "4") == .count("4"))
        #expect(BadgeFormat.indicator(for: "99") == .count("99"))
    }

    @Test func largeCountsCapAt99Plus() {
        #expect(BadgeFormat.indicator(for: "100") == .count("99+"))
        #expect(BadgeFormat.indicator(for: "1,234") == .count("99+"))
    }

    @Test func groupedNumberParses() {
        // Grouping separators are stripped before parsing.
        #expect(BadgeFormat.indicator(for: "1 234") == .count("99+"))
    }

    @Test func nonNumericLabelIsDot() {
        #expect(BadgeFormat.indicator(for: "•") == .dot)
        #expect(BadgeFormat.indicator(for: "new") == .dot)
    }

    @Test func emptyOrWhitespaceIsNil() {
        #expect(BadgeFormat.indicator(for: "") == nil)
        #expect(BadgeFormat.indicator(for: "   ") == nil)
    }

    @Test func absurdlyLongDigitStringFallsBackToDot() {
        // Overflows Int; still clearly "there's a badge".
        #expect(BadgeFormat.indicator(for: String(repeating: "9", count: 30)) == .dot)
    }
}
