import SwiftUI
import AppKit

/// Launch button for a pinned app with no windows on this bar. Click asks
/// AppWindowOpener to put a window of the app on this bar's screen; a
/// missing bundle fails silently and the pin stays until unpinned.
struct PinButtonView: View {
    let pin: TaskbarPin
    let open: () -> Void
    let unpin: () -> Void

    @CurrentLanguage private var lang

    var body: some View {
        Image(nsImage: NSWorkspace.shared.icon(forFile: pin.path))
            .resizable()
            .frame(width: 20, height: 20)
            .padding(.horizontal, 8)
            .frame(maxHeight: .infinity)
            .contentShape(Rectangle())
            .onTapGesture { open() }
            .hoverHighlight()
            .contextMenu {
                Button(lang[.unpinFromTaskbar], systemImage: "pin.slash") { unpin() }
            }
            .barTooltip(pin.name)
    }
}

#if DEBUG
#Preview {
    PinButtonView(pin: PreviewData.pin, open: {}, unpin: {})
        .frame(height: BarController.defaultHeight)
        .padding(12)
}
#endif
