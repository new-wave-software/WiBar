import Testing
import CoreGraphics
@testable import WiBar

struct DockMetricsTests {

    private func screen(y: CGFloat = 0, height: CGFloat = 800, bottomGap: CGFloat = 0,
                        topGap: CGFloat = 0) -> (frame: CGRect, visibleFrame: CGRect) {
        let frame = CGRect(x: 0, y: y, width: 1000, height: height)
        let visible = CGRect(x: 0, y: y + bottomGap,
                             width: 1000, height: height - bottomGap - topGap)
        return (frame: frame, visibleFrame: visible)
    }

    @Test func bottomGapIsDockHeight() {
        #expect(DockMetrics.dockHeight(screens: [screen(bottomGap: 76)]) == 76)
    }

    @Test func noGapMeansNoDock() {
        #expect(DockMetrics.dockHeight(screens: [screen(), screen()]) == nil)
    }

    @Test func menuBarOnlyDoesNotCount() {
        // Menu bar shrinks the visible frame from the top; the bottom edge is Dock-only.
        #expect(DockMetrics.dockHeight(screens: [screen(topGap: 24)]) == nil)
    }

    @Test func dockOnSecondaryScreenIsFound() {
        #expect(DockMetrics.dockHeight(screens: [screen(), screen(bottomGap: 64)]) == 64)
    }

    @Test func largestGapWinsAcrossScreens() {
        #expect(DockMetrics.dockHeight(screens: [screen(bottomGap: 40), screen(bottomGap: 76)]) == 76)
    }

    @Test func screenWithNonZeroOriginMeasuresRelativeGap() {
        // A screen positioned above the primary must not report its y-offset as a Dock.
        #expect(DockMetrics.dockHeight(screens: [screen(y: 800)]) == nil)
        #expect(DockMetrics.dockHeight(screens: [screen(y: 800, bottomGap: 52)]) == 52)
    }

    @Test func noScreensMeansNoDock() {
        #expect(DockMetrics.dockHeight(screens: []) == nil)
    }
}
