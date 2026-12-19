import AppKit
import SwiftUI

/// Right-click menu of a window tab, shown in its own panel by
/// `TabMenuController`: focus/minimize/close the window, tile it or send it
/// to another display with inline pickers (no submenus), pin or unpin its
/// app, quit the app. Every choice closes the menu.
struct WindowTabMenuView: View {
    let window: TrackedWindow
    let pinStore: PinStore
    let style: BarStyle
    var dismiss: () -> Void
    /// Reports the menu's laid-out size; the controller sizes the panel to it.
    var onSizeChange: (CGSize) -> Void = { _ in }

    static let width: CGFloat = 264

    @CurrentLanguage private var lang
    @AppStorage(Tiling.enabledStorageKey) private var tilingEnabled = Tiling.enabledDefault

    private var otherScreens: [NSScreen] {
        NSScreen.screens.filter { $0.displayID != window.screenID }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            row(lang[.bringToFront], "macwindow.on.rectangle",
                id: AccessibilityID.TabMenu.bringToFront) { WindowActions.focus(window) }
            if window.isMinimized {
                row(lang[.restore], "arrow.up.left.and.arrow.down.right",
                    id: AccessibilityID.TabMenu.restore) { WindowActions.focus(window) }
            } else {
                row(lang[.minimize], "arrow.down.right.and.arrow.up.left",
                    id: AccessibilityID.TabMenu.minimize) { WindowActions.minimize(window) }
            }
            row(lang[.closeWindow], "xmark",
                id: AccessibilityID.TabMenu.close) { WindowActions.close(window) }
            if tilingEnabled && !window.isFullScreen {
                separator
                TileSlotPicker(window: window, dismiss: dismiss)
            }
            if !otherScreens.isEmpty {
                separator
                displayPicker
            }
            separator
            pinRow
            row(L10n.quitApp(window.appName, lang), "power",
                id: AccessibilityID.TabMenu.quitApp) { WindowActions.quitApp(window) }
        }
        .padding(6)
        .frame(width: Self.width)
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGSize.self) { proxy in
            proxy.size
        } action: { size in
            onSizeChange(size)
        }
        .barSurface(style: style, cornerRadius: style == .liquidGlass ? 14 : 10)
    }

    private func row(_ title: String, _ symbol: String, id: String,
                     action: @escaping () -> Void) -> some View {
        MenuRow(title: title, action: {
            action()
            dismiss()
        }) {
            Image(systemName: symbol)
        }
        .accessibilityIdentifier(id)
    }

    private var separator: some View {
        Divider()
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
    }

    private var displayPicker: some View {
        VStack(alignment: .leading, spacing: 6) {
            TabMenuCaption(text: lang[.moveToDisplay])
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible())],
                      spacing: 6) {
                ForEach(otherScreens, id: \.displayID) { screen in
                    Button {
                        WindowActions.move(window, to: screen)
                        dismiss()
                    } label: {
                        Label(screen.localizedName, systemImage: "display")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(TabMenuChipStyle())
                    .barTooltip(screen.localizedName)
                    .accessibilityIdentifier(AccessibilityID.TabMenu.moveToDisplay)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 2)
        }
    }

    @ViewBuilder
    private var pinRow: some View {
        if let bundleID = window.bundleID {
            if pinStore.isPinned(bundleID) {
                row(lang[.unpinFromTaskbar], "pin.slash",
                    id: AccessibilityID.TabMenu.unpin) { pinStore.unpin(bundleID) }
            } else if let path = NSRunningApplication(processIdentifier: window.pid)?
                .bundleURL?.path {
                row(lang[.pinToTaskbar], "pin", id: AccessibilityID.TabMenu.pin) {
                    pinStore.toggle(TaskbarPin(bundleID: bundleID, path: path,
                                               name: window.appName))
                }
            }
        }
    }
}

#if DEBUG
#Preview("Visible window") {
    WindowTabMenuView(window: PreviewData.window(title: "Roadmap 2026"),
                      pinStore: PinStore(), style: .liquidGlass, dismiss: {})
        .padding(24)
        .background { PreviewWallpaper() }
}

#Preview("Minimized window, classic") {
    WindowTabMenuView(window: PreviewData.window(title: "zsh — 80×24", minimized: true),
                      pinStore: PinStore(), style: .classic, dismiss: {})
        .padding(24)
        .background { PreviewWallpaper() }
}
#endif
