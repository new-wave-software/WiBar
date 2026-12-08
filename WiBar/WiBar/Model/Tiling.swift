import CoreGraphics
import Foundation

/// Window tiling: a window tab's right-click menu can snap its window into a
/// half, quarter or third of the display. Pure logic in Cocoa coordinates;
/// TileManager applies the frames via AX and keeps the ledger.
enum Tiling {
    /// UserDefaults key for the feature toggle (Bool); unset = on.
    static let enabledStorageKey = "tilingEnabled"
    static let enabledDefault = true
    /// UserDefaults key for offering quarters next to halves (Bool); unset = off.
    static let quartersStorageKey = "tilingQuarters"
    static let quartersDefault = false
    /// UserDefaults key for offering thirds next to halves (Bool); unset = off.
    static let thirdsStorageKey = "tilingThirds"
    static let thirdsDefault = false
    /// UserDefaults key for the gap between tiles, in points (Int).
    static let gapStorageKey = "tilingGap"
    /// UserDefaults key holding the JSON-encoded tile ledger.
    static let entriesStorageKey = "tilingEntries"

    static let gapNone = 0
    static let gapSmall = 6
    static let gapLarge = 12

    /// The sizes the slot picker offers, in display order. Halves are always
    /// there; quarters and thirds follow their settings.
    static func offeredSizes(quarters: Bool, thirds: Bool) -> [TileSize] {
        [.half] + (quarters ? [.quarter] : []) + (thirds ? [.third] : [])
    }

    /// Where tiles go on a display: its visible frame, with the bottom edge
    /// raised to the bar's top when that display's bar never hides.
    static func area(visibleFrame: CGRect, barTop: CGFloat?) -> CGRect {
        let bottom = max(barTop ?? visibleFrame.minY, visibleFrame.minY)
        return CGRect(x: visibleFrame.minX, y: bottom,
                      width: visibleFrame.width, height: visibleFrame.maxY - bottom)
    }

    /// `frame` shifted (never resized) to lie inside `area` where it can. An
    /// app with a minimum size larger than its slot keeps its top-left corner
    /// and spills right or down, off the display or under the bar; this pulls
    /// it back, preferring to keep the left and top edges on screen.
    static func fitted(_ frame: CGRect, in area: CGRect) -> CGRect {
        var result = frame
        result.origin.x = max(area.minX, min(frame.minX, area.maxX - frame.width))
        result.origin.y = min(area.maxY - frame.height, max(frame.minY, area.minY))
        return result
    }

    /// Whether `frame` covers `area` edge to edge, i.e. the window is
    /// maximized however it got there. Edge-wise like MaximizeGuard.
    static func fills(_ frame: CGRect, area: CGRect, tolerance: CGFloat = 5) -> Bool {
        abs(frame.minX - area.minX) <= tolerance && abs(frame.maxX - area.maxX) <= tolerance
            && abs(frame.minY - area.minY) <= tolerance && abs(frame.maxY - area.maxY) <= tolerance
    }

    /// Where Restore puts a maximized window WiBar has no earlier frame for:
    /// centred, at 70 % of the area.
    static func defaultRestoreFrame(in area: CGRect) -> CGRect {
        let size = CGSize(width: (area.width * 0.7).rounded(), height: (area.height * 0.7).rounded())
        return CGRect(x: (area.midX - size.width / 2).rounded(), y: (area.midY - size.height / 2).rounded(),
                      width: size.width, height: size.height)
    }
}

enum TileSize: Sendable {
    case half, quarter, third

    /// The slots of this size, in the order free space is filled.
    var slots: [TileSlot] {
        switch self {
        case .half: [.leftHalf, .rightHalf, .topHalf, .bottomHalf]
        case .quarter: [.topLeft, .topRight, .bottomLeft, .bottomRight]
        case .third: [.leftThird, .centerThird, .rightThird]
        }
    }
}

/// One tile position on a display. Raw values are persisted in the ledger.
enum TileSlot: String, CaseIterable, Codable, Sendable {
    case leftHalf, rightHalf, topHalf, bottomHalf
    case topLeft, topRight, bottomLeft, bottomRight
    case leftThird, centerThird, rightThird

    var size: TileSize {
        switch self {
        case .leftHalf, .rightHalf, .topHalf, .bottomHalf: .half
        case .topLeft, .topRight, .bottomLeft, .bottomRight: .quarter
        case .leftThird, .centerThird, .rightThird: .third
        }
    }

    /// The slot within a 1×1 display, Cocoa orientation (y grows upward).
    var unitRect: CGRect {
        switch self {
        case .leftHalf: CGRect(x: 0, y: 0, width: 0.5, height: 1)
        case .rightHalf: CGRect(x: 0.5, y: 0, width: 0.5, height: 1)
        case .topHalf: CGRect(x: 0, y: 0.5, width: 1, height: 0.5)
        case .bottomHalf: CGRect(x: 0, y: 0, width: 1, height: 0.5)
        case .topLeft: CGRect(x: 0, y: 0.5, width: 0.5, height: 0.5)
        case .topRight: CGRect(x: 0.5, y: 0.5, width: 0.5, height: 0.5)
        case .bottomLeft: CGRect(x: 0, y: 0, width: 0.5, height: 0.5)
        case .bottomRight: CGRect(x: 0.5, y: 0, width: 0.5, height: 0.5)
        case .leftThird: CGRect(x: 0, y: 0, width: 1.0 / 3, height: 1)
        case .centerThird: CGRect(x: 1.0 / 3, y: 0, width: 1.0 / 3, height: 1)
        case .rightThird: CGRect(x: 2.0 / 3, y: 0, width: 1.0 / 3, height: 1)
        }
    }

    /// Shared area of two slots, as a fraction of the display. Slots that
    /// only touch along an edge share nothing.
    func overlap(with other: TileSlot) -> CGFloat {
        let shared = unitRect.intersection(other.unitRect)
        guard !shared.isNull, shared.width > 1e-6, shared.height > 1e-6 else { return 0 }
        return shared.width * shared.height
    }

    func overlaps(_ other: TileSlot) -> Bool { overlap(with: other) > 0 }

    /// The slot's frame inside `area`, on whole points. `gap` separates
    /// neighbouring tiles and insets them from the area's edges by the same
    /// amount.
    func frame(in area: CGRect, gap: CGFloat = 0) -> CGRect {
        let half = max(0, gap) / 2
        let inner = area.insetBy(dx: half, dy: half)
        let unit = unitRect
        let minX = (inner.minX + unit.minX * inner.width + half).rounded()
        let maxX = (inner.minX + unit.maxX * inner.width - half).rounded()
        let minY = (inner.minY + unit.minY * inner.height + half).rounded()
        let maxY = (inner.minY + unit.maxY * inner.height - half).rounded()
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    /// Left to right, then top to bottom: the order a group's members take
    /// on the bar.
    static func readingOrder(_ a: TileSlot, _ b: TileSlot) -> Bool {
        let (ra, rb) = (a.unitRect, b.unitRect)
        if ra.minX != rb.minX { return ra.minX < rb.minX }
        if ra.maxY != rb.maxY { return ra.maxY > rb.maxY }
        return ra.width * ra.height > rb.width * rb.height
    }
}

/// Decides which slot a window takes and what happens to the tiles in its way.
enum TilePlanner {
    /// The slot of `size` to give a window: the first that no occupied slot
    /// overlaps, else the one overlapping the least. `current` is the slot the
    /// window itself holds (not part of `occupied`): the search starts after
    /// it, so choosing the same size again moves on to the next free slot.
    static func freeSlot(of size: TileSize, occupied: [TileSlot],
                         current: TileSlot? = nil) -> TileSlot {
        var candidates = size.slots
        if let current, let index = candidates.firstIndex(of: current) {
            candidates = Array(candidates[(index + 1)...] + candidates[...index])
        }
        func covered(_ slot: TileSlot) -> CGFloat {
            occupied.reduce(0) { $0 + $1.overlap(with: slot) }
        }
        if let free = candidates.first(where: { covered($0) == 0 }) { return free }
        // min(by:) keeps the first of equals, so ties follow fill order.
        return candidates.min { covered($0) < covered($1) } ?? size.slots[0]
    }

    struct Placement: Equatable {
        /// Every tiled window's slot after the move.
        var assignments: [UInt32: TileSlot]
        /// Windows that had to give way and found no free slot of their size.
        var evicted: [UInt32]
    }

    /// Puts window `id` in `slot`. Tiles the slot overlaps make room: each
    /// moves to the slot the window just left when that is the same size and
    /// free (a swap), otherwise to any free slot of its own size, otherwise
    /// to the vacated slot of another size — and is evicted when none is free.
    static func place(_ id: UInt32, in slot: TileSlot,
                      assignments: [UInt32: TileSlot]) -> Placement {
        var result = assignments
        let vacated = assignments[id]
        result[id] = slot
        let displaced = assignments.keys.sorted()
            .filter { $0 != id && assignments[$0]!.overlaps(slot) }
        for other in displaced { result[other] = nil }
        var evicted: [UInt32] = []
        for other in displaced {
            let size = assignments[other]!.size
            var candidates: [TileSlot] = []
            if let vacated, vacated.size == size { candidates.append(vacated) }
            candidates += size.slots
            if let vacated { candidates.append(vacated) }
            let taken = Array(result.values)
            if let home = candidates.first(where: { candidate in
                !taken.contains { $0.overlaps(candidate) }
            }) {
                result[other] = home
            } else {
                evicted.append(other)
            }
        }
        return Placement(assignments: result, evicted: evicted)
    }
}

/// One tiled window in the ledger.
struct TileEntry: Codable, Equatable, Sendable {
    var slot: TileSlot
    var screenID: UInt32
    var pid: Int32
    /// The frame the window actually took: an app may clamp to its minimum
    /// size or size increments, so this is read back, not assumed.
    var frame: CGRect
    /// The tile area and gap the frame was computed for; a change in either
    /// (bar resized, Dock moved, setting changed) re-applies the slot.
    var area: CGRect
    var gap: CGFloat
    /// Where the window was before it was first tiled; "Untile" puts it back.
    var restoreFrame: CGRect?
    var appliedAt: TimeInterval
    /// The tracker has reported the window at `frame` since it was applied.
    var confirmed: Bool
}

/// Keeps the ledger honest: a window stays tiled only while it sits where
/// WiBar put it.
enum TileLedger {
    /// How far a tiled window's edges may drift and still count as in place.
    static let tolerance: CGFloat = 4
    /// How long a freshly tiled window may report its old frame (the tracker
    /// refreshes on a debounce, apps animate) before it counts as moved away.
    static let grace: TimeInterval = 2

    /// Drops entries whose window the user moved, resized, sent to another
    /// display or took fullscreen, and entries whose app quit. A window
    /// missing from `windows` is kept while its app runs: it is most likely
    /// on another desktop. A minimized window whose frame cannot be read
    /// (stored as `.null`) is kept too.
    static func reconciled(_ entries: [UInt32: TileEntry],
                           windows: [TrackedWindow],
                           runningPIDs: Set<Int32>,
                           now: TimeInterval) -> [UInt32: TileEntry] {
        let byID = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var result: [UInt32: TileEntry] = [:]
        for (id, entry) in entries {
            guard runningPIDs.contains(entry.pid) else { continue }
            guard let window = byID[id] else {
                result[id] = entry
                continue
            }
            var kept = entry
            if window.frame.isUsableWindowFrame,
               window.frame.approximatelyEquals(entry.frame, tolerance: tolerance),
               !window.isFullScreen {
                kept.confirmed = true
            } else if window.frame.isUsableWindowFrame || window.isFullScreen {
                guard !entry.confirmed, now - entry.appliedAt < grace else { continue }
            }
            result[id] = kept
        }
        return result
    }
}

/// A tiled window as a member of its display's group on the bar.
struct TileMember: Equatable, Identifiable, Sendable {
    var window: TrackedWindow
    var slot: TileSlot
    var id: UInt32 { window.id }
}

/// Bar geometry of a tile group: one chip drawn as a miniature of the
/// display, each member in its slot. The chip's width is fixed, so the
/// overflow fit knows it without measuring.
enum TileGroupMetrics {
    static let width: CGFloat = 190
    static let cornerRadius: CGFloat = 6
    static let fullIconSize: CGFloat = 20

    /// Icon side for a member whose cell is `cellHeight` tall: full size in a
    /// full-height cell, shrunk to fit a half-height one.
    static func iconSize(cellHeight: CGFloat) -> CGFloat {
        min(fullIconSize, max(6, (cellHeight - 4).rounded(.down)))
    }

    /// Title point size next to an icon of `iconSize`; nil when the cell is
    /// too short for legible text and the member is drawn icon-only.
    static func titleSize(iconSize: CGFloat) -> CGFloat? {
        if iconSize >= 18 { return 12 }
        return iconSize >= 10 ? max(9, iconSize - 2) : nil
    }
}
