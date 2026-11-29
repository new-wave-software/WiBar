import Foundation

/// Whether hovering a bar button (window tab, pinned app, Start) shows a
/// tooltip. Stored in UserDefaults under `storageKey`.
enum BarTooltips {
    static let storageKey = "showTooltips"
    static let defaultValue = true
}
