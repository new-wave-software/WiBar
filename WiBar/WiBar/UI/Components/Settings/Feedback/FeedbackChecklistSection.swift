import SwiftUI

/// What a useful report contains, as a short bulleted checklist.
struct FeedbackChecklistSection: View {
    @CurrentLanguage private var lang

    private let items: [L10n.Key] = [
        .feedbackIncludeWhatHappened,
        .feedbackIncludeExpected,
        .feedbackIncludeSteps,
        .feedbackIncludeScreenshot,
        .feedbackIncludeSystemInfo,
    ]

    var body: some View {
        Section(lang[.feedbackWhatToInclude]) {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(verbatim: "•")
                            .foregroundStyle(.secondary)
                        Text(lang[item])
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .font(.callout)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview {
    Form { FeedbackChecklistSection() }
        .formStyle(.grouped)
        .frame(width: 475)
}
#endif
