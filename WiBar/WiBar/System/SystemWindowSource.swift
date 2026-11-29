import AppKit
import ApplicationServices
import CoreGraphics

extension NSScreen {
    var displayID: UInt32? {
        deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? UInt32
    }
}

/// Captures the real system state: CG window list + per-app AX trees.
/// All frames are flipped to Cocoa coordinates before leaving this type.
///
/// AX is synchronous IPC on the main actor, so every element carries a
/// messaging timeout (`AXUIElement.messagingTimeout`), an app's tree is read
/// no further once a request times out (`AXReader`), and a pid that timed out
/// is parked (`AXCooldowns`) instead of being asked again on the next refresh.
/// A skipped app keeps its CG windows, its previously resolved titles and,
/// through `staleAXPIDs`, its minimized windows; only its AX-only data goes
/// stale.
@MainActor
final class SystemWindowSource: WindowSource {
    /// Public AX window attribute with no SDK constant: true while the
    /// window occupies its own fullscreen Space.
    private static let fullScreenAttribute = "AXFullScreen"

    private let cooldowns: AXCooldowns

    init(cooldowns: AXCooldowns) {
        self.cooldowns = cooldowns
    }

    func snapshot() -> WindowSnapshot {
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0

        let screens: [ScreenInfo] = NSScreen.screens.compactMap { screen in
            screen.displayID.map {
                ScreenInfo(id: $0, frame: screen.frame, visibleFrame: screen.visibleFrame)
            }
        }

        let regularApps = NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
        cooldowns.prune(livePIDs: Set(regularApps.map(\.processIdentifier)))
        var apps: [pid_t: AppInfo] = [:]
        for app in regularApps {
            apps[app.processIdentifier] = AppInfo(bundleID: app.bundleIdentifier,
                                                  name: app.localizedName ?? "App",
                                                  isHidden: app.isHidden)
        }

        var cgWindows: [CGWindowInfo] = []
        let rawList = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements],
                                                 kCGNullWindowID) as? [[String: Any]] ?? []
        for info in rawList {
            guard let windowID = info[kCGWindowNumber as String] as? UInt32,
                  let pid = info[kCGWindowOwnerPID as String] as? pid_t,
                  let layer = info[kCGWindowLayer as String] as? Int,
                  let boundsRaw = info[kCGWindowBounds as String],
                  let cgFrame = CGRect(dictionaryRepresentation: boundsRaw as! CFDictionary)
            else { continue }
            cgWindows.append(CGWindowInfo(
                windowID: windowID,
                pid: pid,
                frame: cgFrame.flippedToCocoa(primaryScreenHeight: primaryHeight),
                layer: layer))
        }
        let pidsWithCGWindows = Set(cgWindows.map(\.pid))

        var axWindows: [AXWindowInfo] = []
        var windowlessPIDs: Set<pid_t> = []
        var staleAXPIDs: Set<pid_t> = []
        var focusedWindowID: UInt32?
        let frontPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
        for app in regularApps {
            let pid = app.processIdentifier
            guard cooldowns.allows(pid: pid) else {
                staleAXPIDs.insert(pid)
                continue
            }
            let appElement = AXUIElement.application(pid: pid)

            // A timeout parks the pid. Any other failure (no AX tree at all)
            // simply yields no data, and the app stays out of
            // `windowlessPIDs` either way.
            let windowsResult = appElement.windowElementsResult()
            if cooldowns.note(windowsResult.error, pid: pid) { staleAXPIDs.insert(pid) }
            guard let windows = windowsResult.value else { continue }
            // Only a successful, empty read proves an app owns no windows —
            // the one thing "Close all" is allowed to act on.
            if windows.isEmpty, !pidsWithCGWindows.contains(pid) {
                windowlessPIDs.insert(pid)
            }

            var reader = AXReader()
            let focused: AXUIElement? = (pid == frontPID)
                ? reader.value(kAXFocusedWindowAttribute, of: appElement) : nil
            for window in windows {
                // An app that stops answering part-way is parked with whatever
                // it already gave us; its remaining windows stay CG-only.
                guard let info = windowInfo(of: window, pid: pid, primaryHeight: primaryHeight,
                                            reader: &reader) else { break }
                axWindows.append(info)
                if let focused, CFEqual(focused, window), let id = info.windowID {
                    focusedWindowID = id
                }
            }
            if reader.timedOut {
                cooldowns.note(.cannotComplete, pid: pid)
                staleAXPIDs.insert(pid)
            }
        }

        return WindowSnapshot(cgWindows: cgWindows, axWindows: axWindows, screens: screens,
                              apps: apps, focusedWindowID: focusedWindowID,
                              badges: dockBadges(), windowlessPIDs: windowlessPIDs,
                              staleAXPIDs: staleAXPIDs)
    }

    /// One window's AX data, or nil once its app has stopped answering.
    private func windowInfo(of window: AXUIElement, pid: pid_t, primaryHeight: CGFloat,
                            reader: inout AXReader) -> AXWindowInfo? {
        // A failed position/size read yields .null rather than a frame
        // fabricated at the origin, which would pin the window to the
        // primary display.
        var frame = CGRect.null
        if let origin = reader.point(kAXPositionAttribute, of: window),
           let size = reader.size(kAXSizeAttribute, of: window) {
            frame = CGRect(origin: origin, size: size)
                .flippedToCocoa(primaryScreenHeight: primaryHeight)
        }
        let info = AXWindowInfo(
            windowID: reader.windowID(of: window),
            pid: pid,
            title: reader.value(kAXTitleAttribute, of: window) ?? "",
            frame: frame,
            isMinimized: reader.value(kAXMinimizedAttribute, of: window) ?? false,
            subrole: reader.value(kAXSubroleAttribute, of: window),
            isFullScreen: reader.value(Self.fullScreenAttribute, of: window) ?? false)
        return reader.timedOut ? nil : info
    }

    /// Badge labels from the Dock's AX tree, keyed by bundle ID. The Dock is a
    /// regular AX target under the existing Accessibility permission. Any
    /// failure yields an empty/partial map and never blocks window tracking,
    /// and a Dock that stops answering is parked like any other app.
    private func dockBadges() -> [String: String] {
        guard let dock = NSRunningApplication
            .runningApplications(withBundleIdentifier: "com.apple.dock").first,
              cooldowns.allows(pid: dock.processIdentifier)
        else { return [:] }
        let pid = dock.processIdentifier
        let dockElement = AXUIElement.application(pid: pid)
        var reader = AXReader()
        let lists: [AXUIElement] = reader.value(kAXChildrenAttribute, of: dockElement) ?? []
        var badges: [String: String] = [:]
        for list in lists {
            let items: [AXUIElement] = reader.value(kAXChildrenAttribute, of: list) ?? []
            for item in items {
                guard let subrole: String = reader.value(kAXSubroleAttribute, of: item),
                      subrole == "AXApplicationDockItem",
                      let label: String = reader.value("AXStatusLabel", of: item),
                      !label.isEmpty,
                      let url: URL = reader.value(kAXURLAttribute, of: item),
                      let bundleID = Bundle(url: url)?.bundleIdentifier
                else { continue }
                badges[bundleID] = label
            }
        }
        cooldowns.note(reader.outcome, pid: pid)
        return badges
    }
}
