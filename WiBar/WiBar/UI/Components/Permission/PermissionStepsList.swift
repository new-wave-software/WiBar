import SwiftUI

/// The three numbered steps for granting Accessibility in System Settings.
struct PermissionStepsList: View {
    @CurrentLanguage private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PermissionStepRow(number: 1, text: lang[.permissionStep1])
            PermissionStepRow(number: 2, text: lang[.permissionStep2])
            PermissionStepRow(number: 3, text: lang[.permissionStep3])
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#if DEBUG
#Preview {
    PermissionStepsList()
        .padding(32)
        .frame(width: 460)
}
#endif
