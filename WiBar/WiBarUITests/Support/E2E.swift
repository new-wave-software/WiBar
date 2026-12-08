import AppKit
import XCTest

/// Where the run takes place and the small tools every test leans on.
///
/// These tests kill WiBar, wipe its preferences and take over the keyboard
/// and mouse, so they only ever run inside the throwaway VM that
/// `scripts/e2e.sh` prepares. The script announces that VM through
/// `WIBAR_E2E_ROOT`; without it every test is skipped.
enum E2E {
    static let rootVariable = "WIBAR_E2E_ROOT"

    /// The folder holding WiBar.app and the fixture apps; nil outside the VM.
    static var root: URL? {
        ProcessInfo.processInfo.environment[rootVariable].map { URL(fileURLWithPath: $0) }
    }

    static func requireVM() throws -> URL {
        guard let root else {
            throw XCTSkip("End-to-end tests run only in the test VM — use scripts/e2e.sh.")
        }
        return root
    }

    static let timeout: TimeInterval = 10

    /// Polls `condition` until it holds or `timeout` passes.
    @discardableResult
    static func wait(_ timeout: TimeInterval = timeout, until condition: () -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while true {
            if condition() { return true }
            if Date() >= deadline { return false }
            // Spin the run loop rather than sleep: workspace and
            // notification callbacks are delivered on it.
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        }
    }

    @discardableResult
    static func run(_ tool: String, _ arguments: String...) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return -1 }
        process.waitUntilExit()
        return process.terminationStatus
    }

    /// Opens an app the way a user does, with a clean environment.
    ///
    /// LaunchServices hands the opened app the opener's environment, and the
    /// test runner's is full of XCTest variables — WiBar would take itself
    /// for a unit-test host and not start. So the app is opened by
    /// `/usr/bin/open` carrying only the basics.
    static func open(_ app: URL, arguments: [String] = [], background: Bool = false) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        process.arguments = ["-n"] + (background ? ["-g"] : []) + [app.path]
            + (arguments.isEmpty ? [] : ["--args"] + arguments)
        process.environment = [
            "HOME": NSHomeDirectory(),
            "USER": NSUserName(),
            "LOGNAME": NSUserName(),
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
        ]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try? process.run()
        process.waitUntilExit()
    }

    static func running(_ bundleID: String) -> [NSRunningApplication] {
        NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
    }

    /// Ends every instance of the app and waits until none is left.
    static func kill(_ bundleID: String) {
        running(bundleID).forEach { $0.forceTerminate() }
        wait(5) { running(bundleID).isEmpty }
    }
}
