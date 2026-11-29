import SwiftUI

/// `.help(_:)` gated by the "Show tooltips" setting.
extension View {
    func barTooltip(_ text: String) -> some View {
        modifier(BarTooltipModifier(text: text))
    }
}

private struct BarTooltipModifier: ViewModifier {
    let text: String
    @AppStorage(BarTooltips.storageKey) private var enabled = BarTooltips.defaultValue

    func body(content: Content) -> some View {
        if enabled {
            content.help(text)
        } else {
            content
        }
    }
}
