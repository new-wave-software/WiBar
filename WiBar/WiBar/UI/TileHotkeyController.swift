import AppKit
import SwiftUI

/// Acts on the tiling keyboard shortcuts: snaps, maximizes, restores or moves
/// the focused window, and shows the slot picker over it. The event tap
/// (owned by AppDelegate) delivers the actions.
@MainActor
final class TileHotkeyController {
    private let tracker: WindowTracker
    private var panel: StartMenuPanel?
    /// The window the open picker tiles, and its keyboard highlight.
    private var pickerWindowID: UInt32?
    private let pickerSelection = TilePickerSelection()
    private var globalMonitor: Any?
    private var localMonitor: Any?

    /// Tells the event tap whether the picker is open, so it hands over Esc,
    /// the arrows and Return.
    var onPickerVisibilityChange: ((Bool) -> Void)?

    init(tracker: WindowTracker) {
        self.tracker = tracker
    }

    func handle(_ action: TileKeyAction) {
        switch action {
        case .dismissPicker: closePicker()
        case .movePicker(let move):
            guard panel != nil else { return }
            pickerSelection.slot = TilePickerNavigation.moved(from: pickerSelection.slot, move,
                                                              sizes: Self.offeredSizes)
        case .confirmPicker:
            let slot = pickerSelection.slot
            let window = tracker.windows.first { $0.id == pickerWindowID }
            closePicker()
            if let slot, let window { TileManager.shared.tile(window, in: slot) }
        case .hotkey(let hotkey): perform(hotkey)
        }
    }

    /// The window the shortcuts act on; nil when nothing WiBar tracks has
    /// focus or the focused window is fullscreen.
    private var focusedWindow: TrackedWindow? {
        let windows = tracker.windows
        let window = windows.first { $0.id == tracker.focusedWindowID } ?? windows.first(where: \.isFocused)
        guard let window, !window.isFullScreen, !window.isMinimized else { return nil }
        return TileManager.shared.settled(window)
    }

    private static var offeredSizes: [TileSize] {
        let defaults = UserDefaults.standard
        return Tiling.offeredSizes(
            quarters: defaults.object(forKey: Tiling.quartersStorageKey) as? Bool ?? Tiling.quartersDefault,
            thirds: defaults.object(forKey: Tiling.thirdsStorageKey) as? Bool ?? Tiling.thirdsDefault)
    }

    private static var screens: [ScreenInfo] {
        NSScreen.screens.compactMap { screen in
            screen.displayID.map {
                ScreenInfo(id: $0, frame: screen.frame, visibleFrame: screen.visibleFrame)
            }
        }
    }

    private func perform(_ action: TileHotkeyAction) {
        let pickerWasOpen = panel != nil
        closePicker()
        guard let window = focusedWindow else { return }
        let manager = TileManager.shared
        switch action {
        case .layouts:
            // The shortcut toggles the picker.
            if !pickerWasOpen { showPicker(for: window) }
        case .displayLeft, .displayRight:
            guard let targetID = TileHotkeyPlanner.neighbor(of: window.screenID, in: Self.screens,
                                                            toRight: action == .displayRight),
                  let target = NSScreen.screens.first(where: { $0.displayID == targetID })
            else { return }
            manager.move(window, to: target)
        case .left, .right, .up, .down:
            switch TileHotkeyPlanner.step(action, slot: manager.slot(for: window),
                                          isMaximized: manager.isMaximized(window)) {
            case .tile(let slot): manager.tile(window, in: slot)
            case .tileAcross(let slot, let toRight):
                manager.tile(window, in: slot,
                             on: TileHotkeyPlanner.cycleTarget(of: window.screenID, in: Self.screens,
                                                               toRight: toRight))
            case .maximize: manager.maximize(window)
            case .restore: manager.restore(window)
            case .minimize: WindowActions.minimize(window)
            case nil: break
            }
        }
    }

    // MARK: - Slot picker

    private func showPicker(for window: TrackedWindow) {
        guard let screen = NSScreen.screens.first(where: { $0.displayID == window.screenID }) else { return }
        let style = BarStyle.stored
        pickerWindowID = window.id
        pickerSelection.slot = TilePickerNavigation.initial(current: TileManager.shared.slot(for: window),
                                                            sizes: Self.offeredSizes)
        let hosting = NSHostingView(rootView: TileSlotPicker(window: window, selection: pickerSelection,
                                                             dismiss: { [weak self] in
            self?.closePicker()
        })
            .padding(6)
            .frame(width: WindowTabMenuView.width)
            .fixedSize(horizontal: false, vertical: true)
            .barSurface(style: style, cornerRadius: style == .liquidGlass ? 14 : 10))
        // Measure first, then take sizing away from SwiftUI (macOS 26
        // constraint-loop guard); see TabMenuController.
        let size = hosting.fittingSize
        hosting.sizingOptions = []
        // Centered on the window, kept on its display.
        let visible = screen.visibleFrame
        let anchor = window.frame.isUsableWindowFrame ? window.frame : visible
        let x = min(max(anchor.midX - size.width / 2, visible.minX), visible.maxX - size.width)
        let y = min(max(anchor.midY - size.height / 2, visible.minY), visible.maxY - size.height)
        let frame = NSRect(x: x.rounded(), y: y.rounded(), width: size.width, height: size.height)
        let panel = StartMenuPanel(frame: frame)
        panel.contentView = hosting
        panel.setFrame(frame, display: false)
        panel.orderFrontRegardless()
        self.panel = panel
        globalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.closePicker() }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                if let self, self.panel != nil, event.window !== self.panel { self.closePicker() }
            }
            return event
        }
        onPickerVisibilityChange?(true)
    }

    func closePicker() {
        guard panel != nil else { return }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
        panel?.close()
        panel = nil
        pickerWindowID = nil
        pickerSelection.slot = nil
        onPickerVisibilityChange?(false)
    }
}
