import AppKit
import SwiftUI

/// Owns the single window-tab right-click menu (one open app-wide): a fresh
/// panel per open, floating above the bar under the cursor, dismissed by any
/// click outside it or by choosing an action.
@MainActor
final class TabMenuController {
    static let shared = TabMenuController()

    /// Where the menu hangs: the click's x, the bar's top edge and the
    /// display's limits, all in Cocoa screen coordinates.
    struct Anchor {
        var cursorX: CGFloat
        var barTop: CGFloat
        var screenFrame: NSRect
        var topLimit: CGFloat
    }

    private var panel: StartMenuPanel?
    private var anchor: Anchor?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var screenObserver: NSObjectProtocol?

    private init() {}

    /// Opens the menu for `window`. `event` is the secondary click on the
    /// tab: its window is the bar panel, which gives the display and the
    /// bar's top edge.
    func show(window: TrackedWindow, pinStore: PinStore, style: BarStyle, event: NSEvent) {
        close()
        guard let bar = event.window, let screen = bar.screen else { return }
        let cursor = bar.convertPoint(toScreen: event.locationInWindow)
        open(window: window, pinStore: pinStore, style: style,
             anchor: Anchor(cursorX: cursor.x, barTop: bar.frame.maxY,
                            screenFrame: screen.frame, topLimit: screen.visibleFrame.maxY))
    }

    /// The open menu's frame; nil while closed.
    var menuFrame: NSRect? { panel?.frame }

    func open(window: TrackedWindow, pinStore: PinStore, style: BarStyle, anchor: Anchor) {
        close()
        self.anchor = anchor
        let hosting = NSHostingView(rootView: WindowTabMenuView(
            window: window,
            pinStore: pinStore,
            style: style,
            dismiss: { [weak self] in self?.close() },
            onSizeChange: { [weak self] size in self?.resize(to: size) }))
        // Measure before handing sizing to the controller: with no sizing
        // options the hosting view reports a zero fitting size, and a panel
        // created at 0x0 is later grown downward from its top edge by AppKit,
        // leaving the menu hanging over the bar.
        let size = hosting.fittingSize
        // The controller drives the frame from here on; SwiftUI must never
        // size the window (macOS 26 constraint-loop guard).
        hosting.sizingOptions = []
        let frame = frame(for: size, anchor: anchor)
        let panel = StartMenuPanel(frame: frame)
        // Set before the content is attached: a size report can arrive
        // during that layout pass and must find the panel.
        self.panel = panel
        panel.contentView = hosting
        panel.setFrame(frame, display: false)
        panel.orderFrontRegardless()
        installMonitors()
    }

    private func resize(to size: CGSize) {
        guard let panel, let anchor, size.width > 0, size.height > 0 else { return }
        let target = frame(for: size, anchor: anchor)
        if target != panel.frame { panel.setFrame(target, display: true) }
    }

    private func frame(for size: CGSize, anchor: Anchor) -> NSRect {
        TabMenuGeometry.frame(size: size, cursorX: anchor.cursorX, barTop: anchor.barTop,
                              screenFrame: anchor.screenFrame, topLimit: anchor.topLimit)
    }

    func close() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        globalMonitor = nil
        localMonitor = nil
        screenObserver = nil
        panel?.close()
        panel = nil
        anchor = nil
    }

    private func installMonitors() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        // A click on the bar (or any other WiBar window) closes the menu and
        // still reaches its target, so right-clicking another tab swaps menus.
        localMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                if let self, self.panel != nil, event.window !== self.panel {
                    self.close()
                }
            }
            return event
        }
        // The bars are rebuilt when displays change; the anchor is gone.
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
    }
}
