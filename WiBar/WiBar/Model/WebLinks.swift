import Foundation

/// WiBar's pages on the web. The app never connects to them itself: Settings
/// offers them as links, and a click opens the user's browser.
enum WebLinks {
    /// Always leads to the newest published version.
    static let latestRelease = URL(string: "https://github.com/new-wave-software/WiBar/releases/latest")!

    static func website(_ language: AppLanguage.Resolved) -> URL {
        switch language {
        case .english: URL(string: "https://new-wave-software.github.io/WiBar/")!
        case .japanese: URL(string: "https://new-wave-software.github.io/WiBar/ja/")!
        }
    }
}
