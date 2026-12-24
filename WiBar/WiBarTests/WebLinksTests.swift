import Foundation
import Testing
@testable import WiBar

struct WebLinksTests {
    @Test func websiteFollowsTheLanguage() {
        #expect(WebLinks.website(.english).absoluteString == "https://new-wave-software.github.io/WiBar/")
        #expect(WebLinks.website(.japanese).absoluteString == "https://new-wave-software.github.io/WiBar/ja/")
    }

    @Test func searchFindsTheLinksInGeneral() {
        #expect(SettingsPaneID.general.matches("latest version", .english))
        #expect(SettingsPaneID.general.matches("最新バージョン", .japanese))
    }
}
