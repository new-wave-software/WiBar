import CoreGraphics

/// Computes where a window lands when moved to another display: same relative
/// position and proportional size within the target's visible frame, clamped
/// fully on-screen. Identical-size displays preserve the exact size.
enum WindowMove {
    static func targetFrame(for windowFrame: CGRect,
                            from source: ScreenInfo,
                            to target: ScreenInfo) -> CGRect {
        let src = source.visibleFrame
        let dst = target.visibleFrame
        guard src.width > 0, src.height > 0 else { return dst }

        let scaleX = dst.width / src.width
        let scaleY = dst.height / src.height
        var frame = CGRect(x: dst.minX + (windowFrame.minX - src.minX) * scaleX,
                           y: dst.minY + (windowFrame.minY - src.minY) * scaleY,
                           width: windowFrame.width * scaleX,
                           height: windowFrame.height * scaleY)

        frame.size.width = min(frame.width, dst.width)
        frame.size.height = min(frame.height, dst.height)
        frame.origin.x = min(max(frame.minX, dst.minX), dst.maxX - frame.width)
        frame.origin.y = min(max(frame.minY, dst.minY), dst.maxY - frame.height)
        return frame
    }

    /// `targetFrame` guarded at both ends: nil when the window's current frame
    /// is unusable (an unreadable AX frame is stored as `.null`) or when the
    /// computed destination would be. Callers that actually move a window use
    /// this, never `targetFrame` directly.
    static func movedFrame(for windowFrame: CGRect,
                           from source: ScreenInfo,
                           to target: ScreenInfo) -> CGRect? {
        guard windowFrame.isUsableWindowFrame else { return nil }
        let frame = targetFrame(for: windowFrame, from: source, to: target)
        return frame.isUsableWindowFrame ? frame : nil
    }
}
