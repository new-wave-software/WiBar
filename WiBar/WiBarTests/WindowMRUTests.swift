import Testing
@testable import WiBar

struct WindowMRUTests {
    @Test func seedsFromStackingOrderWithFocusedFirst() {
        let mru = WindowMRU().updated(windowIDs: [1, 2, 3, 4], stackingOrder: [3, 1, 2], focusedID: 1)
        // 4 is off-screen (e.g. minimized), so it goes after the stacked ones.
        #expect(mru.ids == [1, 3, 2, 4])
    }

    @Test func focusChangeMovesToFront() {
        let mru = WindowMRU().updated(windowIDs: [1, 2, 3], stackingOrder: [1, 2, 3], focusedID: 1)
            .updated(windowIDs: [1, 2, 3], stackingOrder: [3, 1, 2], focusedID: 3)
        #expect(mru.ids == [3, 1, 2])
    }

    @Test func existingOrderIgnoresStackingChanges() {
        let mru = WindowMRU().updated(windowIDs: [1, 2, 3], stackingOrder: [1, 2, 3], focusedID: nil)
            .updated(windowIDs: [1, 2, 3], stackingOrder: [2, 3, 1], focusedID: nil)
        #expect(mru.ids == [1, 2, 3])
    }

    @Test func closedWindowsDropped() {
        let mru = WindowMRU().updated(windowIDs: [1, 2, 3], stackingOrder: [1, 2, 3], focusedID: 1)
            .updated(windowIDs: [1, 3], stackingOrder: [1, 3], focusedID: 1)
        #expect(mru.ids == [1, 3])
    }

    @Test func newWindowsAppendAfterExisting() {
        let mru = WindowMRU().updated(windowIDs: [1, 2], stackingOrder: [1, 2], focusedID: nil)
            .updated(windowIDs: [1, 2, 5], stackingOrder: [5, 1, 2], focusedID: nil)
        #expect(mru.ids == [1, 2, 5])
    }

    @Test func bumpUnknownIsNoOp() {
        let mru = WindowMRU().updated(windowIDs: [1, 2], stackingOrder: [1, 2], focusedID: nil)
        #expect(mru.bumped(9).ids == [1, 2])
        #expect(mru.bumped(2).ids == [2, 1])
    }
}
