import AppKit
import ApplicationServices

/// Reads where the Dock's icon strip currently sits, for the bar layout that
/// wraps around it. The strip is the Dock application's one `AXList` child;
/// its frame is the only public way to learn the Dock's width.
@MainActor
enum DockFrameSource {
    private static let dockBundleID = "com.apple.dock"
    private static let listRole = "AXList"

    /// The strip's frame in Cocoa coordinates. Nil when the Dock is not
    /// running (it is restarting), is parked after a timeout, or did not
    /// answer. A hidden Dock still answers, with a frame off the screen.
    static func frame() -> CGRect? {
        let cooldowns = AXCooldowns.shared
        guard let pid = NSRunningApplication
            .runningApplications(withBundleIdentifier: dockBundleID).first?.processIdentifier,
              cooldowns.allows(pid: pid) else { return nil }
        let primaryHeight = NSScreen.screens.first?.frame.height ?? 0
        var reader = AXReader()
        let raw: CFTypeRef? = reader.value(kAXChildrenAttribute, of: AXUIElement.application(pid: pid))
        var frame: CGRect?
        for child in raw as? [AXUIElement] ?? [] {
            let role: String? = reader.value(kAXRoleAttribute, of: child)
            guard role == listRole else { continue }
            if let origin = reader.point(kAXPositionAttribute, of: child),
               let size = reader.size(kAXSizeAttribute, of: child) {
                frame = CGRect(origin: origin, size: size)
                    .flippedToCocoa(primaryScreenHeight: primaryHeight)
            }
            break
        }
        cooldowns.note(reader.outcome, pid: pid)
        return frame
    }
}
