import SwiftUI

/// One numbered instruction row in the permission onboarding: a tinted
/// circled number followed by the step text.
struct PermissionStepRow: View {
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number)")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .frame(width: 18, height: 18)
                .background(Circle().fill(.tint))
            Text(text)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 8) {
        PermissionStepRow(number: 1, text: "Open System Settings")
        PermissionStepRow(number: 2, text: "Enable WiBar under Privacy & Security → Accessibility")
        PermissionStepRow(number: 3, text: "A longer step description that wraps onto a second line to show multiline alignment")
    }
    .padding(16)
    .frame(width: 320)
}
#endif
