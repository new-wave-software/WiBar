import Foundation
import Testing
@testable import WiBar

struct FeedbackTests {
    private let details = Feedback.Diagnostics(
        appVersion: "1.0", buildNumber: "12", systemVersion: "26.1.0",
        hardwareModel: "Mac16,10", architecture: "Apple silicon",
        accessibilityGranted: true,
        displays: [
            Feedback.Display(width: 1512, height: 982, scale: 2, isMain: true),
            Feedback.Display(width: 2560, height: 1440, scale: 1, isMain: false),
        ],
        languageCode: "en (system)",
        settings: [Feedback.Setting(key: "barStyle", value: "0"),
                   Feedback.Setting(key: "pinnedApps", value: "3")])

    @Test func diagnosticsBlockListsExactlyTheDocumentedFields() {
        #expect(Feedback.diagnosticsText(details) == """
        WiBar: 1.0 (12)
        macOS: 26.1.0
        Mac: Mac16,10 (Apple silicon)
        Accessibility: granted
        Displays: 2
          1. 1512×982 @2x (main)
          2. 2560×1440 @1x
        Language: en (system)
        Settings:
          barStyle = 0
          pinnedApps = 3
        """)
    }

    @Test func untouchedSettingsSayDefaults() {
        var d = details
        d.settings = []
        d.accessibilityGranted = false
        let text = Feedback.diagnosticsText(d)
        #expect(text.contains("Settings: defaults"))
        #expect(text.contains("Accessibility: not granted"))
    }

    @Test func fractionalScaleIsKept() {
        #expect(Feedback.displayText(Feedback.Display(width: 1920, height: 1080,
                                                      scale: 1.5, isMain: false))
                == "1920×1080 @1.5x")
    }

    @Test func emailBodyEndsWithTheSystemInformation() {
        let body = Feedback.emailBody(details, language: .english)
        #expect(body.hasPrefix("What happened:"))
        #expect(body.hasSuffix(Feedback.diagnosticsText(details)))
    }

    @Test func emailBodyTemplateIsLocalized() {
        let body = Feedback.emailBody(details, language: .japanese)
        #expect(body.hasPrefix("起きたこと："))
    }

    @Test func mailtoTargetsTheSupportAddress() throws {
        let url = try #require(Feedback.mailtoURL(details, language: .english))
        #expect(url.scheme == "mailto")
        #expect(url.absoluteString.hasPrefix("mailto:new.wave.software@pm.me?subject=WiBar%20feedback&body="))
    }

    @Test func mailtoBodyRoundTrips() throws {
        let url = try #require(Feedback.mailtoURL(details, language: .english))
        let body = try #require(url.absoluteString.components(separatedBy: "&body=").last)
        #expect(body.removingPercentEncoding == Feedback.emailBody(details, language: .english))
    }

    @Test func reservedCharactersAreEncoded() {
        #expect(Feedback.encode("a&b=c+d ?#") == "a%26b%3Dc%2Bd%20%3F%23")
    }
}
