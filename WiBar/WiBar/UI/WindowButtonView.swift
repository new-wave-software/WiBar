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
        guard isGrouped else { return style == .liquidGlass ? .system(size: 12.5) : .callout }
        return TileGroupMetrics.titleSize(iconSize: iconSize).map { .system(size: $0) }
    }

    var body: some View {
        HStack(spacing: iconSize < TileGroupMetrics.fullIconSize ? 4 : style == .liquidGlass ? 7 : 6) {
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
                    .foregroundStyle(window.isMinimized && style != .liquidGlass ? .secondary : .primary)
                    .opacity(window.isMinimized && style == .liquidGlass
                             ? IslandMetrics.minimizedTextOpacity : 1)
            }
        }
        .padding(.leading, isGrouped ? 6 : style == .liquidGlass ? 7 : 8)
        .padding(.trailing, isGrouped ? 6 : style == .liquidGlass ? 12 : 8)
        // Two frames, so a tab hugs its title when the bar offers no width
        // (the glass island sizing itself) and still grows to the cap and
        // squeezes down to the minimum when the bar hands out its own.
        .frame(maxWidth: isGrouped ? .infinity : style.tabMaxWidth,
               maxHeight: .infinity, alignment: .leading)
        .frame(minWidth: isGrouped ? 0 : 36, alignment: .leading)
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
        // One element per tab: assistive tools and UI automation get a
        // button named after the window instead of a loose icon and text.
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier(AccessibilityID.windowTab(focused: window.isFocused,
                                                           minimized: window.isMinimized))
    }

    @ViewBuilder
    private var buttonBackground: some View {
        // A capsule rather than an oversized radius: a stroked border does
        // not clamp one the way a fill does.
        let shape = isGrouped ? AnyShape(Rectangle())
            : style == .liquidGlass ? AnyShape(Capsule())
            : AnyShape(RoundedRectangle(cornerRadius: style.tabCornerRadius))
        if window.isFocused && style == .liquidGlass {
            // Opaque `.selection` reads as a hole punched in the glass bar;
            // a frosted translucent chip matches the Liquid Glass material.
            // The chip must stay the same hue as the bar's tint fill even
            // when a strong tint flips the bar's foreground, so it uses the
            // scheme color directly, not the hierarchical `.primary`.
            let chipColor = colorScheme == .dark ? Color.white : Color.black
            let rim = chipColor.opacity(BarTint.activeStrokeOpacity(for: barTint))
            shape.fill(chipColor.opacity(BarTint.activeFillOpacity(for: barTint)))
                .overlay {
                    if isGrouped {
                        Rectangle().strokeBorder(rim)
                    } else {
                        Capsule().strokeBorder(rim)
                    }
                }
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
