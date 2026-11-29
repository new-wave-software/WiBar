import Testing
import AppKit
@testable import WiBar

@MainActor
struct TabMenuControllerTests {
    /// Regression: the panel once opened at 0x0 and was grown downward from
    /// its top edge, so the menu hung over the bar instead of above it.
    @Test func openedMenuSitsAboveTheBarAtItsFullSize() async throws {
        let screen = CGRect(x: 0, y: 0, width: 1920, height: 1080)
        let window = TrackedWindow(id: 1, pid: 1, bundleID: nil, appName: "Notes",
                                   title: "Roadmap 2026",
                                   frame: CGRect(x: 0, y: 0, width: 500, height: 400),
                                   screenID: 1, isMinimized: false, isFocused: false)
        let controller = TabMenuController.shared
        controller.open(window: window, pinStore: PinStore(), style: .classic,
                        anchor: .init(cursorX: 300, barTop: 40,
                                      screenFrame: screen, topLimit: 1055))
        defer { controller.close() }

        let opened = try #require(controller.menuFrame)
        #expect(opened.minY == 40 + TabMenuGeometry.gap)
        #expect(opened.width == WindowTabMenuView.width)
        #expect(opened.height > 100)

        // The frame holds once SwiftUI has laid out and reported its size.
        try await Task.sleep(for: .milliseconds(300))
        let settled = try #require(controller.menuFrame)
        #expect(settled.minY == 40 + TabMenuGeometry.gap)
        #expect(settled.height > 100)
    }
}
