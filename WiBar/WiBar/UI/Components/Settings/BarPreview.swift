import SwiftUI

/// Schematic of a display with the bar at its bottom edge, redrawn live from
/// the stored bar style, tint, size and Start-button placement so a change
/// is visible before the user looks down at the real bar. Drawn from plain
/// shapes on a fixed backdrop — real glass would sample the Settings window,
/// not a desktop.
struct BarPreview: View {
    @AppStorage(BarScale.storageKey) private var barScaleRaw = BarScale.default.rawValue
    @AppStorage(BarStyle.storageKey) private var barStyleRaw = BarStyle.default.rawValue
    @AppStorage(BarTint.storageKey) private var tint = BarTint.default
    @AppStorage(StartMenuMode.storageKey) private var startMenuModeRaw = 0
    @AppStorage(StartMenuPosition.storageKey) private var startMenuPositionRaw = StartMenuPosition.off.rawValue

    @Environment(\.colorScheme) private var colorScheme

    private static let tabTints: [Color] = [.blue, .orange, .green]

    private var style: BarStyle { BarStyle(rawValue: barStyleRaw) ?? .default }
    private var scale: BarScale { BarScale(rawValue: barScaleRaw) ?? .default }
    private var isGlass: Bool { style == .liquidGlass }

    /// A pale desktop in light mode; a deeper one in dark mode, where the
    /// bar's foreground is light and would vanish on the pale backdrop.
    private var wallpaper: Color {
        colorScheme == .dark
            ? Color(red: 0.24, green: 0.30, blue: 0.42)
            : Color(red: 0.72, green: 0.80, blue: 0.91)
    }

    /// Preview-sized stand-ins for the real heights; only the ratio matters.
    private var barHeight: CGFloat {
        switch scale {
        case .full: 24
        case .compact: 16
        case .dock: 30
        }
    }

    /// Mirrors the real bar: past the flip point the tint is strong enough
    /// that the foreground switches to the theme's opposite color.
    private var foreground: Color {
        isGlass && BarTint.flipsForeground(for: tint)
            ? Color(nsColor: .windowBackgroundColor)
            : .primary
    }

    /// The bar edge holding the Start button, or nil when it is not in the bar.
    private var startEdge: StartMenuPosition? {
        let mode = StartMenuMode.resolve(storedRaw: startMenuModeRaw,
                                         legacyPositionRaw: startMenuPositionRaw)
        guard mode == .bar else { return nil }
        return StartMenuPosition.effectiveBarEdge(rawValue: startMenuPositionRaw)
    }

    var body: some View {
        VStack(spacing: 0) {
            miniWindow
                .padding(.top, 10)
            Spacer(minLength: 4)
            bar
                .padding(.horizontal, isGlass ? 8 : 0)
                .padding(.bottom, isGlass ? 6 : 0)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 112)
        .background(wallpaper)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.black.opacity(0.12))
        }
        .animation(.easeInOut(duration: 0.2), value: style)
        .animation(.easeInOut(duration: 0.2), value: scale)
        .animation(.easeInOut(duration: 0.2), value: startEdge)
        .accessibilityHidden(true)
    }

    private var miniWindow: some View {
        RoundedRectangle(cornerRadius: 7, style: .continuous)
            .fill(Color(nsColor: .windowBackgroundColor))
            .frame(width: 200, height: 54)
            .overlay(alignment: .topLeading) {
                HStack(spacing: 3) {
                    ForEach([Color.red, .yellow, .green], id: \.self) { color in
                        Circle().fill(color).frame(width: 5, height: 5)
                    }
                }
                .padding(6)
            }
            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
    }

    private var bar: some View {
        HStack(spacing: 4) {
            if startEdge == .left { startButton }
            ForEach(Array(Self.tabTints.enumerated()), id: \.offset) { index, color in
                tab(color: color, focused: index == 0)
            }
            Spacer(minLength: 0)
            if startEdge == .right { startButton }
        }
        .padding(.horizontal, 4)
        .frame(height: barHeight)
        .background {
            let shape = RoundedRectangle(cornerRadius: isGlass ? 9 : 0, style: .continuous)
            if isGlass {
                shape.fill(.white.opacity(0.3))
                shape.fill(Color.primary.opacity(tint))
                shape.strokeBorder(.white.opacity(0.5))
            } else {
                shape.fill(Color(nsColor: .windowBackgroundColor).opacity(0.9))
            }
        }
    }

    private var startButton: some View {
        RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(foreground.opacity(0.85))
            .frame(width: barHeight - 8, height: barHeight - 8)
    }

    private func tab(color: Color, focused: Bool) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(color)
                .frame(width: 9, height: 9)
            Capsule()
                .fill(foreground.opacity(0.7))
                .frame(width: focused ? 44 : 52, height: 3)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 4)
        .frame(width: 86, height: barHeight - 8)
        .background {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(foreground.opacity(focused ? 0.28 : 0.1))
        }
    }
}

#if DEBUG
#Preview {
    BarPreview()
        .padding(20)
        .frame(width: 488)
}
#endif
