import AppKit
import SwiftUI

/// The support address, a button that opens the user's mail app with the
/// template and system information prefilled, and a copy fallback for
/// webmail users (or Macs with no mail app set up).
struct FeedbackContactSection: View {
    let diagnostics: Feedback.Diagnostics

    @CurrentLanguage private var lang
    @State private var noMailApp = false

    var body: some View {
        Section {
            HStack(spacing: 10) {
                Text(verbatim: Feedback.supportEmail)
                    .font(.body.monospaced())
                    .textSelection(.enabled)
                Spacer()
                CopyButton(title: lang[.feedbackCopyAddress], text: Feedback.supportEmail)
            }
            HStack {
                Button(lang[.feedbackWriteEmail], action: writeEmail)
                    .buttonStyle(.borderedProminent)
                if noMailApp {
                    Label(lang[.feedbackNoMailApp], systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }
        } header: {
            Text(lang[.feedbackEmailUs])
        }
    }

    private func writeEmail() {
        guard let url = Feedback.mailtoURL(diagnostics, language: lang) else { return }
        noMailApp = NSWorkspace.shared.urlForApplication(toOpen: url) == nil
            || !NSWorkspace.shared.open(url)
    }
}

/// A bordered button that copies `text` to the clipboard and briefly swaps
/// its title for a checkmark so the click is visibly acknowledged.
struct CopyButton: View {
    let title: String
    let text: String

    @CurrentLanguage private var lang
    @State private var copied = false

    var body: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            copied = true
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                copied = false
            }
        } label: {
            if copied {
                Label(lang[.feedbackCopied], systemImage: "checkmark")
            } else {
                Text(title)
            }
        }
    }
}

#if DEBUG
#Preview {
    Form { FeedbackContactSection(diagnostics: FeedbackDiagnostics.current()) }
        .formStyle(.grouped)
        .frame(width: 475)
}
#endif
