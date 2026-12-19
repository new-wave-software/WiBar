import CoreGraphics
import XCTest

/// A second monitor for the VM, which has only one of its own: starts the
/// `VirtualDisplay` helper (see `E2E/VirtualDisplay/main.m`), which keeps a
/// virtual display attached, to the right of the main one, while it runs.
final class SecondDisplay {
    static let width = 1280.0
    static let height = 800.0

    private let process = Process()

    static var displayCount: Int {
        var count: UInt32 = 0
        CGGetOnlineDisplayList(0, nil, &count)
        return Int(count)
    }

    /// Removes displays left behind by a test that died.
    static func removeLeftovers() {
        E2E.run("/usr/bin/pkill", "-x", "VirtualDisplay")
        E2E.wait(5) { displayCount == 1 }
    }

    /// Plugs the display in and waits until the system sees two.
    static func attach(file: StaticString = #filePath, line: UInt = #line) throws -> SecondDisplay {
        let root = try E2E.requireVM()
        let display = SecondDisplay()
        display.process.executableURL = root.appendingPathComponent("VirtualDisplay")
        display.process.arguments = [String(Int(width)), String(Int(height))]
        display.process.standardOutput = FileHandle.nullDevice
        display.process.standardError = FileHandle.nullDevice
        try display.process.run()
        // Online is not enough: the display appears first and is moved to its
        // place beside the main one a moment later, and a window sent there
        // in between lands nowhere.
        XCTAssertTrue(E2E.wait { isArranged }, "Second display did not come online",
                      file: file, line: line)
        return display
    }

    /// Whether a second display sits where the helper puts it: against the
    /// main display's right edge.
    private static var isArranged: Bool {
        var ids = [CGDirectDisplayID](repeating: 0, count: 4)
        var count: UInt32 = 0
        CGGetActiveDisplayList(UInt32(ids.count), &ids, &count)
        let main = CGMainDisplayID()
        return ids.prefix(Int(count)).contains {
            $0 != main && CGDisplayBounds($0).minX == CGDisplayBounds(main).maxX
        }
    }

    /// Unplugs it.
    func detach() {
        guard process.isRunning else { return }
        process.terminate()
        process.waitUntilExit()
        E2E.wait(5) { Self.displayCount == 1 }
    }
}
