import SwiftUI

/// Miniature of a display with one tile slot filled in: marks a tiled
/// window's tab and shows where on the display the window sits. The tab menu
/// draws a larger one per slot as its tile picker.
struct TileGlyph: View {
    let slot: TileSlot
    var size = CGSize(width: 12, height: 9)
    var cornerRadius: CGFloat = 2
    var lineWidth: CGFloat = 1
    /// Overrides the default secondary foreground, e.g. on an accent fill.
    var color: Color? = nil

    var body: some View {
        let outline = RoundedRectangle(cornerRadius: cornerRadius)
        let fill = color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.secondary)
        outline.strokeBorder(fill, lineWidth: lineWidth)
            .background(SlotShape(unitRect: slot.unitRect).fill(fill))
            .clipShape(outline)
            .frame(width: size.width, height: size.height)
    }
}

/// The slot's rectangle scaled into the view; unit rects are Cocoa-oriented
/// (y up), SwiftUI's y grows down.
private struct SlotShape: Shape {
    let unitRect: CGRect

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX + unitRect.minX * rect.width,
                    y: rect.minY + (1 - unitRect.maxY) * rect.height,
                    width: unitRect.width * rect.width,
                    height: unitRect.height * rect.height))
    }
}

#if DEBUG
#Preview {
    HStack(spacing: 10) {
        ForEach(TileSlot.allCases, id: \.self) { TileGlyph(slot: $0) }
    }
    .padding(16)
}
#endif
