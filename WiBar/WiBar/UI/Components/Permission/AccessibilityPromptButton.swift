import SwiftUI

/// The permission window's call to action: prompts for Accessibility trust
/// and opens the System Settings pane.
struct AccessibilityPromptButton: View {
    @CurrentLanguage private var lang

    var body: some View {
        Button {
            AccessibilityPrompt.request()
        } label: {
            Text(lang[.openAccessibilitySettings])
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .accessibilityIdentifier(AccessibilityID.permissionButton)
    }
}

#if DEBUG
// Note: clicking this preview's button really does prompt and open System
// Settings. Render it, don't click it.
#Preview {
    AccessibilityPromptButton()
        .padding(32)
        .frame(width: 460)
}
#endif
