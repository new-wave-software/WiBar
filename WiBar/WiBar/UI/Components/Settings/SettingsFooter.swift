import AppKit
import SwiftUI

/// App icon, name and version shown at the bottom of the settings sidebar.
struct SettingsFooter: View {
    @CurrentLanguage private var lang

    var body: some View {
        HStack(spacing: 8) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 32, height: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text("WiBar")
                    .font(.subheadline.weight(.semibold))
                Text(versionString)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 6)
        .padding(.bottom, 4)
    }

    private var versionString: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        return L10n.version(version, lang)
    }
}

#if DEBUG
#Preview {
    SettingsFooter()
        .padding(10)
        .frame(width: 185)
}
#endif
