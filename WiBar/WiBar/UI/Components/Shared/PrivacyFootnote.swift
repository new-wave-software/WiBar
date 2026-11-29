import SwiftUI
import AppKit

/// Lock icon + the "titles stay on this Mac" reassurance line, shared by the
/// first-run permission window and the Permissions settings pane. The text is
/// justified, which SwiftUI's Text cannot do, so it is backed by an
/// NSTextField; pass the matching NSFont for each context.
struct PrivacyFootnote: View {
    @CurrentLanguage private var lang
    var font: NSFont = .preferredFont(forTextStyle: .body)

    var body: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "lock.fill")
                .foregroundStyle(.secondary)
            JustifiedLabel(text: lang[.permissionPrivacy], font: font)
        }
    }
}

/// Wrapping, justified, secondary-colored label. SwiftUI's
/// `multilineTextAlignment` has no `.justified` case, hence AppKit.
private struct JustifiedLabel: NSViewRepresentable {
    let text: String
    let font: NSFont

    func makeNSView(context: Context) -> NSTextField {
        let field = NSTextField(wrappingLabelWithString: text)
        field.alignment = .justified
        field.font = font
        field.textColor = .secondaryLabelColor
        field.isSelectable = false
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return field
    }

    func updateNSView(_ field: NSTextField, context: Context) {
        field.stringValue = text
        field.font = font
    }

    func sizeThatFits(_ proposal: ProposedViewSize, nsView: NSTextField, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite, width > 0 else { return nil }
        let bounds = NSRect(x: 0, y: 0, width: width, height: .greatestFiniteMagnitude)
        let height = nsView.cell?.cellSize(forBounds: bounds).height ?? 0
        return CGSize(width: width, height: height.rounded(.up))
    }
}

#if DEBUG
#Preview("Body (permission window)") {
    PrivacyFootnote()
        .padding(16)
        .frame(width: 420)
}

#Preview("Callout (settings pane)") {
    PrivacyFootnote(font: .preferredFont(forTextStyle: .callout))
        .font(.callout)
        .padding(16)
        .frame(width: 420)
}
#endif
