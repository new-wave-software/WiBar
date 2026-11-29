import SwiftUI

/// Drag-to-reorder for bar items: pinned apps move between pin slots, free
/// window tabs rewrite the screen's display order with a live shuffle
/// preview. Layout and item rendering live in BarView.swift.
extension BarView {
    struct DragState: Equatable {
        var id: String
        var translation: CGFloat
    }

    func dragGesture(for item: BarItem) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($drag) { value, state, _ in
                state = DragState(id: item.id, translation: value.translation.width)
            }
            .onEnded { value in
                endDrag(for: item, translation: value.translation.width)
            }
    }

    private func endDrag(for item: BarItem, translation: CGFloat) {
        // A drag stays within its own row of this panel: the frames of other
        // rows (and of the other wing) cannot be compared by x.
        let all = currentItems()
        guard let items = split(all).rows.first(where: { $0.contains { $0.id == item.id } }),
              let rowStart = all.firstIndex(where: { $0.id == items[0].id }),
              let frame = tabFrames[item.id] else { return }
        let visualMidX = frame.midX + translation
        if let bundleID = pinnedBundleID(of: item) {
            // A pinned drag moves the whole app to a new pin slot: the number
            // of other pinned apps whose block midpoint is left of the drop,
            // plus those drawn before this row.
            let earlier = Set(all.prefix(rowStart).compactMap { pinnedBundleID(of: $0) })
            let target = pinStore.pins.count { pin in
                guard pin.bundleID != bundleID else { return false }
                guard let midX = blockMidX(of: pin.bundleID, in: items) else {
                    return earlier.contains(pin.bundleID)
                }
                return midX < visualMidX
            }
            withAnimation(.snappy(duration: 0.2)) {
                pinStore.move(bundleID, toIndex: target)
            }
        } else {
            // A free-tab drag rewrites this screen's full display order,
            // clamped so it cannot enter the pinned region. The reordered row
            // is spliced back between the items before and after it; listing
            // the row alone would move it ahead of every earlier one.
            let pinnedCount = items.prefix { pinnedBundleID(of: $0) != nil }.count
            var others = items.filter { $0.id != item.id }
            let target = max(pinnedCount,
                             others.count { tabFrames[$0.id].map { $0.midX < visualMidX } ?? false })
            others.insert(item, at: min(target, others.count))
            var order = all
            order.replaceSubrange(rowStart..<rowStart + items.count, with: others)
            withAnimation(.snappy(duration: 0.2)) {
                tracker.reorder(order.flatMap(\.windowIDs), on: screenID)
            }
        }
    }

    /// Live shuffle preview for free-tab drags. Pinned drags move only the
    /// dragged tab and snap into place on drop.
    func offsetX(for item: BarItem, in items: [BarItem]) -> CGFloat {
        guard let drag else { return 0 }
        if item.id == drag.id { return drag.translation }
        guard let draggedItem = items.first(where: { $0.id == drag.id }),
              pinnedBundleID(of: draggedItem) == nil,
              pinnedBundleID(of: item) == nil,
              let draggedFrame = tabFrames[drag.id],
              let from = items.firstIndex(where: { $0.id == drag.id }),
              let mine = items.firstIndex(where: { $0.id == item.id }) else { return 0 }
        let pinnedCount = items.prefix { pinnedBundleID(of: $0) != nil }.count
        let visualMidX = draggedFrame.midX + drag.translation
        let target = max(pinnedCount,
                         items.count { other in
                             other.id != drag.id
                                 && (tabFrames[other.id].map { $0.midX < visualMidX } ?? false)
                         })
        let shift = draggedFrame.width + Self.tabSpacing
        if target > from, mine > from, mine <= target { return -shift }
        if target < from, mine >= target, mine < from { return shift }
        return 0
    }

    /// Bundle ID when the item lives in the pinned region (a launch button
    /// or a pinned app's window tab); nil for free window tabs.
    private func pinnedBundleID(of item: BarItem) -> String? {
        switch item {
        case .pin(let pin):
            return pin.bundleID
        case .window(let window):
            guard let bundleID = window.bundleID, pinStore.isPinned(bundleID) else { return nil }
            return bundleID
        case .tileGroup:
            return nil
        }
    }

    /// Midpoint of a pinned app's block: the union of its tabs' base frames.
    private func blockMidX(of bundleID: String, in items: [BarItem]) -> CGFloat? {
        let frames = items.filter { pinnedBundleID(of: $0) == bundleID }
            .compactMap { tabFrames[$0.id] }
        guard let first = frames.first else { return nil }
        return frames.dropFirst().reduce(first) { $0.union($1) }.midX
    }
}
