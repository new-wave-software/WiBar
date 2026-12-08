import SwiftUI

/// One slot on the bar: either a tracked window's tab or a pinned app's
/// launcher. Keeps the bar's `ForEach` body to a single view.
struct BarItemView: View {
    let item: BarItem
    var pinStore: PinStore
    let style: BarStyle
    /// Invoked when a pin launcher is clicked; the bar supplies the screen.
    let openPin: (TaskbarPin) -> Void

    @AppStorage(Tiling.enabledStorageKey) private var tilingEnabled = Tiling.enabledDefault

    var body: some View {
        switch item {
        case .window(let window):
            WindowButtonView(window: window, pinStore: pinStore, style: style,
                             tileSlot: tilingEnabled ? TileManager.shared.slot(for: window) : nil)
        case .tileGroup(let members):
            TileGroupView(members: members, pinStore: pinStore, style: style)
        case .pin(let pin):
            PinButtonView(pin: pin,
                          open: { openPin(pin) },
                          unpin: { pinStore.unpin(pin.bundleID) },
                          cornerRadius: style.tabCornerRadius)
        }
    }
}

#if DEBUG
#Preview("Window tab") {
    BarItemView(item: .window(PreviewData.window()),
                pinStore: PinStore(), style: .classic, openPin: { _ in })
        .frame(height: BarController.defaultHeight)
        .padding(12)
        .background { PreviewWallpaper() }
}

#Preview("Pin launcher") {
    BarItemView(item: .pin(PreviewData.pin),
                pinStore: PinStore(), style: .classic, openPin: { _ in })
        .frame(height: BarController.defaultHeight)
        .padding(12)
        .background { PreviewWallpaper() }
}
#endif
