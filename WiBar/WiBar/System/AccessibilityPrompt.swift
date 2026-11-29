import AppKit
import ApplicationServices

/// Asks for Accessibility trust and opens the System Settings pane where
/// the user grants it. Both halves are needed: the API prompt registers the
/// app in the list, the deep link takes the user to the checkbox.
enum AccessibilityPrompt {
    static func request() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
