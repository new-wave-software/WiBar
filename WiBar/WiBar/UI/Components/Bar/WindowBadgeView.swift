import SwiftUI

/// Red Dock-style badge rendered over a window tab's app icon: a count
/// capsule for numeric badges, a plain dot otherwise, nothing without a badge.
struct WindowBadgeView: View {
    /// The app's raw Dock badge label; nil hides the view.
    let badge: String?

    private var indicator: BadgeIndicator? {
        guard let badge else { return nil }
        return BadgeFormat.indicator(for: badge)
    }

    var body: some View {
        switch indicator {
        case .count(let text):
            Text(text)
                .font(.system(size: 8, weight: .bold))
                .foregroundStyle(.white)
                .padding(.horizontal, 3)
                .frame(minWidth: 12, minHeight: 12)
                .background(Capsule().fill(.red))
                .offset(x: 5, y: -4)
        case .dot:
            Circle()
                .fill(.red)
                .frame(width: 8, height: 8)
                .offset(x: 3, y: -2)
        case nil:
            EmptyView()
        }
    }
}

#if DEBUG
private func badgedIcon(_ badge: String?) -> some View {
    Image(nsImage: NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app"))
        .resizable()
        .frame(width: 20, height: 20)
        .overlay(alignment: .topTrailing) { WindowBadgeView(badge: badge) }
}

#Preview {
    HStack(spacing: 16) {
        badgedIcon("3")      // count capsule
        badgedIcon("1284")   // wide count
        badgedIcon("•")      // non-numeric → dot
        badgedIcon(nil)      // no badge
    }
    .padding(16)
}
#endif
