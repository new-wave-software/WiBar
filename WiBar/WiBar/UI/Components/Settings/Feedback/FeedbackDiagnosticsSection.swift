import SwiftUI

/// The system information to attach, shown verbatim — what the user reads is
/// exactly what Copy puts on the clipboard and Write Email puts in the body.
struct FeedbackDiagnosticsSection: View {
    let diagnostics: Feedback.Diagnostics

    @CurrentLanguage private var lang

    var body: some View {
        let text = Feedback.diagnosticsText(diagnostics)
        Section {
            Text(verbatim: text)
                .font(.caption.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Spacer()
                CopyButton(title: lang[.feedbackCopySystemInfo], text: text)
            }
        } header: {
            Text(lang[.feedbackSystemInfo])
        } footer: {
            Text(lang[.feedbackSystemInfoHelp])
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview {
    Form { FeedbackDiagnosticsSection(diagnostics: FeedbackDiagnostics.current()) }
        .formStyle(.grouped)
        .frame(width: 475)
}
#endif
