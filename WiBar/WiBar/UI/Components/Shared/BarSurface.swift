import SwiftUI

/// The bar and the start menu sit on the same surface: liquid glass, or a
/// plain material in classic mode. One modifier so the two stay in step.
///
/// `topRoundedOnly` gives the start menu its flat bottom edge in classic
/// mode, where it meets the bar; the bar itself rounds all four corners.
struct BarSurface: ViewModifier {
    let style: BarStyle
    let cornerRadius: CGFloat
    let topRoundedOnly: Bool

    func body(content: Content) -> some View {
        switch style {
        case .liquidGlass:
            content.glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
        case .classic:
            content.background(.ultraThinMaterial, in: classicShape)
        }
    }

    private var classicShape: some Shape {
        UnevenRoundedRectangle(
            topLeadingRadius: cornerRadius,
            bottomLeadingRadius: topRoundedOnly ? 0 : cornerRadius,
            bottomTrailingRadius: topRoundedOnly ? 0 : cornerRadius,
            topTrailingRadius: cornerRadius)
    }
}

extension View {
    /// Applies the shared bar/start-menu surface. `cornerRadius` is the
    /// caller's own radius (`BarStyle.cornerRadius` for the bar, a fixed
    /// value for the menu); `topRoundedOnly` squares off the bottom corners
    /// in classic mode.
    func barSurface(style: BarStyle,
                    cornerRadius: CGFloat,
                    topRoundedOnly: Bool = false) -> some View {
        modifier(BarSurface(style: style,
                            cornerRadius: cornerRadius,
                            topRoundedOnly: topRoundedOnly))
    }
}

#if DEBUG
#Preview("Liquid Glass") {
    Text(verbatim: "Surface")
        .padding(24)
        .barSurface(style: .liquidGlass, cornerRadius: 12)
        .padding(24)
        .background { PreviewWallpaper() }
}

#Preview("Classic") {
    Text(verbatim: "Surface")
        .padding(24)
        .barSurface(style: .classic, cornerRadius: 10)
        .padding(24)
        .background { PreviewWallpaper() }
}

#Preview("Classic, top-rounded only") {
    Text(verbatim: "Start menu")
        .padding(24)
        .barSurface(style: .classic, cornerRadius: 10, topRoundedOnly: true)
        .padding(24)
        .background { PreviewWallpaper() }
}
#endif
