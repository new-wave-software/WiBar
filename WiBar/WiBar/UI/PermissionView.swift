import SwiftUI

/// First-run window shown when Accessibility trust is missing. Composition
/// only — each block is its own component under Components/Permission.
struct PermissionView: View {
    var body: some View {
        VStack(spacing: 0) {
            PermissionHeader()
                .padding(.bottom, 18)
            Divider()
            PrivacyFootnote()
                .padding(.vertical, 14)
            Divider()
            PermissionStepsList()
                .padding(.top, 16)
                .padding(.bottom, 20)
            AccessibilityPromptButton()
        }
        .padding(32)
        .frame(width: 460)
    }
}

#if DEBUG
#Preview {
    PermissionView()
}
#endif
