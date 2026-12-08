/// Bar size mode chosen in Settings. Raw values match the numbering shown
/// there: 1 = full size, 2 = 2/3 size, 3 = match the Dock's height.
enum BarScale: Int, CaseIterable, Sendable {
    case full = 1
    case compact = 2
    case dock = 3

    /// UserDefaults key; the stored value is the raw Int.
    static let storageKey = "barScaleMode"
    /// Value used when the key is unset (raw 0 is not a valid case).
    static let `default` = BarScale.compact

    /// UserDefaults key (Bool): non-primary displays use the compact height.
    static let compactOnSecondaryStorageKey = "compactOnSecondaryDisplays"
    /// Value used when the key is unset.
    static let compactOnSecondaryDefault = true

    /// Start-menu "Toggle bar size" toggle: compact flips to full, every other
    /// size (full or match-dock) flips to compact.
    func toggledCompact() -> BarScale {
        self == .compact ? .full : .compact
    }

    /// Resolved bar height. `dockHeight` is the measured Dock height, if any;
    /// dock mode falls back to `base` when the Dock is hidden or on a side.
    func height(base: Double, dockHeight: Double?) -> Double {
        switch self {
        case .full: base
        case .compact: (base * 2 / 3).rounded()
        case .dock: dockHeight ?? base
        }
    }
}
