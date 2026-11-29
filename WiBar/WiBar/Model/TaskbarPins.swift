import CoreGraphics
import Foundation

/// An app pinned to the taskbar. `bundleID` matches windows to pins;
/// `path` launches the app; `name` labels tooltips and menus.
struct TaskbarPin: Codable, Equatable, Identifiable, Sendable {
    var bundleID: String
    var path: String
    var name: String
    var id: String { bundleID }
}

/// Pure pin-list semantics for the taskbar's pinned region.
enum TaskbarPins {
    /// UserDefaults key holding the JSON-encoded [TaskbarPin].
    static let storageKey = "taskbarPins"

    static func toggling(_ pin: TaskbarPin, in pins: [TaskbarPin]) -> [TaskbarPin] {
        if pins.contains(where: { $0.bundleID == pin.bundleID }) {
            return pins.filter { $0.bundleID != pin.bundleID }
        }
        return pins + [pin]
    }

    static func moving(_ bundleID: String, toIndex index: Int,
                       in pins: [TaskbarPin]) -> [TaskbarPin] {
        guard let from = pins.firstIndex(where: { $0.bundleID == bundleID }) else { return pins }
        var result = pins
        let pin = result.remove(at: from)
        result.insert(pin, at: max(0, min(index, result.count)))
        return result
    }
}

/// One slot on a bar: a window tab, a pinned-app launch button, or the
/// display's group of tiled windows.
enum BarItem: Equatable, Identifiable {
    case window(TrackedWindow)
    case pin(TaskbarPin)
    case tileGroup([TileMember])

    var id: String {
        switch self {
        case .window(let window): return "w\(window.id)"
        case .pin(let pin): return "p\(pin.bundleID)"
        case .tileGroup: return "tiles"
        }
    }

    /// The windows this slot stands for, in display order.
    var windowIDs: [UInt32] {
        switch self {
        case .window(let window): return [window.id]
        case .pin: return []
        case .tileGroup(let members): return members.map(\.id)
        }
    }

    /// Narrowest the slot can be drawn; feeds the overflow fit.
    var minWidth: CGFloat {
        if case .tileGroup = self { return TileGroupMetrics.width }
        return BarOverflow.itemMinWidth
    }

    var window: TrackedWindow? {
        if case .window(let window) = self { return window }
        return nil
    }

    var pin: TaskbarPin? {
        if case .pin(let pin) = self { return pin }
        return nil
    }
}

enum BarItems {
    /// Composes one bar's slots: pinned apps first in pin order — each slot
    /// holding the app's window tabs (tracker order kept) or, on the main
    /// screen only, a launch button when the app has no windows here — then
    /// every unpinned window in tracker order.
    static func compose(windows: [TrackedWindow], pins: [TaskbarPin],
                        isMainScreen: Bool) -> [BarItem] {
        var items: [BarItem] = []
        var pinnedIDs = Set<String>()
        for pin in pins {
            pinnedIDs.insert(pin.bundleID)
            let owned = windows.filter { $0.bundleID == pin.bundleID }
            if owned.isEmpty {
                if isMainScreen { items.append(.pin(pin)) }
            } else {
                items.append(contentsOf: owned.map(BarItem.window))
            }
        }
        items.append(contentsOf: windows
            .filter { window in window.bundleID.map { !pinnedIDs.contains($0) } ?? true }
            .map(BarItem.window))
        return items
    }

    /// `compose`, with the display's tiled windows (`tiles`: window ID → slot)
    /// pulled out of their own tabs into one group item once there are two or
    /// more. Members sit in reading order of their slots. The group lives
    /// among the free tabs, where the first tiled window's tab would be, so
    /// dragging it reorders like any other tab. A lone tiled window keeps its
    /// ordinary tab.
    static func compose(windows: [TrackedWindow], pins: [TaskbarPin],
                        isMainScreen: Bool, tiles: [UInt32: TileSlot]) -> [BarItem] {
        let members = windows
            .compactMap { window in tiles[window.id].map { TileMember(window: window, slot: $0) } }
        guard members.count > 1 else {
            return compose(windows: windows, pins: pins, isMainScreen: isMainScreen)
        }
        let pinnedIDs = Set(pins.map(\.bundleID))
        func isFree(_ window: TrackedWindow) -> Bool {
            tiles[window.id] == nil && (window.bundleID.map { !pinnedIDs.contains($0) } ?? true)
        }
        let rest = windows.filter { tiles[$0.id] == nil }
        var items = compose(windows: rest, pins: pins, isMainScreen: isMainScreen)
        let freeCount = rest.count(where: isFree)
        let firstMember = windows.firstIndex { tiles[$0.id] != nil } ?? 0
        let freeBefore = windows[..<firstMember].count(where: isFree)
        let sorted = members.sorted { a, b in
            a.slot == b.slot ? a.id < b.id : TileSlot.readingOrder(a.slot, b.slot)
        }
        items.insert(.tileGroup(sorted), at: items.count - freeCount + freeBefore)
        return items
    }
}
