import SwiftUI

/// One selectable sidebar row: icon, label, optional status dot.
struct SidebarRow: View {
    let pane: SettingsPaneID
    let label: String
    let isSelected: Bool
    let statusDot: Color?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: pane.systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(isSelected ? Color.white : Color.secondary)
                    .frame(width: 18)
                Text(label)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let statusDot {
                    Circle()
                        .fill(statusDot)
                        .frame(width: 7, height: 7)
                }
            }
            .fontWeight(isSelected ? .semibold : .regular)
            .padding(.vertical, 5)
            .padding(.horizontal, 8)
            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .foregroundStyle(isSelected ? Color.white : Color.primary)
        .background {
            if isSelected {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(Color.accentColor)
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 2) {
        SidebarRow(pane: .bar, label: "Bar", isSelected: true,
                   statusDot: nil, action: {})
        SidebarRow(pane: .tiling, label: "Tiling", isSelected: false,
                   statusDot: nil, action: {})
        SidebarRow(pane: .general, label: "General", isSelected: false,
                   statusDot: .orange, action: {})
    }
    .padding(10)
    .frame(width: 196)
}
#endif
