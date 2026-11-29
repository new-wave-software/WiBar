import SwiftUI

/// One clickable menu row: 20 pt icon + title, tab-style hover highlight.
struct MenuRow<Icon: View>: View {
    let title: String
    let action: () -> Void
    @ViewBuilder let icon: Icon

    /// Slot height every start-menu row renders at: 20 pt icon + 2×5 pt
    /// vertical padding. Placeholder rows match it so the menu never resizes.
    static var height: CGFloat { 30 }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                icon
                    .frame(width: 20, height: 20)
                Text(title)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .hoverHighlight()
    }
}

#if DEBUG
#Preview {
    VStack(alignment: .leading, spacing: 2) {
        MenuRow(title: "Settings", action: {}) {
            Image(systemName: "gearshape")
        }
        MenuRow(title: "Quit WiBar", action: {}) {
            Image(systemName: "power")
        }
        MenuRow(title: "A very long application name that truncates at the row edge",
                action: {}) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app"))
                .resizable()
        }
    }
    .padding(12)
    .frame(width: 240)
}
#endif
