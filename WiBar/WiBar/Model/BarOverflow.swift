import CoreGraphics

/// How many bar items fit, and how many go to the overflow menu.
///
/// The bar is one row on a fixed-width panel: with enough windows open the
/// items would run past the screen edge, taking the start button and the last
/// tabs with them. Everything past the fit goes into a menu behind a single
/// chevron button, which is always reachable because its width is reserved
/// before the tabs are counted.
enum BarOverflow {
    /// Narrowest a tab may be squeezed to (mirrors WindowButtonView's minWidth).
    static let itemMinWidth: CGFloat = 36
    /// Width reserved for the overflow chevron button.
    static let buttonWidth: CGFloat = 28

    /// Number of leading items to render inline. The rest belong in the menu.
    ///
    /// `available` is the width left for items after the bar's own padding and
    /// the start button. A non-positive width shows nothing inline: the menu
    /// still lists every item.
    static func visibleCount(total: Int, available: CGFloat, spacing: CGFloat,
                             itemMinWidth: CGFloat = itemMinWidth,
                             buttonWidth: CGFloat = buttonWidth) -> Int {
        guard total > 0 else { return 0 }
        guard available > 0 else { return 0 }
        if width(for: total, spacing: spacing, itemMinWidth: itemMinWidth) <= available {
            return total
        }
        // The chevron and its spacing come out of the budget first.
        let budget = available - buttonWidth - spacing
        guard budget >= itemMinWidth else { return 0 }
        let fitting = Int((budget + spacing) / (itemMinWidth + spacing))
        return max(0, min(fitting, total - 1))
    }

    /// Same fit for items of differing minimum widths (a tile group is wider
    /// than a tab): the longest prefix of `widths` that fits, keeping room
    /// for the chevron whenever anything is left over.
    static func visibleCount(widths: [CGFloat], available: CGFloat, spacing: CGFloat,
                             buttonWidth: CGFloat = buttonWidth) -> Int {
        guard !widths.isEmpty, available > 0 else { return 0 }
        let total = widths.reduce(0, +) + CGFloat(widths.count - 1) * spacing
        if total <= available { return widths.count }
        let budget = available - buttonWidth - spacing
        var used: CGFloat = 0
        var count = 0
        for width in widths.dropLast() {
            let next = used + width + (count > 0 ? spacing : 0)
            guard next <= budget else { break }
            used = next
            count += 1
        }
        return count
    }

    /// Width a tab gets before the bar starts squeezing tabs; decides when a
    /// split bar's left wing is full enough to continue on the right one.
    static let comfortableItemWidth: CGFloat = 140

    /// How many leading items a split bar's left wing takes; the rest go to
    /// the right wing, which also owns the overflow menu.
    ///
    /// The left wing fills up at `comfortableWidths` first. It is squeezed
    /// further (down to `widths`, the minimums) only while the right wing
    /// could not hold the remainder without overflowing.
    static func leadingCount(widths: [CGFloat], comfortableWidths: [CGFloat],
                             leadingAvailable: CGFloat, trailingAvailable: CGFloat,
                             spacing: CGFloat) -> Int {
        lineCounts(widths: widths, comfortableWidths: comfortableWidths,
                   lines: [leadingAvailable, trailingAvailable], spacing: spacing)[0]
    }

    /// Cuts the item row into consecutive lines: a multi-row bar's rows, top
    /// to bottom, the left wing's before the right wing's. `lines` holds the
    /// width available on each; the result is the item count of every line
    /// but the last, which gets the remainder (and the overflow menu).
    ///
    /// Each line fills up at `comfortableWidths` first and is squeezed
    /// further (down to `widths`, the minimums) only while the lines after it
    /// could not hold the remainder.
    static func lineCounts(widths: [CGFloat], comfortableWidths: [CGFloat],
                           lines: [CGFloat], spacing: CGFloat) -> [Int] {
        var counts: [Int] = []
        var start = 0
        for (index, available) in lines.dropLast().enumerated() {
            let capacity = prefixCount(widths: widths[start...], available: available, spacing: spacing)
            var count = min(capacity, prefixCount(widths: comfortableWidths[start...],
                                                  available: available, spacing: spacing))
            while count < capacity,
                  !fits(widths[(start + count)...], in: lines[(index + 1)...], spacing: spacing) {
                count += 1
            }
            counts.append(count)
            start += count
        }
        return counts
    }

    /// Whether `widths` can be laid out over `lines` in order, at these widths.
    private static func fits(_ widths: ArraySlice<CGFloat>, in lines: ArraySlice<CGFloat>,
                             spacing: CGFloat) -> Bool {
        var rest = widths
        for available in lines {
            rest = rest.dropFirst(prefixCount(widths: rest, available: available, spacing: spacing))
        }
        return rest.isEmpty
    }

    /// Longest prefix of `widths` that fits in `available`, no chevron kept.
    private static func prefixCount(widths: ArraySlice<CGFloat>, available: CGFloat,
                                    spacing: CGFloat) -> Int {
        var used: CGFloat = 0
        var count = 0
        for width in widths {
            let next = used + width + (count > 0 ? spacing : 0)
            guard next <= available else { break }
            used = next
            count += 1
        }
        return count
    }

    /// Width `count` items need at their narrowest, spacing included.
    static func width(for count: Int, spacing: CGFloat,
                      itemMinWidth: CGFloat = itemMinWidth) -> CGFloat {
        guard count > 0 else { return 0 }
        return CGFloat(count) * itemMinWidth + CGFloat(count - 1) * spacing
    }
}
