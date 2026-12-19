// WindowFixture — the app whose windows the end-to-end tests point WiBar at.
//
// A real app (TextEdit, Safari) opens what it likes, restores old windows and
// changes between macOS releases. This one does exactly what a test tells it
// and reports exactly what happened:
//
//   launch arguments   --id A --windows "Alpha|Beta"
//   commands           distributed notification "wibar.e2e.fixture", object = id,
//                      userInfo = ["cmd": …, "seq": …, plus the command's fields]
//   state              /tmp/wibar-e2e/<id>.json, rewritten after every command,
//                      on every window event and a few times a second
//
// `scripts/e2e.sh` compiles this file into several bundles with different
// names and bundle IDs, so a test can run more than one "app" at once.

import AppKit

let stateDirectory = "/tmp/wibar-e2e"
let commandName = Notification.Name("wibar.e2e.fixture")

func argument(_ name: String) -> String? {
    let arguments = CommandLine.arguments
    guard let index = arguments.firstIndex(of: name), index + 1 < arguments.count else { return nil }
    return arguments[index + 1]
}

/// "x,y,w,h" in Cocoa screen coordinates (bottom-left origin).
func rect(_ text: String?) -> NSRect? {
    guard let parts = text?.split(separator: ",").map({ Double($0) }),
          parts.count == 4, let x = parts[0], let y = parts[1],
          let width = parts[2], let height = parts[3] else { return nil }
    return NSRect(x: x, y: y, width: width, height: height)
}

/// Simulate an app that stops listing a window in AXWindows while it is
/// in the Dock. The window itself still answers Accessibility requests.
final class FixtureApplication: NSApplication {
    var omitMinimized = false

    override func accessibilityWindows() -> [Any]? {
        let listed = super.accessibilityWindows()
        guard omitMinimized else { return listed }
        return listed?.filter { ($0 as? NSWindow)?.isMiniaturized != true }
    }
}

final class Fixture: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let id = argument("--id") ?? "A"
    var windows: [NSWindow] = []
    /// The sequence number of the last command that was carried out; a test
    /// waits for its own number to show up here.
    var lastSeq = 0
    var stateTimer: Timer?
    /// How many times each window has gone into the Dock, by window number:
    /// tells a window that was minimized and restored from one that never moved.
    var timesMinimized: [Int: Int] = [:]

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSWindow.allowsAutomaticWindowTabbing = false
        try? FileManager.default.createDirectory(atPath: stateDirectory,
                                                 withIntermediateDirectories: true)
        // Started bare (from the Dock, or by WiBar launching a pin) it opens one
        // window, as an ordinary app would.
        let titles = (argument("--windows") ?? "Untitled").split(separator: "|").map(String.init)
        for (index, title) in titles.enumerated() {
            open(title: title, frame: nil, index: index)
        }
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(command(_:)), name: commandName, object: id,
            suspensionBehavior: .deliverImmediately)
        let center = NotificationCenter.default
        for name in [NSWindow.didBecomeKeyNotification, NSWindow.didResignKeyNotification,
                     NSWindow.didMiniaturizeNotification, NSWindow.didDeminiaturizeNotification,
                     NSWindow.didMoveNotification, NSWindow.didResizeNotification,
                     NSWindow.willCloseNotification,
                     NSApplication.didBecomeActiveNotification,
                     NSApplication.didResignActiveNotification] {
            center.addObserver(self, selector: #selector(changed), name: name, object: nil)
        }
        center.addObserver(self, selector: #selector(minimized(_:)),
                           name: NSWindow.didMiniaturizeNotification, object: nil)
        let timer = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.writeState() }
        RunLoop.main.add(timer, forMode: .common)
        stateTimer = timer
        NSApp.activate(ignoringOtherApps: true)
        writeState()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { false }

    // MARK: - Windows

    func open(title: String, frame: NSRect?, index: Int) {
        let offset = CGFloat(index) * 40
        let visible = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1024, height: 768)
        let fallback = NSRect(x: visible.minX + 60 + offset, y: visible.maxY - 360 - offset,
                              width: 420, height: 300)
        let window = NSWindow(contentRect: frame ?? fallback,
                              styleMask: [.titled, .closable, .miniaturizable, .resizable],
                              backing: .buffered, defer: false)
        window.title = title
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        window.delegate = self
        let label = NSTextField(labelWithString: "\(id) · \(title)")
        label.font = .systemFont(ofSize: 22, weight: .medium)
        label.alignment = .center
        label.frame = NSRect(x: 0, y: 0, width: 420, height: 40)
        label.autoresizingMask = [.width, .minYMargin, .maxYMargin]
        window.contentView?.addSubview(label)
        if let frame { window.setFrame(frame, display: true) }
        windows.append(window)
        window.makeKeyAndOrderFront(nil)
    }

    func window(titled title: String?) -> NSWindow? {
        windows.first { $0.title == title }
    }

    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        windows.removeAll { $0 === window }
    }

    // MARK: - Commands

    @objc func command(_ notification: Notification) {
        let info = notification.userInfo ?? [:]
        let field: (String) -> String? = { info[$0] as? String }
        let target = window(titled: field("title"))
        switch field("cmd") {
        case "open":
            if let title = field("title") {
                open(title: title, frame: rect(field("frame")), index: windows.count)
            }
        case "close": target?.close()
        case "retitle": target?.title = field("to") ?? ""
        case "minimize": target?.miniaturize(nil)
        case "omitMinimized": (NSApp as? FixtureApplication)?.omitMinimized = true
        case "restore": target?.deminiaturize(nil)
        case "frame":
            if let frame = rect(field("frame")) { target?.setFrame(frame, display: true) }
        case "front":
            NSApp.activate(ignoringOtherApps: true)
            target?.makeKeyAndOrderFront(nil)
        case "hide": NSApp.hide(nil)
        case "hang":
            // Stop answering anything — Accessibility included — the way a
            // beach-balling app does. The sequence number is recorded first
            // so the test knows the hang has begun.
            lastSeq = Int(field("seq") ?? "") ?? lastSeq
            writeState()
            Thread.sleep(forTimeInterval: Double(field("seconds") ?? "") ?? 5)
            return
        case "quit": NSApp.terminate(nil)
        default: break
        }
        lastSeq = Int(field("seq") ?? "") ?? lastSeq
        writeState()
    }

    // MARK: - State

    @objc func changed() {
        // Window notifications arrive before the window's flags settle.
        DispatchQueue.main.async { self.writeState() }
    }

    @objc func minimized(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        timesMinimized[window.windowNumber, default: 0] += 1
    }

    func writeState() {
        func box(_ rect: NSRect) -> [String: Double] {
            ["x": rect.minX, "y": rect.minY, "width": rect.width, "height": rect.height]
        }
        let screen = NSScreen.screens.first
        let state: [String: Any] = [
            "id": id,
            "pid": ProcessInfo.processInfo.processIdentifier,
            "seq": lastSeq,
            "active": NSApp.isActive,
            "hidden": NSApp.isHidden,
            "screen": box(screen?.frame ?? .zero),
            "visibleScreen": box(screen?.visibleFrame ?? .zero),
            "screenCount": NSScreen.screens.count,
            "windows": windows.map { window in
                [
                    "title": window.title,
                    // The system-wide window number, which is what the
                    // on-screen window list (front to back) is made of.
                    "number": window.windowNumber,
                    "timesMinimized": timesMinimized[window.windowNumber] ?? 0,
                    "frame": box(window.frame),
                    "minimized": window.isMiniaturized,
                    "key": window.isKeyWindow,
                    "main": window.isMainWindow,
                    "visible": window.isVisible,
                    "screenIndex": window.screen.flatMap { NSScreen.screens.firstIndex(of: $0) } ?? -1,
                ] as [String: Any]
            },
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: state, options: [.sortedKeys]) else { return }
        try? data.write(to: URL(fileURLWithPath: "\(stateDirectory)/\(id).json"), options: .atomic)
    }
}

let fixture = Fixture()
let app = FixtureApplication.shared
app.delegate = fixture
app.setActivationPolicy(.regular)
// A regular app without a main menu cannot be quit with ⌘Q and looks broken
// in the menu bar; give it the minimum.
let mainMenu = NSMenu()
let appItem = NSMenuItem()
mainMenu.addItem(appItem)
let appMenu = NSMenu()
appMenu.addItem(withTitle: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
appItem.submenu = appMenu
app.mainMenu = mainMenu
app.run()
