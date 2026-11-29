import Foundation

/// Feedback by email.
///
/// WiBar has no analytics and makes no network calls of its own, so feedback
/// goes through the user's own mail app. The Feedback pane shows the support
/// address, what a useful report contains, and a system-information block the
/// user can copy or have prefilled into a new email. Everything here is pure
/// so the exact text that ends up in that email is unit-tested; collecting
/// the facts lives in `FeedbackDiagnostics`.
enum Feedback {
    static let supportEmail = "new.wave.software@pm.me"
    static let emailSubject = "WiBar feedback"

    /// The non-identifying facts the system-information block lists.
    /// Collected by the system layer (`FeedbackDiagnostics.current()`); kept
    /// as plain data here so the rendering is testable.
    struct Diagnostics: Equatable, Sendable {
        var appVersion: String
        var buildNumber: String
        var systemVersion: String
        var hardwareModel: String
        var architecture: String
        var accessibilityGranted: Bool
        var displays: [Display]
        var languageCode: String
        /// WiBar settings the user has changed from their defaults, as
        /// `key = value`, sorted by key.
        var settings: [Setting]
    }

    struct Display: Equatable, Sendable {
        var width: Int
        var height: Int
        var scale: Double
        var isMain: Bool
    }

    struct Setting: Equatable, Sendable {
        var key: String
        var value: String
    }

    /// Shown verbatim in the Feedback pane, so what the user reads is exactly
    /// what gets copied or put into the email.
    static func diagnosticsText(_ d: Diagnostics) -> String {
        var lines = [
            "WiBar: \(d.appVersion) (\(d.buildNumber))",
            "macOS: \(d.systemVersion)",
            "Mac: \(d.hardwareModel) (\(d.architecture))",
            "Accessibility: \(d.accessibilityGranted ? "granted" : "not granted")",
            "Displays: \(d.displays.count)",
        ]
        for (index, display) in d.displays.enumerated() {
            lines.append("  \(index + 1). " + displayText(display))
        }
        lines.append("Language: \(d.languageCode)")
        if d.settings.isEmpty {
            lines.append("Settings: defaults")
        } else {
            lines.append("Settings:")
            lines += d.settings.map { "  \($0.key) = \($0.value)" }
        }
        return lines.joined(separator: "\n")
    }

    static func displayText(_ display: Display) -> String {
        let scale = display.scale.rounded() == display.scale
            ? String(Int(display.scale)) : String(display.scale)
        return "\(display.width)×\(display.height) @\(scale)x" + (display.isMain ? " (main)" : "")
    }

    /// Body of the prefilled email: a short fill-in template in the user's
    /// language, then the system information.
    static func emailBody(_ diagnostics: Diagnostics, language: AppLanguage.Resolved) -> String {
        """
        \(language[.feedbackTemplateWhatHappened])


        \(language[.feedbackTemplateExpected])


        \(language[.feedbackTemplateSteps])
        1.


        \(language[.feedbackTemplateHowOften])


        — \(language[.feedbackSystemInfo]) —
        \(diagnosticsText(diagnostics))
        """
    }

    /// `mailto:` link with subject and body. Every character outside the
    /// RFC 3986 unreserved set is percent-encoded (`URLComponents` would leave
    /// `&`, `=` and `+` alone, which mail apps then misparse).
    static func mailtoURL(_ diagnostics: Diagnostics, language: AppLanguage.Resolved) -> URL? {
        let subject = encode(emailSubject)
        let body = encode(emailBody(diagnostics, language: language))
        return URL(string: "mailto:\(supportEmail)?subject=\(subject)&body=\(body)")
    }

    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")

    static func encode(_ string: String) -> String {
        string.addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
    }
}
