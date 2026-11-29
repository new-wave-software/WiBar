import SwiftUI

/// One taskbar's content: start button, pinned launchers and window tabs.
/// Drag-to-reorder behavior lives in BarView+Drag.swift.
struct BarView: View {
    var tracker: WindowTracker
    var pinStore: PinStore
    let screenID: UInt32
    let isMainScreen: Bool
    let style: BarStyle
    /// The part of the row this panel draws; `.whole` unless the bar is
    /// split into two wings around the Dock.
    var segment: BarSegment = .whole
    /// Rows of tabs the bar stacks; more than one only on wings as tall as
    /// a big enough Dock.
    var rows = 1
    /// The surface's corner radius when it is not the style's own.
    var cornerRadius: CGFloat?
    var toggleStartMenu: () -> Void

    static let tabSpacing: CGFloat = 4
    /// Width of the start button (StartMenuButton's icon frame).
    private static let startButtonWidth: CGFloat = 28
    private static let barSpace = "bar"

    /// Base (unshifted) frame of every tab, keyed by item id; feeds the drag
    /// hit-test in BarView+Drag.swift.
    @State var tabFrames: [String: CGRect] = [:]
    /// The bar's own width, measured from the panel; drives how many items fit
    /// before the rest move into the overflow menu.
    @State private var barWidth: CGFloat = 0
    @GestureState var drag: DragState?
    @AppStorage(StartMenuMode.storageKey) private var startMenuModeRaw = 0
    @AppStorage(StartMenuPosition.storageKey) private var startMenuPositionRaw = StartMenuPosition.off.rawValue
    @AppStorage(BarTint.storageKey) private var barTint = BarTint.default
    @AppStorage(Tiling.enabledStorageKey) private var tilingEnabled = Tiling.enabledDefault
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        // Glass renders its tint only in active windows, and the bar
        // panel is permanently inactive (non-activating agent panel) —
        // so the tint is a plain fill drawn on top of the glass instead.
        // Modifier order matters: the fill must sit between the glass
        // material and the content; anything behind the glass is occluded.
        // A strong tint paints the bar with the same primary color the
        // text uses, so the content's foreground flips to the theme's
        // opposite color; the fill itself is `Color.primary`, which
        // resolves from the color scheme and ignores the override.
        if isEmptyWing {
            // Nothing spilled over to this wing: draw no bar at all rather
            // than an empty slab beside the Dock.
            Color.clear
        } else {
            barContent
                .foregroundStyle(tintedForeground)
                .background(RoundedRectangle(cornerRadius: surfaceRadius)
                    .fill(Color.primary.opacity(style == .liquidGlass ? barTint : 0)))
                .barSurface(style: style, cornerRadius: surfaceRadius)
        }
    }

    private var surfaceRadius: CGFloat { cornerRadius ?? style.cornerRadius }

    /// Padding left and right of the content; grows with the corner radius so
    /// the first and last tabs stay clear of a strongly rounded wing's corners.
    private var sidePadding: CGFloat { max(6, (surfaceRadius / 2).rounded()) }

    /// The start button's edge while it lives on the bar; nil when hidden.
    private var startButtonEdge: StartMenuPosition? {
        guard StartMenuMode.resolve(storedRaw: startMenuModeRaw,
                                    legacyPositionRaw: startMenuPositionRaw) == .bar else { return nil }
        return StartMenuPosition.effectiveBarEdge(rawValue: startMenuPositionRaw)
    }

    /// Whether this panel draws the start button for `edge`: a wing only
    /// carries the button of its own side.
    private func showsStartButton(at edge: StartMenuPosition) -> Bool {
        guard startButtonEdge == edge else { return false }
        switch segment {
        case .whole: return true
        case .leading: return edge == .left
        case .trailing: return edge == .right
        }
    }

    private var isEmptyWing: Bool {
        guard case .trailing = segment, !showsStartButton(at: .right) else { return false }
        return split(currentItems()).rows.allSatisfy(\.isEmpty)
    }

    /// In classic mode the material carries no tint, so the foreground never
    /// flips; only glass uses the tinted-primary override.
    private var tintedForeground: AnyShapeStyle {
        guard style == .liquidGlass, BarTint.flipsForeground(for: barTint) else {
            return AnyShapeStyle(.primary)
        }
        return AnyShapeStyle(colorScheme == .dark ? Color.black : Color.white)
    }

    private var barContent: some View {
        let (lines, overflow) = split(currentItems())
        return HStack(spacing: Self.tabSpacing) {
            if showsStartButton(at: .left) {
                StartMenuButton(toggle: toggleStartMenu)
            }
            // One HStack per row; the start buttons beside them span them all.
            VStack(alignment: .leading, spacing: BarRows.spacing) {
                ForEach(Array(lines.enumerated()), id: \.offset) { index, items in
                    HStack(spacing: Self.tabSpacing) {
                        ForEach(items) { item in
                            tab(for: item, in: items)
                        }
                        if index == lines.count - 1, !overflow.isEmpty {
                            BarOverflowMenu(items: overflow.flatMap { Self.overflowRows($0) },
                                            style: style) { pin in
                                AppWindowOpener.openWindow(for: pin, onScreenID: screenID)
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .frame(maxHeight: .infinity)
                }
            }
            if showsStartButton(at: .right) {
                StartMenuButton(toggle: toggleStartMenu)
            }
        }
        .coordinateSpace(name: Self.barSpace)
        .padding(.horizontal, sidePadding)
        .padding(.vertical, lines.count > 1 ? BarRows.verticalPadding : 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { newWidth in
            barWidth = newWidth
        }
    }

    /// One item of a row. `items` is that row: a drag shuffles within it.
    private func tab(for item: BarItem, in items: [BarItem]) -> some View {
        BarItemView(item: item, pinStore: pinStore, style: style) { pin in
            AppWindowOpener.openWindow(for: pin, onScreenID: screenID)
        }
            .onGeometryChange(for: CGRect.self) { proxy in
                proxy.frame(in: .named(Self.barSpace))
            } action: { newFrame in
                // Frames feed the drag hit-test, which assumes base layout
                // positions — never capture offset-shifted frames mid-drag.
                if drag == nil { tabFrames[item.id] = newFrame }
            }
            .offset(x: offsetX(for: item, in: items))
            .zIndex(drag?.id == item.id ? 1 : 0)
            .animation(drag?.id == item.id ? nil : .snappy(duration: 0.2),
                       value: offsetX(for: item, in: items))
            .gesture(dragGesture(for: item))
    }

    func currentItems() -> [BarItem] {
        BarItems.compose(windows: tracker.windows(on: screenID),
                         pins: pinStore.pins, isMainScreen: isMainScreen,
                         tiles: tilingEnabled ? TileManager.shared.slots(on: screenID) : [:])
    }

    /// The overflow menu lists a tile group's windows one row each.
    private static func overflowRows(_ item: BarItem) -> [BarItem] {
        if case .tileGroup(let members) = item { return members.map { .window($0.window) } }
        return [item]
    }

    /// The items rendered on the bar itself, one array per row. Everything
    /// past them goes to the overflow menu, whose button is reserved for
    /// before any tab is placed — so no number of open windows can push the
    /// start button off the screen. Before the first measurement every item
    /// is shown (SwiftUI would squeeze them), which lasts one layout pass.
    ///
    /// A split bar shares one sequence between its wings: the left wing's
    /// rows take the first items, the right wing's rows continue after them
    /// and the last one owns the menu. Both wings derive the cuts from the
    /// two panel widths, so they always agree on them.
    func split(_ all: [BarItem]) -> (rows: [[BarItem]], overflow: [BarItem]) {
        switch segment {
        case .whole:
            guard barWidth > 0 else { return ([all], []) }
            let count = BarOverflow.visibleCount(widths: all.map(\.minWidth),
                                                 available: itemSpace(in: barWidth, at: nil),
                                                 spacing: Self.tabSpacing)
            return ([Array(all.prefix(count))], Array(all.dropFirst(count)))
        case .leading(let width, let trailingWidth):
            let cuts = wingCuts(of: all, leadingWidth: width, trailingWidth: trailingWidth)
            return (Self.lines(of: all[...], cuts: cuts.prefix(rows)).lines, [])
        case .trailing(let width, let leadingWidth):
            let cuts = wingCuts(of: all, leadingWidth: leadingWidth, trailingWidth: width)
            let mine = all.dropFirst(cuts.prefix(rows).reduce(0, +))
            var (lines, rest) = Self.lines(of: mine, cuts: cuts.dropFirst(rows))
            let count = BarOverflow.visibleCount(widths: rest.map(\.minWidth),
                                                 available: itemSpace(in: width, at: .right),
                                                 spacing: Self.tabSpacing)
            lines.append(Array(rest.prefix(count)))
            return (lines, Array(rest.dropFirst(count)))
        }
    }

    /// Slices `items` into consecutive lines of the given sizes.
    private static func lines(of items: ArraySlice<BarItem>, cuts: ArraySlice<Int>)
        -> (lines: [[BarItem]], rest: ArraySlice<BarItem>) {
        var rest = items
        var lines: [[BarItem]] = []
        for count in cuts {
            lines.append(Array(rest.prefix(count)))
            rest = rest.dropFirst(count)
        }
        return (lines, rest)
    }

    /// Item count of every row of a split bar but the right wing's last: the
    /// left wing's rows, then the right wing's. Rows fill up at a comfortable
    /// tab width and are squeezed further only once the rows after them are
    /// full.
    private func wingCuts(of all: [BarItem], leadingWidth: CGFloat,
                          trailingWidth: CGFloat) -> [Int] {
        let comfortable = all.map { item in
            item.window == nil ? item.minWidth : max(item.minWidth, BarOverflow.comfortableItemWidth)
        }
        let lines = Array(repeating: itemSpace(in: leadingWidth, at: .left), count: rows)
            + Array(repeating: itemSpace(in: trailingWidth, at: .right), count: rows)
        return BarOverflow.lineCounts(widths: all.map(\.minWidth), comfortableWidths: comfortable,
                                      lines: lines, spacing: Self.tabSpacing)
    }

    /// Width left for items in a panel `width` wide, after the row's padding
    /// and the start button when this panel shows one. `edge` is the only
    /// side whose button the panel can carry; nil means either.
    private func itemSpace(in width: CGFloat, at edge: StartMenuPosition?) -> CGFloat {
        let hasButton = startButtonEdge != nil && (edge == nil || startButtonEdge == edge)
        return width - 2 * sidePadding - (hasButton ? Self.startButtonWidth + Self.tabSpacing : 0)
    }
}

#if DEBUG
#Preview("Liquid Glass") {
    BarView(tracker: PreviewData.tracker(), pinStore: PinStore(),
            screenID: PreviewData.screenID, isMainScreen: true,
            style: .liquidGlass, toggleStartMenu: {})
        .frame(width: 960, height: BarController.defaultHeight)
        .padding(12)
        .background { PreviewWallpaper() }
}

#Preview("Classic") {
    BarView(tracker: PreviewData.tracker(), pinStore: PinStore(),
            screenID: PreviewData.screenID, isMainScreen: true,
            style: .classic, toggleStartMenu: {})
        .frame(width: 960, height: BarController.defaultHeight)
        .padding(12)
        .background { PreviewWallpaper() }
}
#endif
