import Testing
import CoreGraphics
@testable import WiBar

struct SwitcherSelectionTests {
    static func tracked(_ id: UInt32, screen: UInt32 = 1, pid: pid_t = 100) -> TrackedWindow {
        TrackedWindow(id: id, pid: pid, bundleID: "com.example.alpha", appName: "Alpha",
                      title: "W\(id)", frame: CGRect(x: 10, y: 10, width: 400, height: 300),
                      screenID: screen, isMinimized: false, isFocused: false)
    }

    static func entries(_ ids: [UInt32]) -> [TrackedWindow] { ids.map { tracked($0) } }

    @Test func entriesFollowMRU() {
        let got = SwitcherSelection.entries(windows: Self.entries([1, 2, 3]), mru: [3, 1],
                                            scope: .allDisplays, screenID: 1, activePID: nil)
        #expect(got.map(\.id) == [3, 1, 2])
    }

    @Test func currentDisplayFilters() {
        let windows = [Self.tracked(1, screen: 1), Self.tracked(2, screen: 2), Self.tracked(3, screen: 2)]
        let got = SwitcherSelection.entries(windows: windows, mru: [1, 2, 3],
                                            scope: .currentDisplay, screenID: 2, activePID: nil)
        #expect(got.map(\.id) == [2, 3])
        let all = SwitcherSelection.entries(windows: windows, mru: [1, 2, 3],
                                            scope: .currentDisplay, screenID: nil, activePID: nil)
        #expect(all.map(\.id) == [1, 2, 3])
    }

    @Test func activeAppFiltersToItsWindowsOnAllDisplays() {
        let windows = [Self.tracked(1, screen: 1, pid: 100), Self.tracked(2, screen: 2, pid: 200),
                       Self.tracked(3, screen: 2, pid: 100)]
        let got = SwitcherSelection.entries(windows: windows, mru: [3, 2, 1],
                                            scope: .activeApp, screenID: 1, activePID: 100)
        #expect(got.map(\.id) == [3, 1])
        let none = SwitcherSelection.entries(windows: windows, mru: [3, 2, 1],
                                             scope: .activeApp, screenID: 1, activePID: nil)
        #expect(none.isEmpty)
    }

    @Test func firstPressSelectsPrevious() {
        let sel = SwitcherSelection(entries: Self.entries([3, 1, 2]), focusedID: 3, reverse: false)
        #expect(sel.selectedID == 1)
    }

    @Test func focusedNotFirstSelectsFirst() {
        #expect(SwitcherSelection(entries: Self.entries([3, 1, 2]), focusedID: nil, reverse: false).selectedID == 3)
        #expect(SwitcherSelection(entries: Self.entries([3, 1, 2]), focusedID: 9, reverse: false).selectedID == 3)
    }

    @Test func reverseSelectsLast() {
        let sel = SwitcherSelection(entries: Self.entries([3, 1, 2]), focusedID: 3, reverse: true)
        #expect(sel.selectedID == 2)
    }

    @Test func singleEntrySelectsIt() {
        let sel = SwitcherSelection(entries: Self.entries([7]), focusedID: 7, reverse: false)
        #expect(sel.selectedID == 7)
    }

    @Test func emptyEntriesHaveNoSelection() {
        var sel = SwitcherSelection(entries: [], focusedID: nil, reverse: false)
        #expect(sel.selectedID == nil)
        sel.move(.next, columns: 5)
        #expect(sel.selectedID == nil)
    }

    @Test func nextWraps() {
        var sel = SwitcherSelection(entries: Self.entries([1, 2, 3]), focusedID: nil, reverse: true)
        #expect(sel.selectedID == 3)
        sel.move(.next, columns: 5)
        #expect(sel.selectedID == 1)
    }

    @Test func previousWraps() {
        var sel = SwitcherSelection(entries: Self.entries([1, 2, 3]), focusedID: nil, reverse: false)
        #expect(sel.selectedID == 1)
        sel.move(.previous, columns: 5)
        #expect(sel.selectedID == 3)
    }

    @Test func downOutOfRangeIsNoOp() {
        var sel = SwitcherSelection(entries: Self.entries([1, 2, 3, 4, 5, 6, 7]), focusedID: nil, reverse: false)
        sel.select(4)
        #expect(sel.selectedIndex == 3)
        sel.move(.down, columns: 5)
        #expect(sel.selectedIndex == 3)
        sel.select(2)
        sel.move(.down, columns: 5)
        #expect(sel.selectedIndex == 6)
        sel.move(.up, columns: 5)
        #expect(sel.selectedIndex == 1)
    }

    @Test func selectionSurvivesEntryRemoval() {
        var sel = SwitcherSelection(entries: Self.entries([3, 1, 2]), focusedID: nil, reverse: true)
        #expect(sel.selectedID == 2)
        sel.replaceEntries(Self.entries([3, 1]))
        #expect(sel.selectedID == 1)
        sel.replaceEntries(Self.entries([1, 3]))
        #expect(sel.selectedID == 1)
        sel.replaceEntries([])
        #expect(sel.selectedID == nil)
    }

    @Test func columnsFitWidth() {
        #expect(SwitcherGrid.columns(count: 20, availableWidth: 700) == 5)
        #expect(SwitcherGrid.columns(count: 2, availableWidth: 700) == 2)
        #expect(SwitcherGrid.columns(count: 3, availableWidth: 50) == 1)
    }
}
