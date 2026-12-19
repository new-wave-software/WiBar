import AppKit
import XCTest

/// One running WindowFixture app (see `E2E/WindowFixture/main.swift`): the
/// test tells it what to do with its windows and reads back what really
/// happened to them.
final class FixtureApp {
    struct Box: Decodable, Equatable {
        var x: Double, y: Double, width: Double, height: Double
        var midX: Double { x + width / 2 }
        var maxX: Double { x + width }
        var maxY: Double { y + height }
    }

    struct Window: Decodable {
        var title: String
        /// The system-wide window number (a `CGWindowID`).
        var number: Int
        /// How many times the window has gone into the Dock.
        var timesMinimized: Int
        var frame: Box
        var minimized: Bool
        var key: Bool
        var main: Bool
        var visible: Bool
        var screenIndex: Int
    }

    struct State: Decodable {
        var pid: Int32
        var seq: Int
        var active: Bool
        var hidden: Bool
        var screen: Box
        var visibleScreen: Box
        var screenCount: Int
        var windows: [Window]

        func window(_ title: String) -> Window? { windows.first { $0.title == title } }
    }

    static let ids = ["A", "B", "C"]
    static func bundleID(_ id: String) -> String { "com.new-wave-software.e2e.Fixture\(id)" }
    static func appName(_ id: String) -> String { "Fixture\(id)" }

    let id: String
    var bundleID: String { Self.bundleID(id) }
    var appName: String { Self.appName(id) }
    private var seq = 0

    private var stateURL: URL { URL(fileURLWithPath: "/tmp/wibar-e2e/\(id).json") }

    private init(id: String) { self.id = id }

    /// Starts fixture `id` with one window per title and waits until they
    /// are all on screen.
    static func launch(_ id: String, windows: [String],
                       file: StaticString = #filePath, line: UInt = #line) throws -> FixtureApp {
        let root = try E2E.requireVM()
        let fixture = FixtureApp(id: id)
        try? FileManager.default.removeItem(at: fixture.stateURL)
        E2E.open(root.appendingPathComponent("\(appName(id)).app"),
                 arguments: ["--id", id, "--windows", windows.joined(separator: "|")])
        let started = fixture.wait { state in
            Set(state.windows.filter(\.visible).map(\.title)) == Set(windows)
        }
        XCTAssertTrue(started, "Fixture \(id) did not open \(windows)", file: file, line: line)
        return fixture
    }

    /// Adopts a fixture that something else started (WiBar launching a pin).
    static func attach(_ id: String) -> FixtureApp {
        let fixture = FixtureApp(id: id)
        // Carry on after whatever commands it has already been sent.
        fixture.seq = (fixture.state?.seq ?? 0) + 1000
        return fixture
    }

    static func killAll() {
        ids.forEach { E2E.kill(bundleID($0)) }
        try? FileManager.default.removeItem(atPath: "/tmp/wibar-e2e")
    }

    var isRunning: Bool { !E2E.running(bundleID).isEmpty }

    /// The fixture's last report; nil until it has written one, and stale
    /// while it hangs or after it quit.
    var state: State? {
        guard let data = try? Data(contentsOf: stateURL) else { return nil }
        return try? JSONDecoder().decode(State.self, from: data)
    }

    func window(_ title: String) -> Window? { state?.window(title) }

    @discardableResult
    func wait(_ timeout: TimeInterval = E2E.timeout, until condition: (State) -> Bool) -> Bool {
        E2E.wait(timeout) { self.state.map(condition) ?? false }
    }

    /// Sends a command and waits until the fixture has carried it out.
    @discardableResult
    func send(_ command: String, _ fields: [String: String] = [:], awaitAck: Bool = true) -> Bool {
        seq += 1
        let number = seq
        var info = fields
        info["cmd"] = command
        info["seq"] = String(number)
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name("wibar.e2e.fixture"), object: id, userInfo: info,
            deliverImmediately: true)
        guard awaitAck else { return true }
        return wait { $0.seq >= number }
    }

    func open(_ title: String) { send("open", ["title": title]) }
    func close(_ title: String) { send("close", ["title": title]) }
    func retitle(_ title: String, to newTitle: String) { send("retitle", ["title": title, "to": newTitle]) }
    func minimize(_ title: String) { send("minimize", ["title": title]) }
    func restore(_ title: String) { send("restore", ["title": title]) }
    func bringToFront(_ title: String) { send("front", ["title": title]) }
    /// Hides the whole app, as ⌘H does.
    func hide() { send("hide") }

    /// Whether `title` has the keyboard focus right now: it is the key window
    /// of the active app.
    func hasFocus(_ title: String) -> Bool {
        guard let state else { return false }
        return state.active && state.window(title)?.key == true
    }

    /// Moves and resizes a window; Cocoa screen coordinates (bottom-left origin).
    func setFrame(_ title: String, x: Double, y: Double, width: Double, height: Double) {
        send("frame", ["title": title, "frame": "\(x),\(y),\(width),\(height)"])
    }

    /// Blocks the fixture's main thread: it answers nothing, Accessibility
    /// requests included, for that long.
    func hang(seconds: Double) { send("hang", ["seconds": String(seconds)]) }
}
