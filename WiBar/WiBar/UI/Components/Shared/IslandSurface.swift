import AppKit
import SwiftUI

/// The glass island's own surface: the desktop blurred behind a frosted
/// white veil, a hairline rim that is brighter along the top edge, and a
/// rounded shape. Drawn by hand rather than with the system glass so the bar
/// looks the same over any wallpaper and in either system appearance.
struct IslandSurface: ViewModifier {
    let cornerRadius: CGFloat
    /// Extra veil from the Settings tint slider, 0 for none.
    let tint: Double

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius)
        content
            .background {
                ZStack {
                    DesktopBlur(cornerRadius: cornerRadius)
                    shape.fill(Color.white.opacity(IslandMetrics.veilOpacity))
                    shape.fill(Color.white.opacity(tint))
                }
            }
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: [.white.opacity(IslandMetrics.rimTopOpacity),
                                            .white.opacity(IslandMetrics.rimOpacity)],
                                   startPoint: .top, endPoint: .center),
                    lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

/// Opacities of the island's layers, all of white.
enum IslandMetrics {
    static let veilOpacity = 0.14
    static let rimOpacity = 0.3
    static let rimTopOpacity = 0.55
    /// Title of a minimized window.
    static let minimizedTextOpacity = 0.66
}

/// Blurs what is behind the bar's (transparent) panel. A behind-window
/// effect view ignores layer clipping, so the rounded shape is its mask
/// image: a rounded square stretched from its middle.
private struct DesktopBlur: NSViewRepresentable {
    let cornerRadius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.blendingMode = .behindWindow
        view.material = .hudWindow
        // The panel never becomes key; follow-window state would go flat.
        view.state = .active
        view.appearance = NSAppearance(named: .darkAqua)
        view.maskImage = Self.mask(cornerRadius: cornerRadius)
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.maskImage = Self.mask(cornerRadius: cornerRadius)
    }

    private static func mask(cornerRadius: CGFloat) -> NSImage {
        let radius = max(1, cornerRadius.rounded(.up))
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}

extension View {
    /// Applies the glass island surface behind the view.
    func islandSurface(cornerRadius: CGFloat, tint: Double) -> some View {
        modifier(IslandSurface(cornerRadius: cornerRadius, tint: tint))
    }
}

#if DEBUG
#Preview {
    Text(verbatim: "Island")
        .foregroundStyle(.white)
        .padding(.horizontal, 24)
        .frame(height: 44)
        .islandSurface(cornerRadius: 22, tint: 0)
        .padding(24)
        .background { PreviewWallpaper() }
}
#endif
