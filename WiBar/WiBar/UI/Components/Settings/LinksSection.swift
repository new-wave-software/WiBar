import SwiftUI

/// Links to the website and the latest release. They open in the user's
/// browser; WiBar itself makes no network calls, so it cannot say whether an
/// update exists.
struct LinksSection: View {
    @CurrentLanguage private var lang

    var body: some View {
        Section {
            Link(lang[.linkWebsite], destination: WebLinks.website(lang))
            Link(lang[.linkLatestVersion], destination: WebLinks.latestRelease)
        } header: {
            Text(lang[.links])
        } footer: {
            Text(lang[.linksHelp])
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#if DEBUG
#Preview {
    Form { LinksSection() }
        .formStyle(.grouped)
        .frame(width: 475)
}
#endif
