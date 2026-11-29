import AppKit
import SwiftUI

/// Owns the single start-menu popup (one open menu app-wide): creates a fresh
/// panel per open, anchors it flush above the bar at the screen edge matching
/// the position setting, and dismisses on any click outside the menu.
@MainActor
final class StartMenuController {
    private struct Anchor {
        enum Placement {
            /// Flush above the bar, pinned to a screen edge; grows upward.
            /// `barLift`: how far the bar is raised above the screen's edge.
            case bar(barHeight: CGFloat, barLift: CGFloat, position: StartMenuPosition)
            /// Hangs down from the menu bar, left-aligned with the status icon.
            case menuBar(topY: CGFloat, iconMinX: CGFloat)
        }
        var screenID: UInt32
        var screenFrame: NSRect
        /// Cocoa y of the screen's visible top edge: the menu stops there
        /// rather than sliding under the menu bar.
        var visibleTopY: CGFloat
        var placement: Placement
        var style: BarStyle
    }

    private var panel: StartMenuPanel?
    private var anchor: Anchor?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    /// Set when a click inside a WiBar window closed the menu; the start
    /// button's action fires right after that click and must not re-open.
    private var suppressOpenUntil: TimeInterval = 0

    func toggle(screenID: UInt32, screen: NSScreen, barHeight: CGFloat,
                barLift: CGFloat = 0,
                position: StartMenuPosition, tracker: WindowTracker) {
        toggle(anchor: Anchor(screenID: screenID, screenFrame: screen.frame,
                              visibleTopY: screen.visibleFrame.maxY,
                              placement: .bar(barHeight: barHeight, barLift: barLift,
                                              position: position),
                              style: Self.storedStyle),
               tracker: tracker)
    }

    /// Menu-bar mode: anchor to the screen hosting the status item's window.
    func toggleFromMenuBar(button: NSStatusBarButton, tracker: WindowTracker) {
        guard let window = button.window, let screen = window.screen,
              let screenID = screen.displayID else { return }
        toggle(anchor: Anchor(screenID: screenID, screenFrame: screen.frame,
                              visibleTopY: screen.visibleFrame.maxY,
                              placement: .menuBar(topY: screen.visibleFrame.maxY,
                                                  iconMinX: window.frame.minX),
                              style: Self.storedStyle),
               tracker: tracker)
    }

    /// The bar style at the moment the menu opens; the menu is recreated per
    /// open, so it never needs to track live changes.
    private static var storedStyle: BarStyle { .stored }

    private func toggle(anchor newAnchor: Anchor, tracker: WindowTracker) {
        if let anchor {
            let sameScreen = anchor.screenID == newAnchor.screenID
            close()
            if sameScreen { return }
        }
        guard ProcessInfo.processInfo.systemUptime >= suppressOpenUntil else { return }
        open(anchor: newAnchor, tracker: tracker)
    }

    func close() {
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        globalMonitor = nil
        localMonitor = nil
        panel?.close()
        panel = nil
        anchor = nil
    }

    private func open(anchor: Anchor, tracker: WindowTracker) {
        self.anchor = anchor
        let panel = StartMenuPanel(frame: frame(for: CGSize(width: StartMenuLayout.preferredWidth,
                                                            height: 10),
                                                anchor: anchor))
        let hosting = NSHostingView(rootView: StartMenuView(
            tracker: tracker,
            style: anchor.style,
            maxSize: availableSize(for: anchor),
            dismiss: { [weak self] in self?.close() },
            onSizeChange: { [weak self] size in self?.resize(to: size) }))
        // The controller drives the frame; SwiftUI must never size the window
        // (macOS 26 constraint-loop guard).
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.setFrame(frame(for: hosting.fittingSize, anchor: anchor), display: false)
        panel.orderFrontRegardless()
        self.panel = panel
        installMonitors()
    }

    private func resize(to size: CGSize) {
        guard let panel, let anchor else { return }
        panel.setFrame(frame(for: size, anchor: anchor), display: true)
    }

    /// Cocoa coordinates, bottom-left origin. Both placements clamp to the
    /// display, so a menu taller or wider than the screen is never pushed
    /// where it cannot be reached; the view scrolls the remainder.
    private func frame(for size: CGSize, anchor: Anchor) -> NSRect {
        switch anchor.placement {
        case .bar(let barHeight, let barLift, let position):
            return StartMenuGeometry.frame(size: size, screenFrame: anchor.screenFrame,
                                           barHeight: barHeight, position: position,
                                           style: anchor.style,
                                           topLimit: anchor.visibleTopY, barLift: barLift)
        case .menuBar(let topY, let iconMinX):
            return StartMenuGeometry.menuBarFrame(size: size, screenFrame: anchor.screenFrame,
                                                  topY: topY, iconMinX: iconMinX)
        }
    }

    /// The space the menu has to lay itself out in, handed to the view so its
    /// columns can narrow and its content can scroll.
    private func availableSize(for anchor: Anchor) -> CGSize {
        switch anchor.placement {
        case .bar(let barHeight, let barLift, _):
            let bottomY = anchor.screenFrame.minY + barLift + anchor.style.bottomInset
                + barHeight + anchor.style.startMenuGap
            return StartMenuGeometry.availableSize(
                screenFrame: anchor.screenFrame, bottomY: bottomY,
                topLimit: anchor.visibleTopY, horizontalInset: anchor.style.horizontalInset)
        case .menuBar(let topY, _):
            return StartMenuGeometry.availableSize(
                screenFrame: anchor.screenFrame, bottomY: anchor.screenFrame.minY,
                topLimit: topY, horizontalInset: 0)
        }
    }

    private func installMonitors() {
        globalMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] event in
            MainActor.assumeIsolated {
                if let self, self.panel != nil, event.window !== self.panel {
                    self.suppressOpenUntil = ProcessInfo.processInfo.systemUptime + 0.25
                    self.close()
                }
            }
            return event
        }
    }
}
