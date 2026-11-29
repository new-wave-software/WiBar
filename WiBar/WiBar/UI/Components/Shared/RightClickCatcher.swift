import AppKit
import SwiftUI

extension View {
    /// Calls `action` on a secondary click (right button, or Control-click)
    /// without touching the view's other gestures, hover or drag handling.
    func onRightClick(_ action: @escaping (NSEvent) -> Void) -> some View {
        overlay(RightClickCatcher(action: action))
    }
}

/// An AppKit view laid over SwiftUI content that claims only secondary
/// clicks. SwiftUI has no right-click gesture; `.contextMenu` is the only
/// built-in hook and it always shows a system menu.
private struct RightClickCatcher: NSViewRepresentable {
    let action: (NSEvent) -> Void

    func makeNSView(context: Context) -> CatcherView {
        let view = CatcherView()
        view.action = action
        return view
    }

    func updateNSView(_ view: CatcherView, context: Context) {
        view.action = action
    }

    final class CatcherView: NSView {
        var action: ((NSEvent) -> Void)?

        /// Hit only while a secondary click is being dispatched; every other
        /// event falls through to the SwiftUI content underneath.
        override func hitTest(_ point: NSPoint) -> NSView? {
            guard let event = NSApp.currentEvent, Self.isSecondaryClick(event) else { return nil }
            return super.hitTest(point)
        }

        override func rightMouseDown(with event: NSEvent) {
            action?(event)
        }

        override func mouseDown(with event: NSEvent) {
            if Self.isSecondaryClick(event) {
                action?(event)
            } else {
                super.mouseDown(with: event)
            }
        }

        private static func isSecondaryClick(_ event: NSEvent) -> Bool {
            switch event.type {
            case .rightMouseDown: true
            case .leftMouseDown: event.modifierFlags.contains(.control)
            default: false
            }
        }
    }
}
