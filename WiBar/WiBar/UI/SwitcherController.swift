import AppKit
import Observation
import SwiftUI

/// What the switcher overlay renders; the controller mutates it per key.
@Observable @MainActor
final class SwitcherModel {
    var selection = SwitcherSelection(entries: [], focusedID: nil, reverse: false)
    var columns = 1
}

/// Runs one switcher session per shortcut press: builds the MRU-ordered list
/// on `.begin`, shows the overlay only if the modifier is still held after a
/// short delay (a quick tap just flips windows), and focuses the selection
/// on `.commit`.
@MainActor
final class SwitcherController {
    /// A tap-and-release faster than this switches without showing the overlay.
    private static let showDelay: TimeInterval = 0.15

    private let tracker: WindowTracker
    private let model = SwitcherModel()
    private var panel: SwitcherPanel?
    private var showTimer: Timer?
    private var session: (screen: NSScreen?, scope: SwitcherScope)?

    /// Called after a mouse pick ends the session, so the event tap stops
    /// treating the still-held modifier as an open session.
    var onMouseCommit: (() -> Void)?

    init(tracker: WindowTracker) {
        self.tracker = tracker
    }

    /// Whether a press right now would list anything; the event tap passes
    /// the shortcut through to the system when it wouldn't.
    var hasEntries: Bool {
        !currentEntries(screen: Self.mouseScreen, scope: Self.storedScope).isEmpty
    }

    func handle(_ action: SwitcherAction) {
        switch action {
        case .begin(let reverse): begin(reverse: reverse)
        case .move(let move):
            guard session != nil else { return }
            model.selection.move(move, columns: model.columns)
        case .commit: commit()
        case .cancel: end()
        case .recorded, .recordingCancelled: break
        }
    }

    private func begin(reverse: Bool) {
        end()
        let screen = Self.mouseScreen
        let scope = Self.storedScope
        session = (screen, scope)
        model.selection = SwitcherSelection(entries: currentEntries(screen: screen, scope: scope),
                                            focusedID: tracker.focusedWindowID, reverse: reverse)
        model.columns = columns(on: screen)
        showTimer = Timer.scheduledTimer(withTimeInterval: Self.showDelay, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.showPanel() }
        }
        observeTracker()
    }

    private func commit() {
        guard session != nil else { return }
        let window = model.selection.selectedWindow
        end()
        guard let window else { return }
        WindowActions.focus(window)
        tracker.noteFocused(window.id)
    }

    private func pick(_ id: UInt32) {
        guard session != nil else { return }
        model.selection.select(id)
        commit()
        onMouseCommit?()
    }

    private func end() {
        showTimer?.invalidate()
        showTimer = nil
        session = nil
        panel?.orderOut(nil)
        panel = nil
    }

    // MARK: - Tracker updates mid-session

    private func observeTracker() {
        withObservationTracking {
            _ = tracker.windows
        } onChange: { [weak self] in
            guard let self else { return }
            Task { @MainActor in self.trackerChanged() }
        }
    }

    private func trackerChanged() {
        guard let session else { return }
        model.selection.replaceEntries(currentEntries(screen: session.screen, scope: session.scope))
        model.columns = columns(on: session.screen)
        if panel != nil { layoutPanel() }
        observeTracker()
    }

    // MARK: - Panel

    private func showPanel() {
        showTimer = nil
        guard session != nil else { return }
        let panel = SwitcherPanel(frame: .zero)
        let hosting = NSHostingView(rootView: SwitcherView(model: model, onPick: { [weak self] in self?.pick($0) }))
        // Never let SwiftUI drive the panel's size; see the macOS 26 note in CLAUDE.md.
        hosting.sizingOptions = []
        panel.contentView = hosting
        self.panel = panel
        layoutPanel()
        panel.orderFrontRegardless()
    }

    /// Size the panel to the grid and center it on the session's screen.
    private func layoutPanel() {
        guard let panel, let session else { return }
        let count = model.selection.entries.count
        guard count > 0 else {
            panel.orderOut(nil)
            return
        }
        let visible = (session.screen ?? NSScreen.main)?.visibleFrame ?? .zero
        let columns = CGFloat(model.columns)
        let rows = CGFloat((count + model.columns - 1) / model.columns)
        let width = columns * SwitcherGrid.tileWidth + (columns - 1) * SwitcherGrid.spacing
            + 2 * SwitcherGrid.padding
        let height = min(rows * SwitcherGrid.tileHeight + (rows - 1) * SwitcherGrid.spacing
                         + 2 * SwitcherGrid.padding, visible.height * 0.8)
        panel.setFrame(NSRect(x: visible.midX - width / 2, y: visible.midY - height / 2,
                              width: width, height: height), display: true)
    }

    // MARK: - Helpers

    private func currentEntries(screen: NSScreen?, scope: SwitcherScope) -> [TrackedWindow] {
        SwitcherSelection.entries(windows: tracker.windows, mru: tracker.mru.ids, scope: scope,
                                  screenID: screen?.displayID,
                                  activePID: NSWorkspace.shared.frontmostApplication?.processIdentifier)
    }

    private func columns(on screen: NSScreen?) -> Int {
        let width = (screen ?? NSScreen.main)?.visibleFrame.width ?? 0
        return SwitcherGrid.columns(count: model.selection.entries.count, availableWidth: width * 0.9)
    }

    private static var storedScope: SwitcherScope {
        .stored(rawValue: UserDefaults.standard.integer(forKey: SwitcherScope.storageKey))
    }

    /// The display under the mouse pointer: where the overlay appears, and the
    /// display "Current display" scope lists.
    private static var mouseScreen: NSScreen? {
        let location = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(location, $0.frame, false) } ?? NSScreen.main
    }
}
