import SwiftUI

/// Uppercased caption header above a start-menu section.
struct StartMenuSectionHeader: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)
            .textCase(.uppercase)
            .padding(.horizontal, 8)
            .padding(.top, 4)
    }
}

/// Inset divider between start-menu sections.
struct StartMenuSectionDivider: View {
    var body: some View {
        Divider()
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 2) {
        StartMenuSectionHeader(title: "Recently used")
        Text("…rows…")
            .padding(.horizontal, 8)
        StartMenuSectionDivider()
        StartMenuSectionHeader(title: "WiBar actions")
    }
    .padding(12)
    .frame(width: 240)
}
#endif
