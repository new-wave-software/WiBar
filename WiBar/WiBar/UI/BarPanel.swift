import AppKit

/// Borderless, non-activating, always-on-top panel pinned to a screen's bottom
/// edge. With auto-hide enabled it slides down to a 2px strip and slides back
/// up while the cursor is over it, Dock-style.
final class BarPanel: NSPanel {
    /// One below the Dock's own window level: still above every app window,
    /// but a Dock that slides in is drawn in front of the bar.
    static let belowDockLevel = NSWindow.Level(
        rawValue: Int(CGWindowLevelForKey(.dockWindow)) - 1)

    let screenID: UInt32
    /// The other wing when the bar is split around the Dock: the two reveal
    /// and hide together.
    weak var partner: BarPanel?
    private let revealedFrame: NSRect
    private let hiddenFrame: NSRect
    private var autoHides = false
    private var hideTimer: Timer?
    private(set) var isSuppressed = false

    init(screenID: UInt32, revealedFrame: NSRect, hiddenFrame: NSRect, belowDock: Bool) {
        self.screenID = screenID
        self.revealedFrame = revealedFrame
        self.hiddenFrame = hiddenFrame
        super.init(contentRect: revealedFrame,
                   styleMask: [.borderless, .nonactivatingPanel],
                   backing: .buffered,
                   defer: false)
        isFloatingPanel = true
        level = belowDock ? Self.belowDockLevel : .statusBar
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        hidesOnDeactivate = false
        isMovable = false
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Installs the bar's view pinned to the panel's top edge at its full
    /// height. A lifted bar hides by shrinking the panel (see
    /// `BarAutoHide.hiddenFrame(for:style:lifted:)`); pinned this way the
    /// content travels down with the top edge and is clipped at the bottom,
    /// which reads as the same slide a bar on the screen edge does.
    func setBarContent(_ view: NSView) {
        let container = NSView(frame: NSRect(origin: .zero, size: revealedFrame.size))
        view.frame = container.bounds
        view.autoresizingMask = [.width, .minYMargin]
        container.addSubview(view)
        contentView = container
    }

    /// Call once, after the content is set. Jumps straight to the hidden
    /// frame and installs mouse tracking on the content view; the panel (as
    /// tracking-area owner) receives mouseEntered/mouseExited.
    func enableAutoHide() {
        guard let contentView, !autoHides else { return }
        autoHides = true
        setFrame(hiddenFrame, display: false)
        contentView.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
            owner: self,
            userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) {
        reveal()
        partner?.reveal()
    }

    override func mouseExited(with event: NSEvent) {
        scheduleHide()
        partner?.scheduleHide()
    }

    private func reveal() {
        guard autoHides, !isSuppressed else { return }
        hideTimer?.invalidate()
        hideTimer = nil
        slide(to: revealedFrame)
    }

    private func scheduleHide() {
        guard autoHides, !isSuppressed else { return }
        hideTimer?.invalidate()
        // Delay before hiding, Dock-like; re-entering cancels it above.
        hideTimer = Timer.scheduledTimer(withTimeInterval: 0.4, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.slide(to: self?.hiddenFrame ?? .zero)
            }
        }
    }

    /// Fullscreen suppression: the panel leaves the screen entirely (no
    /// auto-hide strip, no hover reveal) while a fullscreen window shows on
    /// its display, and comes back at its normal frame afterwards.
    func setSuppressed(_ suppressed: Bool) {
        guard suppressed != isSuppressed else { return }
        isSuppressed = suppressed
        hideTimer?.invalidate()
        hideTimer = nil
        if suppressed {
            orderOut(nil)
        } else {
            setFrame(autoHides ? hiddenFrame : revealedFrame, display: false)
            orderFrontRegardless()
        }
    }

    override func close() {
        hideTimer?.invalidate()
        hideTimer = nil
        super.close()
    }

    private func slide(to frame: NSRect) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.2
            context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            animator().setFrame(frame, display: true)
        }
    }
}
