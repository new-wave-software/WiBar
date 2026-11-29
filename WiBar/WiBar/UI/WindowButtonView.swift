import SwiftUI
import AppKit

struct WindowButtonView: View {
    let window: TrackedWindow
    let pinStore: PinStore
    let style: BarStyle
    /// The slot this window is tiled in, drawn as a small glyph; nil when untiled.
    var tileSlot: TileSlot? = nil
    /// Non-empty when the tab is a member of a tile group: it then fills the
    /// cell the group gives it, and a click acts on the whole group.
    var tileGroup: [TrackedWindow] = []
    /// Icon side; a tile group shrinks it for members in half-height cells.
    var iconSize: CGFloat = TileGroupMetrics.fullIconSize
    @State private var isHovering = false
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(TitleStyle.storageKey) private var titleStyleRaw = TitleStyle.titleOnly.rawValue
    @AppStorage(BarTint.storageKey) private var barTint = BarTint.default
    @AppStorage(TitleTruncation.storageKey) private var titleTruncationRaw = TitleTruncation.default.rawValue

    private var isGrouped: Bool { !tileGroup.isEmpty }

    /// Nil when a tile-group cell is too short for a legible title.
    private var titleFont: Font? {
        guard isGrouped else { return .callout }
        return TileGroupMetrics.titleSize(iconSize: iconSize).map { .system(size: $0) }
    }

    var body: some View {
        HStack(spacing: iconSize < TileGroupMetrics.fullIconSize ? 4 : 6) {
            if let icon = NSRunningApplication(processIdentifier: window.pid)?.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: iconSize, height: iconSize)
                    .overlay(alignment: .topTrailing) {
                        if iconSize >= TileGroupMetrics.fullIconSize {
                            WindowBadgeView(badge: window.badge)
                        }
                    }
            }
            if let tileSlot {
                TileGlyph(slot: tileSlot)
            }
            if let titleFont {
                Text((TitleStyle(rawValue: titleStyleRaw) ?? .titleOnly)
                    .display(title: window.title, appName: window.appName))
                    .font(titleFont)
                    .lineLimit(1)
                    .truncationMode((TitleTruncation(rawValue: titleTruncationRaw) ?? .default) == .end ? .tail : .middle)
                    .foregroundStyle(window.isMinimized ? .secondary : .primary)
            }
        }
        .padding(.horizontal, isGrouped ? 6 : 8)
        .frame(minWidth: isGrouped ? 0 : 36, maxWidth: isGrouped ? .infinity : 220,
               maxHeight: .infinity, alignment: .leading)
    .background(buttonBackground)
        .contentShape(Rectangle())
        .onTapGesture {
            if !tileGroup.isEmpty {
                TileManager.shared.activate(window, in: tileGroup)
            } else {
                WindowActions.toggle(window)
            }
        }
        .onHover { isHovering = $0 }
        .onRightClick { event in
            TabMenuController.shared.show(window: window, pinStore: pinStore,
                                          style: style, event: event)
        }
        .barTooltip(TitleStyle.appAndTitle.display(title: window.title, appName: window.appName))
    }

    @ViewBuilder
    private var buttonBackground: some View {
        // A tile-group cell is square: the group's outline rounds the corners.
        let shape = RoundedRectangle(cornerRadius: isGrouped ? 0 : 6)
        if window.isFocused && style == .liquidGlass {
            // Opaque `.selection` reads as a hole punched in the glass bar;
            // a frosted translucent chip matches the Liquid Glass material.
            // The chip must stay the same hue as the bar's tint fill even
            // when a strong tint flips the bar's foreground, so it uses the
            // scheme color directly, not the hierarchical `.primary`.
            let chipColor = colorScheme == .dark ? Color.white : Color.black
            shape.fill(chipColor.opacity(BarTint.activeFillOpacity(for: barTint)))
                .overlay(shape.strokeBorder(chipColor.opacity(BarTint.activeStrokeOpacity(for: barTint))))
        } else {
            shape.fill(window.isFocused ? AnyShapeStyle(.selection)
                       : isHovering ? AnyShapeStyle(.quaternary)
                       : AnyShapeStyle(.clear))
        }
    }
}

#if DEBUG
#Preview("States") {
    HStack(spacing: 4) {
        WindowButtonView(window: PreviewData.window(title: "Inbox — 3 unread",
                                                    focused: true, badge: "3"),
                         pinStore: PinStore(), style: .liquidGlass)
        WindowButtonView(window: PreviewData.window(title: "Roadmap 2026"),
                         pinStore: PinStore(), style: .liquidGlass)
        WindowButtonView(window: PreviewData.window(title: "zsh — 80×24",
                                                    minimized: true),
                         pinStore: PinStore(), style: .liquidGlass)
    }
    .frame(height: BarController.defaultHeight)
    .padding(12)
    .background { PreviewWallpaper() }
}

#Preview("Classic focused") {
    WindowButtonView(window: PreviewData.window(title: "quarterly-report.md — Drafts",
                                                focused: true),
                     pinStore: PinStore(), style: .classic)
        .frame(height: BarController.defaultHeight)
        .padding(12)
}
#endif
