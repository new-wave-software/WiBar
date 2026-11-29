import AppKit
import ApplicationServices
import Darwin
import Foundation

/// Collects the system information shown in the Feedback pane. Nothing here
/// identifies the user or their content: no window titles, no app names, no
/// serial number, no account — pinned apps are reported as a count only.
@MainActor
enum FeedbackDiagnostics {
    /// Settings worth knowing when reproducing a report. Only keys the user
    /// has actually set are listed; unset ones are at their defaults.
    private static let settingKeys = [
        AppearanceMode.storageKey,
        AppLanguage.storageKey,
        BarStyle.storageKey,
        BarScale.storageKey,
        BarScale.compactOnSecondaryStorageKey,
        BarAutoHide.storageKey,
        BarTint.storageKey,
        MaximizeGuard.disabledStorageKey,
        TitleStyle.storageKey,
        TitleTruncation.storageKey,
        WindowGrouping.alwaysByAppStorageKey,
        BarTooltips.storageKey,
        StartMenuMode.storageKey,
        StartMenuPosition.storageKey,
    ]

    static func current() -> Feedback.Diagnostics {
        let info = Bundle.main.infoDictionary
        let version = ProcessInfo.processInfo.operatingSystemVersion
        return Feedback.Diagnostics(
            appVersion: info?["CFBundleShortVersionString"] as? String ?? "—",
            buildNumber: info?["CFBundleVersion"] as? String ?? "—",
            systemVersion: "\(version.majorVersion).\(version.minorVersion).\(version.patchVersion)",
            hardwareModel: sysctlString("hw.model"),
            architecture: architecture(),
            accessibilityGranted: AXIsProcessTrusted(),
            displays: displays(),
            languageCode: languageCode(),
            settings: settings())
    }

    private static func sysctlString(_ name: String) -> String {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return "—" }
        var bytes = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &bytes, &size, nil, 0) == 0 else { return "—" }
        return String(cString: bytes)
    }

    private static func architecture() -> String {
        #if arch(arm64)
        "Apple silicon"
        #else
        "Intel"
        #endif
    }

    private static func displays() -> [Feedback.Display] {
        let main = NSScreen.main
        return NSScreen.screens.map { screen in
            Feedback.Display(width: Int(screen.frame.width),
                             height: Int(screen.frame.height),
                             scale: Double(screen.backingScaleFactor),
                             isMain: screen == main)
        }
    }

    /// The language WiBar's own UI renders in, plus the raw setting, so a
    /// report can be reproduced with the same strings.
    private static func languageCode() -> String {
        let raw = UserDefaults.standard.integer(forKey: AppLanguage.storageKey)
        let resolved = AppLanguage.resolve(storedRaw: raw,
                                           preferredLanguageCodes: Locale.preferredLanguages)
        let code = resolved == .japanese ? "ja" : "en"
        return raw == AppLanguage.system.rawValue ? "\(code) (system)" : code
    }

    private static func settings() -> [Feedback.Setting] {
        let defaults = UserDefaults.standard
        var result = settingKeys.sorted().compactMap { key -> Feedback.Setting? in
            guard let value = defaults.object(forKey: key) else { return nil }
            return Feedback.Setting(key: key, value: "\(value)")
        }
        let pinCount = PinStore().pins.count
        if pinCount > 0 {
            result.append(Feedback.Setting(key: "pinnedApps", value: "\(pinCount)"))
        }
        return result
    }
}
