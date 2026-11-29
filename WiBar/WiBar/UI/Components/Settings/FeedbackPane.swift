import SwiftUI

/// Feedback settings: the no-tracking explanation, the support address with a
/// one-click prefilled email, what a useful report contains, and the system
/// information to attach. WiBar sends nothing itself — the user's mail app
/// does. Each section lives in Components/Settings/Feedback.
struct FeedbackPane: View {
    @CurrentLanguage private var lang

    /// Recomputed per render so a display being plugged in while the pane is
    /// open is reflected in what the user reads and copies.
    private var diagnostics: Feedback.Diagnostics { FeedbackDiagnostics.current() }

    var body: some View {
        PaneScaffold(title: lang[.feedback]) {
            FeedbackIntroSection()
            FeedbackContactSection(diagnostics: diagnostics)
            FeedbackChecklistSection()
            FeedbackDiagnosticsSection(diagnostics: diagnostics)
        }
    }
}

#if DEBUG
#Preview {
    FeedbackPane()
        .frame(width: 475, height: 600)
}
#endif
