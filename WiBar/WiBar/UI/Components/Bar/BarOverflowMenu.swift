import AppKit
import SwiftUI

/// Chevron button listing the bar items that did not fit on the bar.
///
/// The bar is a single non-scrolling row, so once the tabs outgrow the screen
/// something has to give: the trailing items move in here rather than sliding
/// off the edge with the start button behind them. Rows do exactly what the
/// on-bar item does — focus/restore a window, launch a pinned app.
struct BarOverflowMenu: View {
    let items: [BarItem]
    let style: BarStyle
    /// Invoked when a pinned app's row is chosen; the bar supplies the screen.
    let openPin: (TaskbarPin) -> Void

    @CurrentLanguage private var lang

    var body: some View {
        Menu {
            ForEach(items) { item in
                Button {
                    activate(item)
                } label: {
                    Label {
                        Text(label(for: item))
                    } icon: {
                        if let icon = icon(for: item) { Image(nsImage: icon) }
                    }
                }
            }
        } label: {
            Image(systemName: "chevron.right.2")
                .font(.callout)
                .frame(width: BarOverflow.buttonWidth)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .frame(width: BarOverflow.buttonWidth)
        .hoverHighlight(cornerRadius: style.tabCornerRadius)
        .barTooltip(L10n.moreWindows(items.count, lang))
        .accessibilityIdentifier(AccessibilityID.overflowButton)
    }

    private func activate(_ item: BarItem) {
        switch item {
        case .window(let window):
            WindowActions.focus(window)
        case .pin(let pin):
            openPin(pin)
        case .tileGroup(let members):
            members.forEach { WindowActions.focus($0.window) }
        }
    }

    private func label(for item: BarItem) -> String {
        switch item {
        case .window(let window): return window.title.isEmpty ? window.appName : window.title
        case .pin(let pin): return pin.name
        case .tileGroup(let members): return members.map(\.window.appName).joined(separator: ", ")
        }
    }

    private func icon(for item: BarItem) -> NSImage? {
        switch item {
        case .window(let window):
            return NSRunningApplication(processIdentifier: window.pid)?.icon
        case .pin(let pin):
            return NSWorkspace.shared.icon(forFile: pin.path)
        case .tileGroup(let members):
            return members.first.flatMap { NSRunningApplication(processIdentifier: $0.window.pid)?.icon }
        }
    }
}

#if DEBUG
#Preview {
    BarOverflowMenu(items: [.window(PreviewData.window(title: "Roadmap 2026")),
                            .window(PreviewData.window(title: "zsh — 80×24")),
                            .pin(PreviewData.pin)],
                    style: .classic,
                    openPin: { _ in })
        .frame(height: BarController.defaultHeight)
        .padding(12)
}
#endif
