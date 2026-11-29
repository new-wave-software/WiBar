import SwiftUI

/// One window in the switcher grid: app icon, window title, app name.
/// Minimized windows are dimmed and tagged.
struct SwitcherTileView: View {
    let window: TrackedWindow
    let isSelected: Bool

    @CurrentLanguage private var lang

    var body: some View {
        VStack(spacing: 6) {
            if let icon = NSRunningApplication(processIdentifier: window.pid)?.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 44, height: 44)
            }
            Text(window.title.isEmpty ? window.appName : window.title)
                .font(.system(size: 12))
                .lineLimit(2)
                .multilineTextAlignment(.center)
            Text(window.isMinimized ? "\(window.appName) · \(lang[.minimizedTag])" : window.appName)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 10)
        .frame(width: SwitcherGrid.tileWidth, height: SwitcherGrid.tileHeight, alignment: .top)
        .opacity(window.isMinimized ? 0.5 : 1)
        .background {
            RoundedRectangle(cornerRadius: 12)
                .fill(isSelected ? Color.primary.opacity(0.12) : .clear)
        }
        .overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.accentColor, lineWidth: 2)
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: 12))
    }
}
