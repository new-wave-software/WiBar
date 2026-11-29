import Testing
@testable import WiBar

struct AppLanguageTests {

    @Test func rawValuesAreStable() {
        #expect(AppLanguage.system.rawValue == 0)
        #expect(AppLanguage.english.rawValue == 1)
        #expect(AppLanguage.japanese.rawValue == 2)
    }

    @Test func unsetDefaultsDecodeToSystem() {
        // UserDefaults.integer returns 0 when unset.
        #expect(AppLanguage(rawValue: 0) == .system)
    }

    @Test func explicitChoiceWinsOverSystemLanguage() {
        #expect(AppLanguage.resolve(storedRaw: AppLanguage.english.rawValue,
                                    preferredLanguageCodes: ["ja-JP"]) == .english)
        #expect(AppLanguage.resolve(storedRaw: AppLanguage.japanese.rawValue,
                                    preferredLanguageCodes: ["en-US"]) == .japanese)
    }

    @Test func systemFollowsFirstPreferredLanguage() {
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: ["ja-JP", "en-US"]) == .japanese)
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: ["ja"]) == .japanese)
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: ["en-US", "ja-JP"]) == .english)
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: ["de-DE"]) == .english)
    }

    @Test func systemWithNoPreferredLanguagesFallsBackToEnglish() {
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: []) == .english)
    }

    @Test func unknownStoredRawResolvesLikeSystem() {
        #expect(AppLanguage.resolve(storedRaw: 99, preferredLanguageCodes: ["ja-JP"]) == .japanese)
        #expect(AppLanguage.resolve(storedRaw: 99, preferredLanguageCodes: ["en-US"]) == .english)
    }

    /// "jam" is not Japanese; only exact "ja" or a "ja-" region counts.
    @Test func japanesePrefixRequiresLanguageBoundary() {
        #expect(AppLanguage.resolve(storedRaw: 0, preferredLanguageCodes: ["jam"]) == .english)
    }
}
