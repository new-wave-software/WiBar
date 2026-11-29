import SwiftUI

/// The sidebar's search box: a magnifier, a plain text field and a clear
/// button once there is text. Return reports a submit.
struct SettingsSearchField: View {
    @Binding var text: String
    let prompt: String
    let submit: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            TextField(prompt, text: $text)
                .textFieldStyle(.plain)
                .onSubmit(submit)
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear")
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 8)
        .background {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(Color.primary.opacity(0.06))
        }
    }
}

#if DEBUG
#Preview {
    SettingsSearchField(text: .constant("tint"), prompt: "Search", submit: {})
        .padding(10)
        .frame(width: 196)
}
#endif
