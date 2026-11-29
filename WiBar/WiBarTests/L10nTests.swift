import Testing
@testable import WiBar

struct L10nTests {

    @Test func everyKeyHasBothTranslations() {
        for key in L10n.Key.allCases {
            #expect(!L10n.string(key, .english).isEmpty)
            #expect(!L10n.string(key, .japanese).isEmpty)
        }
    }

    @Test func lookupFollowsLanguage() {
        #expect(L10n.string(.general, .english) == "General")
        #expect(L10n.string(.general, .japanese) == "一般")
        #expect(L10n.string(.quitWiBar, .english) == "Quit WiBar")
        #expect(L10n.string(.quitWiBar, .japanese) == "WiBar を終了")
    }

    @Test func subscriptMatchesStringLookup() {
        let lang = AppLanguage.Resolved.japanese
        #expect(lang[.settings] == L10n.string(.settings, .japanese))
    }

    @Test func quitAppEmbedsAppName() {
        #expect(L10n.quitApp("Safari", .english) == "Quit Safari")
        #expect(L10n.quitApp("Safari", .japanese) == "Safari を終了")
    }

    @Test func versionEmbedsVersion() {
        #expect(L10n.version("1.2", .english) == "Version 1.2")
        #expect(L10n.version("1.2", .japanese) == "バージョン 1.2")
    }
}
