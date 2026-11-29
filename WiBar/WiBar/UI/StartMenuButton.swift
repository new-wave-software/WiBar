import SwiftUI

/// Small icon-only button toggling the start-menu popup panel.
struct StartMenuButton: View {
    var toggle: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        Button(action: toggle) {
            Image(systemName: "square.grid.2x2")
                .font(.callout)
                .frame(width: 28)
                .frame(maxHeight: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverHighlight()
        .barTooltip(L10n.string(.startMenuTooltip, lang))
    }
}

#if DEBUG
#Preview {
    StartMenuButton(toggle: {})
        .frame(height: BarController.defaultHeight)
        .padding(12)
}
#endif
