import SwiftUI

/// Top of the first-run permission window: icon, title, and why WiBar needs
/// Accessibility at all.
struct PermissionHeader: View {
    @CurrentLanguage private var lang

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "hand.raised.fill")
                .font(.system(size: 40))
                .foregroundStyle(Color.accentColor.gradient)
            Text(lang[.permissionTitle])
                .font(.title2.bold())
            Text(lang[.permissionWhy])
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#if DEBUG
#Preview {
    PermissionHeader()
        .padding(32)
        .frame(width: 460)
}
#endif
