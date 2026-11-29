import Foundation

/// The start menu's toggle actions, lifted out of the view so the
/// read-modify-write against `UserDefaults` can be tested. Each enum's
/// own toggle rule stays on the enum; this type only owns storage.
struct StartMenuActions {
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// "Hide WiBar": flips auto-hide across all displays. An unset or
    /// unrecognized stored value reads as `.off`.
    func toggleAutoHide() {
        let current = BarAutoHide(
            rawValue: defaults.integer(forKey: BarAutoHide.storageKey)) ?? .off
        defaults.set(current.toggledAllDisplays().rawValue,
                     forKey: BarAutoHide.storageKey)
    }

    /// "Toggle bar size": flips between the default and compact bar scale.
    /// An unset or unrecognized stored value reads as `.default`.
    func toggleBarSize() {
        let current = BarScale(
            rawValue: defaults.integer(forKey: BarScale.storageKey)) ?? .default
        defaults.set(current.toggledCompact().rawValue,
                     forKey: BarScale.storageKey)
    }
}
