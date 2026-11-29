import Foundation

extension AppLanguage {
    /// The language currently in effect, resolving a stored "System" against
    /// the user's macOS language order. SwiftUI views instead resolve from
    /// their `@AppStorage` raw value so they re-render on change; this is for
    /// AppKit call sites.
    static var current: Resolved {
        resolve(storedRaw: UserDefaults.standard.integer(forKey: storageKey),
                preferredLanguageCodes: Locale.preferredLanguages)
    }
}
