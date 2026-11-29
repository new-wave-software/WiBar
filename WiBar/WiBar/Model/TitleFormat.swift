import Foundation

/// How a tab's label is composed from the window title and the app name.
/// Raw values are persisted in UserDefaults under `storageKey`.
/// Where a too-long tab label is elided. The UI layer maps this to a
/// SwiftUI truncation mode; the model stays SwiftUI-free.
/// Raw values are persisted in UserDefaults under `storageKey`.
enum TitleTruncation: String, CaseIterable, Sendable {
    case middle  // "Name…json" — keeps the ending
    case end     // "Name…" — keeps only the beginning (default)

    static let storageKey = "titleTruncation"
    static let `default` = TitleTruncation.end
}

enum TitleStyle: String, CaseIterable, Sendable {
    case titleOnly    // title with a trailing "<sep><appName>" stripped (default)
    case rawTitle     // title exactly as the app reports it
    case appAndTitle  // "AppName — Title"
    case appOnly      // just the app name

    static let storageKey = "titleStyle"

    func display(title: String, appName: String) -> String {
        switch self {
        case .titleOnly:
            return Self.stripped(title, appName: appName)
        case .rawTitle:
            return title.isEmpty ? appName : title
        case .appAndTitle:
            let stripped = Self.stripped(title, appName: appName)
            return stripped == appName ? appName : "\(appName) — \(stripped)"
        case .appOnly:
            return appName
        }
    }

    private static let separators = [" - ", " – ", " — ", " | "]

    /// Title with its "<sep><appName>" segment removed. The app name must be
    /// a whole segment — at the very end, or followed by another separator
    /// (Chrome appends the profile: "Docs - Google Chrome – Work" becomes
    /// "Docs – Work"). The rightmost such segment wins. Never empty: falls
    /// back to the app name when the title is empty or strips to nothing.
    private static func stripped(_ title: String, appName: String) -> String {
        let title = normalized(title)
        let appName = normalized(appName)
        guard !appName.isEmpty else { return title }
        var best: Range<String.Index>?
        for sep in separators {
            var searchEnd = title.endIndex
            while let found = title.range(of: sep + appName, options: .backwards,
                                          range: title.startIndex..<searchEnd) {
                let rest = title[found.upperBound...]
                if rest.isEmpty || separators.contains(where: rest.hasPrefix) {
                    if best.map({ found.lowerBound > $0.lowerBound }) ?? true { best = found }
                    break
                }
                searchEnd = title.index(before: found.upperBound)
            }
        }
        guard let best else { return title.isEmpty ? appName : title }
        let result = title.replacingCharacters(in: best, with: "")
        return result.isEmpty ? appName : result
    }

    /// Drops invisible characters that defeat matching — Edge reports its
    /// name as "Microsoft\u{200B} Edge" in window titles — and turns
    /// no-break spaces into plain ones.
    private static func normalized(_ text: String) -> String {
        var scalars = String.UnicodeScalarView()
        for scalar in text.unicodeScalars {
            switch scalar {
            case "\u{200B}", "\u{200E}", "\u{200F}", "\u{2060}", "\u{FEFF}": continue
            case "\u{00A0}", "\u{202F}": scalars.append(" ")
            default: scalars.append(scalar)
            }
        }
        return String(scalars)
    }
}
