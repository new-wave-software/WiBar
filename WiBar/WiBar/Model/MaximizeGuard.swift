import CoreGraphics
import Foundation

/// Detects maximized windows that cover a visible bar and computes the
/// corrected frame that pulls their bottom edge up to the bar's top edge.
/// Pure logic in Cocoa coordinates; MaximizeEnforcer applies results via AX.
enum MaximizeGuard {
    /// UserDefaults key; unset (false) = enforcement on, following the
    /// "unset storage decodes to the default" convention.
    static let disabledStorageKey = "maximizeGuardDisabled"

    /// How far each edge may sit from the screen's visibleFrame while the
    /// window still counts as maximized.
    static let tolerance: CGFloat = 5

    struct Correction: Equatable {
        var window: TrackedWindow
        var frame: CGRect
    }

    /// `barTops` maps screenID → Cocoa y of the bar's top edge, and contains
    /// only screens whose bar is permanently visible (auto-hide screens are
    /// absent, so their windows are never corrected).
    ///
    /// `applied` maps windowID → the corrected frame WiBar last put that window
    /// in. Such a window is no longer flush with `visibleFrame`, so edge
    /// matching alone would never look at it again and a later bar-height or
    /// style change could not update it. Recognizing the frame we ourselves
    /// applied keeps the window pinned to the bar's top edge in both
    /// directions: a taller bar shrinks it further, a shorter one hands the
    /// space back. A window the user has since moved or resized matches
    /// neither rule and is left alone.
    static func corrections(windows: [TrackedWindow],
                            screens: [ScreenInfo],
                            barTops: [UInt32: CGFloat],
                            applied: [UInt32: CGRect] = [:]) -> [Correction] {
        windows.compactMap { window in
            guard !window.isMinimized,
                  let barTop = barTops[window.screenID],
                  let screen = screens.first(where: { $0.id == window.screenID })
            else { return nil }
            let stillOurs = applied[window.id].map { window.frame.approximatelyEquals($0) } ?? false
            guard isMaximized(window.frame, on: screen.visibleFrame) || stillOurs else { return nil }
            // Never below the visible frame's own bottom edge: a bar shorter
            // than the Dock must not grow a window down over the Dock.
            let bottom = max(barTop, screen.visibleFrame.minY)
            let corrected = CGRect(x: window.frame.minX, y: bottom,
                                   width: window.frame.width,
                                   height: window.frame.maxY - bottom)
            guard corrected.height > 0, !window.frame.approximatelyEquals(corrected) else { return nil }
            return Correction(window: window, frame: corrected)
        }
    }

    /// How many times one correction is sent before WiBar stops fighting an
    /// app that snaps its size back.
    static let maxAttempts = 3
    /// Minimum gap between two sends of the same correction. A zoom animation
    /// that finishes after our write undoes it once; a retry after the
    /// animation lands, whereas an immediate one would be undone again.
    static let retryInterval: TimeInterval = 1

    /// One correction already sent to a window.
    struct Sent: Equatable {
        var frame: CGRect
        var attempts: Int
        var lastSent: TimeInterval
    }

    /// Bounded-retry guard for apps that snap their size back or refuse the
    /// write. `ledger` maps windowID → the correction already sent. Entries
    /// clear when the window vanished, adopted the sent frame, or no longer
    /// needs a correction (the user restored it), so a deliberate later
    /// re-maximize is corrected again even after the guard gave up. A
    /// correction identical to a live entry is resent only after
    /// `retryInterval` and at most `maxAttempts` times in all.
    static func filter(_ corrections: [Correction],
                       windows: [TrackedWindow],
                       ledger: [UInt32: Sent],
                       now: TimeInterval) -> (send: [Correction], ledger: [UInt32: Sent]) {
        let byID = Dictionary(windows.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let pending = Set(corrections.map(\.window.id))
        var kept = ledger.filter { id, sent in
            guard pending.contains(id), let window = byID[id] else { return false }
            return !window.frame.approximatelyEquals(sent.frame)
        }
        var send: [Correction] = []
        for correction in corrections {
            var entry = Sent(frame: correction.frame, attempts: 0, lastSent: now)
            if let previous = kept[correction.window.id], previous.frame == correction.frame {
                guard previous.attempts < maxAttempts,
                      now - previous.lastSent >= retryInterval else { continue }
                entry.attempts = previous.attempts
            }
            entry.attempts += 1
            kept[correction.window.id] = entry
            send.append(correction)
        }
        return (send, kept)
    }

    /// Hands back the attempt of a send that never reached the window (app
    /// still launching, parked by AXCooldowns, or not yet listing the
    /// window). Only writes the app actually saw count toward `maxAttempts`;
    /// otherwise a window maximized at launch would exhaust the budget before
    /// the app could answer and stay over the bar for good. `lastSent` is
    /// kept, so the retry still waits `retryInterval`.
    static func unreached(_ windowID: UInt32, ledger: [UInt32: Sent]) -> [UInt32: Sent] {
        var ledger = ledger
        if let attempts = ledger[windowID]?.attempts {
            ledger[windowID]?.attempts = max(0, attempts - 1)
        }
        return ledger
    }

    /// Edge-wise comparison, NOT CGRect.approximatelyEquals: that helper
    /// compares width/height, so a window inset `tolerance - 1` pt per side
    /// (size off by twice that) would wrongly fail.
    private static func isMaximized(_ frame: CGRect, on visible: CGRect) -> Bool {
        abs(frame.minX - visible.minX) <= tolerance
            && abs(frame.maxX - visible.maxX) <= tolerance
            && abs(frame.minY - visible.minY) <= tolerance
            && abs(frame.maxY - visible.maxY) <= tolerance
    }
}
