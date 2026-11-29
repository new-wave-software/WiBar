import Observation
import SwiftUI

/// The slot the keyboard has highlighted in a picker opened by its shortcut.
@Observable @MainActor
final class TilePickerSelection {
    var slot: TileSlot?
}

/// The "Tile" section of a window tab's right-click menu: every slot as a
/// thumbnail one click away, the fill-empty-space sizes, and the way back out
/// of the tiles.
struct TileSlotPicker: View {
    let window: TrackedWindow
    /// Keyboard highlight; nil in the tab menu, which is mouse-only.
    var selection: TilePickerSelection?
    /// Runs after any choice; the menu closes itself.
    var dismiss: () -> Void

    @CurrentLanguage private var lang
    @AppStorage(Tiling.quartersStorageKey) private var offersQuarters = Tiling.quartersDefault
    @AppStorage(Tiling.thirdsStorageKey) private var offersThirds = Tiling.thirdsDefault

    private var manager: TileManager { .shared }

    private var sizes: [TileSize] {
        Tiling.offeredSizes(quarters: offersQuarters, thirds: offersThirds)
    }

    var body: some View {
        let current = manager.slot(for: window)
        VStack(alignment: .leading, spacing: 6) {
            TabMenuCaption(text: lang[.tile])
            VStack(spacing: 6) {
                ForEach(sizes, id: \.self) { size in
                    HStack(spacing: 6) {
                        ForEach(size.slots, id: \.self) { slot in
                            TileSlotButton(slot: slot, isCurrent: slot == current,
                                           isHighlighted: slot == selection?.slot,
                                           label: slot.label(lang)) {
                                manager.tile(window, in: slot)
                                dismiss()
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 8)
            HStack(spacing: 6) {
                Text(lang[.tileFillEmptySpace])
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 4)
                ForEach(sizes, id: \.self) { size in
                    Button(size.label(lang)) {
                        manager.tile(window, size: size)
                        dismiss()
                    }
                    .buttonStyle(TabMenuChipStyle())
                }
            }
            .padding(.horizontal, 8)
            if current != nil {
                VStack(alignment: .leading, spacing: 2) {
                    MenuRow(title: lang[.untile], action: {
                        manager.untile(window)
                        dismiss()
                    }) {
                        Image(systemName: "rectangle.dashed")
                    }
                    if manager.slots(on: window.screenID).count > 1 {
                        MenuRow(title: lang[.untileAll], action: {
                            manager.untileAll(on: window.screenID)
                            dismiss()
                        }) {
                            Image(systemName: "rectangle.stack.badge.minus")
                        }
                    }
                }
            }
        }
    }
}

/// One slot of the picker: a display thumbnail with the slot filled in. The
/// window's current slot is drawn on the accent color.
private struct TileSlotButton: View {
    let slot: TileSlot
    let isCurrent: Bool
    var isHighlighted = false
    let label: String
    let action: () -> Void

    @State private var isHovering = false

    var body: some View {
        Button(action: action) {
            TileGlyph(slot: slot, size: CGSize(width: 30, height: 20),
                      cornerRadius: 3.5, lineWidth: 1.5,
                      color: isCurrent ? .white : nil)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(RoundedRectangle(cornerRadius: 6).fill(background))
                .overlay {
                    if isHighlighted {
                        RoundedRectangle(cornerRadius: 6)
                            .strokeBorder(isCurrent ? Color.primary : Color.accentColor, lineWidth: 2)
                    }
                }
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
        .barTooltip(label)
        .accessibilityLabel(label)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
    }

    private var background: AnyShapeStyle {
        if isCurrent { return AnyShapeStyle(Color.accentColor) }
        return AnyShapeStyle(Color.primary.opacity(isHovering || isHighlighted ? 0.18 : 0.08))
    }
}

/// Small section heading inside the tab menu.
struct TabMenuCaption: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption)
            .fontWeight(.semibold)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }
}

/// Compact filled button used for the tab menu's inline choices (fill sizes,
/// target displays).
struct TabMenuChipStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Chip(configuration: configuration)
    }

    private struct Chip: View {
        let configuration: Configuration
        @State private var isHovering = false

        var body: some View {
            configuration.label
                .font(.callout)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(RoundedRectangle(cornerRadius: 6)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.26
                                                : isHovering ? 0.18 : 0.08)))
                .contentShape(Rectangle())
                .onHover { isHovering = $0 }
        }
    }
}

extension TileSize {
    func label(_ lang: AppLanguage.Resolved) -> String {
        switch self {
        case .half: lang[.tileHalf]
        case .quarter: lang[.tileQuarter]
        case .third: lang[.tileThird]
        }
    }
}

extension TileSlot {
    func label(_ lang: AppLanguage.Resolved) -> String {
        switch self {
        case .leftHalf: lang[.tileLeftHalf]
        case .rightHalf: lang[.tileRightHalf]
        case .topHalf: lang[.tileTopHalf]
        case .bottomHalf: lang[.tileBottomHalf]
        case .topLeft: lang[.tileTopLeft]
        case .topRight: lang[.tileTopRight]
        case .bottomLeft: lang[.tileBottomLeft]
        case .bottomRight: lang[.tileBottomRight]
        case .leftThird: lang[.tileLeftThird]
        case .centerThird: lang[.tileCenterThird]
        case .rightThird: lang[.tileRightThird]
        }
    }
}

#if DEBUG
#Preview {
    TileSlotPicker(window: PreviewData.window(title: "Roadmap 2026"), dismiss: {})
        .padding(6)
        .frame(width: 264)
}
#endif
