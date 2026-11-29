import Foundation
import CoreGraphics

extension CGRect {
    var area: CGFloat {
        isNull ? 0 : width * height
    }

    /// A frame WiBar may hand to AX. `.null` is what the source layer stores
    /// when a window's position or size could not be read; infinite, non-finite
    /// or empty rects are equally meaningless. Moving a window to such a frame
    /// would ask its app to collapse to zero size at a screen edge, and an app
    /// may honor the move while refusing the resize.
    var isUsableWindowFrame: Bool {
        !isNull && !isInfinite
            && origin.x.isFinite && origin.y.isFinite
            && size.width.isFinite && size.height.isFinite
            // Stored size, not `width`/`height`: those return absolute values,
            // so a negative size would read as a perfectly good window.
            && size.width > 0 && size.height > 0
    }

    func approximatelyEquals(_ other: CGRect, tolerance: CGFloat = 2) -> Bool {
        abs(minX - other.minX) <= tolerance
            && abs(minY - other.minY) <= tolerance
            && abs(width - other.width) <= tolerance
            && abs(height - other.height) <= tolerance
    }

    /// CG and AX use a top-left global origin; Cocoa uses bottom-left of the primary screen.
    func flippedToCocoa(primaryScreenHeight: CGFloat) -> CGRect {
        CGRect(x: origin.x,
               y: primaryScreenHeight - origin.y - height,
               width: width,
               height: height)
    }
}

extension String {
    var nonEmpty: String? { isEmpty ? nil : self }
}
