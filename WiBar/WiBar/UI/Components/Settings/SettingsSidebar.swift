import SwiftUI

/// The contents of Settings' sidebar column: a search field, the panes in titled groups,
/// and the footer. Search narrows the list to panes whose name or settings
/// match; Return opens the first match. The General row carries a dot while
/// Accessibility is missing, since that is where the permission is fixed.
struct SettingsSidebar: View {
    let selected: SettingsPaneID
    let accessibilityGranted: Bool
    let select: (SettingsPaneID) -> Void

    @State private var query = ""
    @CurrentLanguage private var lang

    private var matches: [SettingsPaneID] {
        SettingsPaneGroup.allCases.flatMap(\.panes).filter { $0.matches(query, lang) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            SettingsSearchField(text: $query, prompt: lang[.search]) {
                if let first = matches.first { select(first) }
            }
            .padding(.bottom, 6)
            if matches.isEmpty {
                Text(lang[.searchNoResults])
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.top, 6)
            }
            ForEach(SettingsPaneGroup.allCases, id: \.self) { group in
                let panes = group.panes.filter(matches.contains)
                if !panes.isEmpty {
                    Text(group.label(lang))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.top, 8)
                        .padding(.bottom, 3)
                    ForEach(panes, id: \.self) { pane in
                        SidebarRow(
                            pane: pane,
                            label: pane.label(lang),
                            isSelected: pane == selected,
                            statusDot: pane == .general && !accessibilityGranted ? .orange : nil
                        ) {
                            select(pane)
                        }
                    }
                }
            }
            Spacer(minLength: 12)
            SettingsFooter()
        }
        .padding(.horizontal, 10)
        .padding(.top, 4)
        .padding(.bottom, 10)
    }
}

#if DEBUG
#Preview("Permission granted") {
    SettingsSidebar(selected: .bar, accessibilityGranted: true, select: { _ in })
        .frame(width: 204, height: 500)
}

#Preview("Permission missing") {
    SettingsSidebar(selected: .general, accessibilityGranted: false, select: { _ in })
        .frame(width: 204, height: 500)
}
#endif
