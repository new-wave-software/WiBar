import SwiftUI

/// Opening copy of the feedback pane: WiBar collects no telemetry, so this
/// email is the only channel — and it says exactly that before asking.
struct FeedbackIntroSection: View {
    @CurrentLanguage private var lang

    var body: some View {
        Section {
            FeedbackIntroRow(symbol: "lock.shield.fill", tint: .green,
                             title: lang[.feedbackIntroNoTrackingTitle],
                             message: lang[.feedbackIntroNoTracking])
            FeedbackIntroRow(symbol: "envelope.fill", tint: .accentColor,
                             title: lang[.feedbackIntroAskTitle],
                             message: lang[.feedbackIntroAsk])
        }
    }
}

/// A tinted symbol beside a short headline and its explanatory paragraph.
private struct FeedbackIntroRow: View {
    let symbol: String
    let tint: Color
    let title: String
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(tint.gradient, in: RoundedRectangle(cornerRadius: 7))
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 4)
    }
}

#if DEBUG
#Preview {
    Form { FeedbackIntroSection() }
        .formStyle(.grouped)
        .frame(width: 475)
}
#endif
