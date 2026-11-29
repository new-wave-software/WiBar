#if DEBUG
import AppKit
import SwiftUI

/// Feeds WindowTracker a fixed snapshot so previews exercise the same
/// merge path as the app.
private struct StaticWindowSource: WindowSource {
    let stored: WindowSnapshot
    func snapshot() -> WindowSnapshot { stored }
}

/// Stand-in for a desktop wallpaper: glass renders by refracting what is
/// behind it, so over the canvas's flat background it looks like nothing.
struct PreviewWallpaper: View {
    var body: some View {
        LinearGradient(colors: [.indigo, .teal, .orange],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .overlay {
                Circle().fill(.white.opacity(0.35))
                    .frame(width: 160).offset(x: -220, y: -10)
                Circle().fill(.black.opacity(0.25))
                    .frame(width: 200).offset(x: 240, y: 20)
            }
    }
}

/// Canned data for SwiftUI previews. Windows borrow pids from real running
/// apps so NSRunningApplication icon lookups resolve in the canvas;
/// everything else (titles, focus, badges) is synthetic.
@MainActor
enum PreviewData {
    static let screenID: UInt32 = 1

    static let screen = ScreenInfo(
        id: screenID,
        frame: CGRect(x: 0, y: 0, width: 1728, height: 1117),
        visibleFrame: CGRect(x: 0, y: 0, width: 1728, height: 1073))

    private static let sampleTitles = [
        "Inbox — 3 unread",
        "quarterly-report.md — Drafts",
        "Roadmap 2026",
        "zsh — 80×24",
    ]

    /// Up to four real running regular apps (the preview host session always
    /// has some, e.g. Finder), so window pids carry resolvable icons.
    private static var sampleApps: [(pid: pid_t, info: AppInfo)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .prefix(sampleTitles.count)
            .map { ($0.processIdentifier,
                    AppInfo(bundleID: $0.bundleIdentifier,
                            name: $0.localizedName ?? "App")) }
    }

    /// One window per sample app on screen 1: the first focused and badged,
    /// the last minimized (present only in the AX list, like real ones).
    static func snapshot() -> WindowSnapshot {
        let apps = sampleApps
        var cg: [CGWindowInfo] = []
        var ax: [AXWindowInfo] = []
        var byPid: [pid_t: AppInfo] = [:]
        for (index, app) in apps.enumerated() {
            byPid[app.pid] = app.info
            let id = UInt32(index + 1)
            let frame = CGRect(x: 80 + 120 * CGFloat(index), y: 200,
                               width: 900, height: 640)
            let minimized = index == apps.count - 1 && apps.count > 1
            ax.append(AXWindowInfo(windowID: id, pid: app.pid,
                                   title: sampleTitles[index], frame: frame,
                                   isMinimized: minimized,
                                   subrole: "AXStandardWindow"))
            if !minimized {
                cg.append(CGWindowInfo(windowID: id, pid: app.pid,
                                       frame: frame, layer: 0))
            }
        }
        var badges: [String: String] = [:]
        if let badged = apps.first?.info.bundleID { badges[badged] = "3" }
        return WindowSnapshot(cgWindows: cg, axWindows: ax, screens: [screen],
                              apps: byPid, focusedWindowID: 1, badges: badges)
    }

    /// A tracker pre-filled through the normal refresh/merge path.
    static func tracker() -> WindowTracker {
        let tracker = WindowTracker(source: StaticWindowSource(stored: snapshot()))
        tracker.refresh()
        return tracker
    }

    /// A single standalone window for one-view previews.
    static func window(title: String = "quarterly-report.md — Drafts",
                       focused: Bool = false, minimized: Bool = false,
                       badge: String? = nil) -> TrackedWindow {
        let app = sampleApps.first
        return TrackedWindow(id: 99,
                             pid: app?.pid ?? 0,
                             bundleID: app?.info.bundleID,
                             appName: app?.info.name ?? "App",
                             title: title,
                             frame: CGRect(x: 80, y: 200, width: 900, height: 640),
                             screenID: screenID,
                             isMinimized: minimized,
                             isFocused: focused,
                             badge: badge)
    }

    /// Finder always exists at this path, so the pin icon resolves everywhere.
    static let pin = TaskbarPin(bundleID: "com.apple.finder",
                                path: "/System/Library/CoreServices/Finder.app",
                                name: "Finder")
}
#endif
