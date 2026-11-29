import SwiftUI

/// The taskbar's shared hover affordance: a rounded quaternary fill that
/// appears under the cursor. Used by menu rows, bar buttons and pins so they
/// all highlight identically.
struct HoverHighlight: ViewModifier {
    var cornerRadius: CGFloat = 6

    @State private var isHovering = false

    func body(content: Content) -> some View {
        content
            .background(RoundedRectangle(cornerRadius: cornerRadius)
                .fill(isHovering ? AnyShapeStyle(.quaternary) : AnyShapeStyle(.clear)))
            .onHover { isHovering = $0 }
    }
}

extension View {
    /// Applies the standard hover highlight behind the view.
    func hoverHighlight(cornerRadius: CGFloat = 6) -> some View {
        modifier(HoverHighlight(cornerRadius: cornerRadius))
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 2) {
        Text("Hover me")
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .hoverHighlight()
        Text("Custom radius")
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .hoverHighlight(cornerRadius: 12)
    }
    .padding(12)
    .frame(width: 200)
}
#endif
