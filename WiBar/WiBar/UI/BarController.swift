import AppKit
import SwiftUI

/// Owns the bar panels: one per attached screen, or two where the bar is
/// split around the Dock. Call rebuild() at startup and whenever screen
/// parameters change; in Dock mode the height tracks the Dock's height (Dock
/// resizes fire a screen-parameters change).
@MainActor
final class BarController: NSObject {
    static let defaultHeight: CGFloat = 40

    private let tracker: WindowTracker
    private let startMenu = StartMenuController()
    private let pinStore = PinStore()
    private var panels: [BarPanel] = []
    private var statusItem: NSStatusItem?
    private var defaultsObserver: (any NSObjectProtocol)?
    private var lastSignature: Signature
    /// The Dock's icon strip (Cocoa coordinates) the current panels were laid
    /// out around; only kept while the layout wraps the bar around the Dock.
    private var dockFrame: CGRect?

    /// Every stored setting that changes the panels' geometry or level.
    private struct Signature: Equatable {
        var primary: CGFloat
        var secondary: CGFloat
        var autoHideRaw: Int
        var styleRaw: Int
        var dockLayoutRaw: Int
    }

    /// Bar top edge (Cocoa y) per screen whose bar never auto-hides;
    /// consumed by MaximizeEnforcer. Empty while torn down. A screen whose
    /// bar is suppressed for a fullscreen window is absent too, so the
    /// enforcer never pushes that window off a bar that is not there.
    var barTops: [UInt32: CGFloat] {
        revealedBarTops.filter { !fullScreenScreens.contains($0.key) }
    }
    /// The same edges regardless of fullscreen suppression: tiles are laid
    /// out above a bar that is only hidden while another desktop's
    /// fullscreen window is showing.
    var permanentBarTops: [UInt32: CGFloat] { revealedBarTops }
    private var revealedBarTops: [UInt32: CGFloat] = [:]
    private var fullScreenScreens: Set<UInt32> = []

    /// True while setting changes (size, style, auto-hide, Start-menu mode)
    /// still reach this controller.
    var isObservingSettings: Bool { defaultsObserver != nil }

    init(tracker: WindowTracker) {
        self.tracker = tracker
        self.lastSignature = Self.currentSignature
        super.init()
        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.reconcileStatusItem()
                guard Self.currentSignature != self.lastSignature else { return }
                self.lastSignature = Self.currentSignature
                self.rebuild()
            }
        }
        reconcileStatusItem()
    }

    /// Primary display uses the picked scale; other displays drop to the
    /// compact height when the "Compact on other displays" toggle is on.
    private static var currentHeights: (primary: CGFloat, secondary: CGFloat) {
        let screens = NSScreen.screens.map { (frame: $0.frame, visibleFrame: $0.visibleFrame) }
        let scale = BarScale(rawValue: UserDefaults.standard.integer(forKey: BarScale.storageKey)) ?? .default
        let primary = scale.height(base: defaultHeight, dockHeight: DockMetrics.dockHeight(screens: screens).map(Double.init))
        let compactOnSecondary = UserDefaults.standard.object(forKey: BarScale.compactOnSecondaryStorageKey) as? Bool
            ?? BarScale.compactOnSecondaryDefault
        let secondary = compactOnSecondary
            ? BarScale.compact.height(base: defaultHeight, dockHeight: nil)
            : primary
        return (primary, secondary)
    }

    private static var storedDockLayout: DockLayout {
        DockLayout.resolve(storedRaw: UserDefaults.standard.object(forKey: DockLayout.storageKey) as? Int)
    }

    private static var currentSignature: Signature {
        let heights = currentHeights
        return Signature(primary: heights.primary, secondary: heights.secondary,
                         autoHideRaw: UserDefaults.standard.integer(forKey: BarAutoHide.storageKey),
                         styleRaw: BarStyle.stored.rawValue,
                         dockLayoutRaw: storedDockLayout.rawValue)
    }

    func rebuild() {
        // A failed read (the Dock is restarting) keeps the last known strip
        // rather than collapsing the wings for a moment.
        rebuild(dockFrame: Self.storedDockLayout == .around
                ? DockFrameSource.frame() ?? dockFrame : nil)
    }

    /// Re-lays the bars when the Dock's icon strip moved or resized (an app
    /// launched or quit, the icon size changed). Called after each refresh;
    /// does nothing unless the bar is wrapped around the Dock.
    func syncDockFrame() {
        guard Self.storedDockLayout == .around, let frame = DockFrameSource.frame() else { return }
        if let dockFrame, dockFrame.approximatelyEquals(frame) { return }
        rebuild(dockFrame: frame)
    }

    private func rebuild(dockFrame newDockFrame: CGRect?) {
        closePanels()
        dockFrame = newDockFrame
        let heights = Self.currentHeights
        let autoHide = BarAutoHide(rawValue: UserDefaults.standard.integer(forKey: BarAutoHide.storageKey)) ?? .off
        let style = BarStyle.stored
        let dockLayout = Self.storedDockLayout
        let primaryScreen = NSScreen.screens.first
        for screen in NSScreen.screens {
            guard let screenID = screen.displayID else { continue }
            let isPrimary = screen == primaryScreen
            let height = isPrimary ? heights.primary : heights.secondary
            let hides = autoHide.hides(isPrimary: isPrimary)
            let placement = dockLayout.placement(screenFrame: screen.frame,
                                                 visibleFrame: screen.visibleFrame,
                                                 dockFrame: dockFrame, style: style)
            let frames = placement.revealedFrames(screenFrame: screen.frame,
                                                  height: height, style: style)
            let isSplit = frames.count == 2
            let segments: [BarSegment] = isSplit
                ? [.leading(width: frames[0].width, trailingWidth: frames[1].width),
                   .trailing(width: frames[1].width, leadingWidth: frames[0].width)]
                : [.whole]
            // Wings are as tall as the Dock: enough for rows of tabs, and
            // rounded like the Dock rather than like the regular bar.
            let barTop = frames[0].maxY
            let bottomInset = isSplit ? frames[0].minY - screen.frame.minY : style.bottomInset
            let rows = isSplit ? BarRows.count(height: frames[0].height) : 1
            let cornerRadius = isSplit
                ? DockLayout.wingCornerRadius(height: frames[0].height, style: style)
                : style.barCornerRadius(height: frames[0].height)
            if !hides {
                revealedBarTops[screenID] = frames.map(\.maxY).max()
            }
            var screenPanels: [BarPanel] = []
            for (frame, segment) in zip(frames, segments) {
                let panel = BarPanel(
                    screenID: screenID, revealedFrame: frame,
                    hiddenFrame: BarAutoHide.hiddenFrame(for: frame, style: style,
                                                         lifted: placement.lift > 0,
                                                         bottomInset: bottomInset),
                    belowDock: dockLayout.barIsBelowDock)
                let hosting = NSHostingView(rootView: BarView(
                    tracker: tracker, pinStore: pinStore, screenID: screenID,
                    isMainScreen: isPrimary, style: style, segment: segment,
                    rows: rows, cornerRadius: cornerRadius,
                    toggleStartMenu: { [tracker, startMenu] in
                        guard let screen = NSScreen.screens
                            .first(where: { $0.displayID == screenID }) else { return }
                        let position = StartMenuPosition(
                            rawValue: UserDefaults.standard.integer(forKey: StartMenuPosition.storageKey))
                            ?? .off
                        // The bar's real extent above its inset: a wing's
                        // height is the Dock's, not `height`.
                        startMenu.toggle(screenID: screenID, screen: screen,
                                         barHeight: barTop - screen.frame.minY
                                             - placement.lift - style.bottomInset,
                                         barLift: placement.lift,
                                         position: position, tracker: tracker)
                    }))
                // The panel is fixed-size; SwiftUI must never drive window sizing.
                hosting.sizingOptions = []
                panel.setBarContent(hosting)
                if hides {
                    panel.enableAutoHide()
                }
                panel.orderFrontRegardless()
                panel.setSuppressed(fullScreenScreens.contains(screenID))
                screenPanels.append(panel)
            }
            if screenPanels.count == 2 {
                screenPanels[0].partner = screenPanels[1]
                screenPanels[1].partner = screenPanels[0]
            }
            panels.append(contentsOf: screenPanels)
        }
        reconcileStatusItem()
    }

    /// Hides the bar on every display in `screenIDs` (one showing a
    /// fullscreen window) and restores the others. Called after each refresh.
    func setFullScreenScreens(_ screenIDs: Set<UInt32>) {
        guard screenIDs != fullScreenScreens else { return }
        fullScreenScreens = screenIDs
        for panel in panels {
            panel.setSuppressed(screenIDs.contains(panel.screenID))
        }
    }

    /// Creates or removes the menu-bar icon to match the mode setting.
    private func reconcileStatusItem() {
        let mode = StartMenuMode.resolve(
            storedRaw: UserDefaults.standard.integer(forKey: StartMenuMode.storageKey),
            legacyPositionRaw: UserDefaults.standard.integer(forKey: StartMenuPosition.storageKey))
        if mode == .menuBar, statusItem == nil {
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            let image = NSImage(named: "MenuBarIcon")
            image?.accessibilityDescription = L10n.string(.startMenuTooltip, AppLanguage.current)
            item.button?.image = image
            item.button?.target = self
            item.button?.action = #selector(statusItemClicked(_:))
            statusItem = item
        } else if mode != .menuBar {
            removeStatusItem()
        }
    }

    private func removeStatusItem() {
        guard let statusItem else { return }
        NSStatusBar.system.removeStatusItem(statusItem)
        self.statusItem = nil
        startMenu.close()
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        startMenu.toggleFromMenuBar(button: sender, tracker: tracker)
    }

    /// Closes the bars and the Start menu ahead of a rebuild. The settings
    /// observer and the status item stay: `rebuild()` runs at startup and on
    /// every size/style/auto-hide change, and the controller must keep
    /// hearing about the next change.
    private func closePanels() {
        revealedBarTops = [:]
        panels.forEach { $0.close() }
        panels.removeAll()
        // Unconditional: in taskbar-button mode there is no status item for
        // `removeStatusItem` to close the popup through.
        startMenu.close()
    }

    /// Drops every piece of UI this controller owns, the settings observer
    /// included. Called when Accessibility is revoked; the controller is
    /// discarded afterwards and never rebuilt.
    func teardown() {
        closePanels()
        removeStatusItem()
        if let defaultsObserver {
            NotificationCenter.default.removeObserver(defaultsObserver)
            self.defaultsObserver = nil
        }
    }
}
