import SwiftUI

/// The switcher overlay: a scrolling tile grid, most recent window first.
/// The material background follows the app's light/dark appearance.
struct SwitcherView: View {
    let model: SwitcherModel
    let onPick: (UInt32) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.vertical) {
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(SwitcherGrid.tileWidth),
                                                             spacing: SwitcherGrid.spacing),
                                         count: model.columns),
                          spacing: SwitcherGrid.spacing) {
                    ForEach(model.selection.entries) { window in
                        SwitcherTileView(window: window,
                                         isSelected: window.id == model.selection.selectedID)
                            .id(window.id)
                            .onTapGesture { onPick(window.id) }
                    }
                }
                .padding(SwitcherGrid.padding)
            }
            .scrollIndicators(.never)
            .onChange(of: model.selection.selectedID) { _, id in
                if let id { proxy.scrollTo(id) }
            }
        }
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}
