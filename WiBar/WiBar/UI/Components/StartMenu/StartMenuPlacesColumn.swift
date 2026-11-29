import AppKit
import SwiftUI

/// The start menu's places column: system apps launched as applications,
/// Finder places opened as folders. Targets come from StartMenuLinks.
struct StartMenuPlacesColumn: View {
    let dismiss: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            StartMenuSectionHeader(title: lang[.systemSection])
            ForEach(StartMenuLinks.systemApps, id: \.url) { item in
                MenuRow(title: lang[item.titleKey], action: {
                    NSWorkspace.shared.openApplication(
                        at: item.url, configuration: NSWorkspace.OpenConfiguration())
                    dismiss()
                }) {
                    Image(nsImage: item.icon)
                        .resizable()
                }
            }
            StartMenuSectionDivider()
            StartMenuSectionHeader(title: lang[.finderSection])
            ForEach(StartMenuLinks.finderPlaces, id: \.url) { item in
                MenuRow(title: lang[item.titleKey], action: {
                    NSWorkspace.shared.open(item.url)
                    dismiss()
                }) {
                    Image(nsImage: item.icon)
                        .resizable()
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    StartMenuPlacesColumn(dismiss: {})
        .padding(12)
        .frame(width: 216)
}
#endif
