import Foundation
import CoreGraphics

/// Pure functions turning a WindowSnapshot into the bar's window list.
/// No AppKit, no AX — fully unit-testable.
enum WindowMerge {
    static let minWindowSide: CGFloat = 50

    /// AX subroles that mark a real, taskbar-worthy window. Anything else
    /// (AXUnknown, AXFloatingWindow, …) is a transient popup — e.g. Chrome's
    /// tab hover preview card is a layer-0 CG window with subrole AXUnknown.
    /// A nil subrole (no AX match, or the read failed) never drops a window.
    static let standardSubroles: Set<String> = ["AXStandardWindow", "AXDialog"]

    private static func isPopup(_ ax: AXWindowInfo?) -> Bool {
        guard let subrole = ax?.subrole else { return false }
        return !standardSubroles.contains(subrole)
    }

    /// Geometry fallback for fullscreen detection: a frame matching the
    /// screen's full frame (not just its visible frame) belongs to a
    /// borderless player or game covering the whole display.
    private static func coversWholeScreen(_ frame: CGRect, screenID: UInt32,
                                          screens: [ScreenInfo]) -> Bool {
        guard let screen = screens.first(where: { $0.id == screenID }) else { return false }
        return frame.approximatelyEquals(screen.frame)
    }

    /// Screen containing the window's top-left corner (Cocoa `minX, maxY`).
    /// The top edge counts as inside, so a window flush with a display's top
    /// still belongs to it. When the corner is on no display (a window pushed
    /// partly offscreen), falls back to the screen holding the largest share
    /// of `frame`; nil if it overlaps none.
    static func screenID(for frame: CGRect, screens: [ScreenInfo]) -> UInt32? {
        let corner = CGPoint(x: frame.minX, y: frame.maxY)
        if let hit = screens.first(where: {
            corner.x >= $0.frame.minX && corner.x < $0.frame.maxX
                && corner.y > $0.frame.minY && corner.y <= $0.frame.maxY
        }) {
            return hit.id
        }
        let best = screens.max { $0.frame.intersection(frame).area < $1.frame.intersection(frame).area }
        guard let best, best.frame.intersection(frame).area > 0 else { return nil }
        return best.id
    }

    /// Screen for a visible window. A window with history changes screens only
    /// once its frame has settled — stayed put since the last refresh — and
    /// never while AX already reports it minimized. Both rules exist because
    /// frames in flight lie about where a window lives: the minimize genie
    /// drags the frame across to the Dock's display before the window drops
    /// out of the CG list, which would strand the tab on the wrong bar, and a
    /// drag between displays would otherwise flicker the tab mid-gesture.
    /// A window whose remembered screen is gone is re-attributed at once.
    private static func attributedScreen(frame: CGRect, previous: TrackedWindow?,
                                         minimizing: Bool, screens: [ScreenInfo]) -> UInt32 {
        let byFrame = screenID(for: frame, screens: screens)
        guard let previous, screens.contains(where: { $0.id == previous.screenID }) else {
            return byFrame ?? previous?.screenID ?? screens.first?.id ?? 0
        }
        let settled = !minimizing && previous.frame.approximatelyEquals(frame)
        return (settled ? byFrame : nil) ?? previous.screenID
    }

    /// True when some visible window's frame has crossed to another display but
    /// its tab has not followed yet, because `attributedScreen` is waiting for
    /// the frame to settle. The caller refreshes again shortly: the gesture may
    /// produce no further system event, and the tab should not wait for the
    /// fallback timer.
    static func hasDeferredScreenChange(_ windows: [TrackedWindow], screens: [ScreenInfo]) -> Bool {
        windows.contains { window in
            guard !window.isMinimized,
                  let byFrame = screenID(for: window.frame, screens: screens) else { return false }
            return byFrame != window.screenID
        }
    }

    static func merge(snapshot: WindowSnapshot, previous: [TrackedWindow]) -> [TrackedWindow] {
        let prevByID = Dictionary(previous.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let axByID = Dictionary(snapshot.axWindows.compactMap { ax in ax.windowID.map { ($0, ax) } },
                                uniquingKeysWith: { a, _ in a })

        var result: [TrackedWindow] = []
        for cg in snapshot.cgWindows {
            guard cg.layer == 0,
                  cg.frame.width >= minWindowSide, cg.frame.height >= minWindowSide,
                  let app = snapshot.apps[cg.pid] else { continue }
            let ax = axByID[cg.windowID] ?? snapshot.axWindows.first {
                $0.windowID == nil && $0.pid == cg.pid && $0.frame.approximatelyEquals(cg.frame)
            }
            if isPopup(ax) { continue }
            let prev = prevByID[cg.windowID]
            let screenID = attributedScreen(frame: cg.frame, previous: prev,
                                            minimizing: ax?.isMinimized ?? false,
                                            screens: snapshot.screens)
            result.append(TrackedWindow(
                id: cg.windowID,
                pid: cg.pid,
                bundleID: app.bundleID,
                appName: app.name,
                title: ax?.title.nonEmpty ?? prev?.title ?? app.name,
                frame: cg.frame,
                screenID: screenID,
                isMinimized: false,
                // A window on its way into the Dock is still listed and still
                // the app's focused window, but it no longer has focus.
                isFocused: cg.windowID == snapshot.focusedWindowID && !(ax?.isMinimized ?? false),
                badge: app.bundleID.flatMap { snapshot.badges[$0] },
                isFullScreen: (ax?.isFullScreen ?? false)
                    || coversWholeScreen(cg.frame, screenID: screenID, screens: snapshot.screens)))
        }

        // Second pass: windows invisible to the CG on-screen list — minimized
        // ones, plus every window of a hidden app (⌘H or launched hidden in
        // the background). Both are shown minimized-style: not on screen,
        // click to bring back.
        var handled = Set(result.map(\.id))
        let liveScreenIDs = Set(snapshot.screens.map(\.id))
        for ax in snapshot.axWindows {
            guard let app = snapshot.apps[ax.pid],
                  ax.isMinimized || app.isHidden,
                  !isPopup(ax),
                  let id = ax.windowID, !handled.contains(id) else { continue }
            handled.insert(id)
            let prev = prevByID[id]
            // The AX frame is the restore target. A window that was on screen
            // one refresh ago stays where CG last placed it (it cannot change
            // displays while being minimized), and an already-minimized one
            // moves only when that frame actually changes ("Move to display").
            // An unreadable (.null) or offscreen frame never moves a tab.
            // A remembered screen counts only while that display is still
            // attached: otherwise unplugging a display would strand the tab
            // on a screen no bar filters for, hiding it everywhere.
            let frameMoved = prev.map { $0.isMinimized && !ax.frame.approximatelyEquals($0.frame) } ?? true
            let byFrame = screenID(for: ax.frame, screens: snapshot.screens)
            let remembered = prev.map(\.screenID).flatMap { liveScreenIDs.contains($0) ? $0 : nil }
            result.append(TrackedWindow(
                id: id,
                pid: ax.pid,
                bundleID: app.bundleID,
                appName: app.name,
                title: ax.title.nonEmpty ?? prev?.title ?? app.name,
                frame: ax.frame.isNull ? (prev?.frame ?? ax.frame) : ax.frame,
                screenID: (frameMoved ? byFrame : nil)
                    ?? remembered
                    ?? byFrame
                    ?? result.first { $0.pid == ax.pid && !$0.isMinimized }?.screenID
                    ?? snapshot.screens.first?.id ?? 0,
                isMinimized: true,
                isFocused: false,
                badge: app.bundleID.flatMap { snapshot.badges[$0] }))
        }

        // Third pass: an app whose AX tree went unread this time (typically
        // parked after timing out mid-minimize-animation) keeps the windows we
        // knew. One that just left the CG list is most likely being minimized;
        // either way it is off screen now, so it is shown minimized-style.
        for prev in previous {
            guard snapshot.staleAXPIDs.contains(prev.pid),
                  let app = snapshot.apps[prev.pid],
                  !handled.contains(prev.id) else { continue }
            handled.insert(prev.id)
            var kept = prev
            kept.isMinimized = true
            kept.isFocused = false
            kept.isFullScreen = false
            kept.badge = app.bundleID.flatMap { snapshot.badges[$0] }
            if !liveScreenIDs.contains(prev.screenID) {
                kept.screenID = screenID(for: prev.frame, screens: snapshot.screens)
                    ?? snapshot.screens.first?.id ?? 0
            }
            result.append(kept)
        }
        return reorder(result, previous: previous)
    }

    /// Same-screen survivors keep their previous relative order; everything else appends.
    static func reorder(_ current: [TrackedWindow], previous: [TrackedWindow]) -> [TrackedWindow] {
        let currentByID = Dictionary(current.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        var ordered: [TrackedWindow] = []
        var placed = Set<UInt32>()
        for prev in previous {
            guard let cur = currentByID[prev.id], cur.screenID == prev.screenID else { continue }
            ordered.append(cur)
            placed.insert(cur.id)
        }
        ordered.append(contentsOf: current.filter { !placed.contains($0.id) })
        return ordered
    }

    /// Returns `windows` with window `id` moved to per-screen position `index`
    /// among the windows on `screenID` (clamped). Windows on other screens keep
    /// their exact positions in the array. Unknown id on that screen → input unchanged.
    static func moving(_ id: UInt32, toIndex index: Int, on screenID: UInt32,
                       in windows: [TrackedWindow]) -> [TrackedWindow] {
        var onScreen = windows.filter { $0.screenID == screenID }
        guard let from = onScreen.firstIndex(where: { $0.id == id }) else { return windows }
        let item = onScreen.remove(at: from)
        onScreen.insert(item, at: max(0, min(index, onScreen.count)))
        var slot = onScreen.makeIterator()
        return windows.map { $0.screenID == screenID ? slot.next()! : $0 }
    }

    /// Reorders one screen's windows to match `ids`; windows absent from
    /// `ids` keep their relative order behind the listed ones, unknown ids
    /// are ignored, and other screens keep their exact array slots.
    static func reordering(_ ids: [UInt32], on screenID: UInt32,
                           in windows: [TrackedWindow]) -> [TrackedWindow] {
        let rank = Dictionary(ids.enumerated().map { ($1, $0) }) { first, _ in first }
        let sorted = windows.filter { $0.screenID == screenID }
            .enumerated()
            .sorted { a, b in
                switch (rank[a.element.id], rank[b.element.id]) {
                case let (x?, y?): return x < y
                case (_?, nil): return true
                case (nil, _?): return false
                case (nil, nil): return a.offset < b.offset
                }
            }
            .map(\.element)
        var slot = sorted.makeIterator()
        return windows.map { $0.screenID == screenID ? slot.next()! : $0 }
    }

    /// Returns `windows` with each screen's windows grouped by app: apps keep
    /// their first-appearance order, each app's windows are pulled together
    /// behind its first window, and windows of the same app keep their
    /// relative order. Windows on other screens keep their exact array slots.
    /// App identity is the bundle ID, falling back to the pid when nil.
    static func groupedByApp(_ windows: [TrackedWindow]) -> [TrackedWindow] {
        var perScreen: [UInt32: [TrackedWindow]] = [:]
        for window in windows {
            perScreen[window.screenID, default: []].append(window)
        }
        var slots = perScreen.mapValues { groupOneScreen($0).makeIterator() }
        return windows.map { slots[$0.screenID]!.next()! }
    }

    private static func groupOneScreen(_ windows: [TrackedWindow]) -> [TrackedWindow] {
        var appOrder: [String] = []
        var groups: [String: [TrackedWindow]] = [:]
        for window in windows {
            let key = window.bundleID ?? "pid:\(window.pid)"
            if groups[key] == nil { appOrder.append(key) }
            groups[key, default: []].append(window)
        }
        return appOrder.flatMap { groups[$0]! }
    }
}
