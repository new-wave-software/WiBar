import SwiftUI

/// Resolves the app language from its stored setting and re-renders the view
/// when it changes. Replaces the `@AppStorage` + `AppLanguage.resolve`
/// boilerplate previously repeated in every view:
///
///     @CurrentLanguage private var lang
///     Text(lang[.settings])
@propertyWrapper
struct CurrentLanguage: DynamicProperty {
    @AppStorage(AppLanguage.storageKey) private var languageRaw = AppLanguage.system.rawValue

    var wrappedValue: AppLanguage.Resolved {
        AppLanguage.resolve(storedRaw: languageRaw,
                            preferredLanguageCodes: Locale.preferredLanguages)
    }
}
