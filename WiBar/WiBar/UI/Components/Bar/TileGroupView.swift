import SwiftUI

/// A display's tiled windows as one chip on the bar, drawn as a miniature of
/// the display: each window's icon and title sit in the cell of its slot.
/// Clicking any member brings the whole group forward; right-clicking one
/// opens that window's menu.
struct TileGroupView: View {
    let members: [TileMember]
    let pinStore: PinStore
    let style: BarStyle

    var body: some View {
        let windows = members.map(\.window)
        let outline = RoundedRectangle(cornerRadius: TileGroupMetrics.cornerRadius)
        GeometryReader { proxy in
            ForEach(members) { member in
                let cell = Self.cell(for: member.slot, in: proxy.size)
                WindowButtonView(window: member.window, pinStore: pinStore, style: style,
                                 tileGroup: windows,
                                 iconSize: TileGroupMetrics.iconSize(cellHeight: cell.height))
                    .frame(width: cell.width, height: cell.height)
                    // Half a point per cell: neighbours share a 1 pt divider.
                    .overlay(Rectangle().strokeBorder(.tertiary, lineWidth: 0.5))
                    .offset(x: cell.minX, y: cell.minY)
            }
        }
        .frame(width: TileGroupMetrics.width)
        .frame(maxHeight: .infinity)
        .background(outline.fill(.quaternary.opacity(0.5)))
        .clipShape(outline)
        .overlay(outline.strokeBorder(.tertiary))
    }

    /// The slot's cell inside the chip; unit rects are Cocoa-oriented (y up),
    /// SwiftUI's y grows down.
    private static func cell(for slot: TileSlot, in size: CGSize) -> CGRect {
        let unit = slot.unitRect
        return CGRect(x: unit.minX * size.width, y: (1 - unit.maxY) * size.height,
                      width: unit.width * size.width, height: unit.height * size.height)
    }
}

#if DEBUG
#Preview {
    TileGroupView(members: [
        TileMember(window: PreviewData.window(title: "Inbox", focused: true), slot: .leftHalf),
        TileMember(window: PreviewData.window(title: "Roadmap 2026"), slot: .topRight),
        TileMember(window: PreviewData.window(title: "zsh", minimized: true), slot: .bottomRight),
    ], pinStore: PinStore(), style: .classic)
        .frame(height: BarController.defaultHeight)
        .padding(12)
        .background { PreviewWallpaper() }
}
#endif
