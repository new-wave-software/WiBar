/// Most-recently-used order of window IDs for the window switcher; the front
/// is the most recent. Focus changes bump a window to the front; nothing else
/// reorders known windows.
struct WindowMRU: Equatable, Sendable {
    private(set) var ids: [UInt32] = []

    /// Reconcile with the tracker's current windows. Closed windows drop out.
    /// Newly seen windows append after the known ones: on-screen windows in
    /// front-to-back `stackingOrder` (CG order) first, then the rest
    /// (minimized, other Spaces) in `windowIDs` order. So the first pass after
    /// launch approximates real recency rather than bar order. Finally the
    /// focused window moves to the front.
    func updated(windowIDs: [UInt32], stackingOrder: [UInt32], focusedID: UInt32?) -> WindowMRU {
        let current = Set(windowIDs)
        var result = WindowMRU()
        result.ids = ids.filter(current.contains)
        var known = Set(result.ids)
        for id in stackingOrder where current.contains(id) && !known.contains(id) {
            result.ids.append(id)
            known.insert(id)
        }
        for id in windowIDs where !known.contains(id) {
            result.ids.append(id)
            known.insert(id)
        }
        if let focusedID { result = result.bumped(focusedID) }
        return result
    }

    /// Move `id` to the front; an id not in the list is ignored.
    func bumped(_ id: UInt32) -> WindowMRU {
        guard let index = ids.firstIndex(of: id), index != 0 else { return self }
        var result = self
        result.ids.remove(at: index)
        result.ids.insert(id, at: 0)
        return result
    }
}
