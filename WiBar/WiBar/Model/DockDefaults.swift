/// The Dock settings WiBar applies once, the first time it starts: a hidden
/// Dock that waits half a second before sliding in, so it stays out of the bar's
/// way. Later changes, in WiBar's settings or System Settings, are kept.
enum DockDefaults {
    /// The WiBar preference recording that the defaults were applied.
    static let appliedStorageKey = "dockDefaultsApplied"

    static let autoHide = true
    static let revealDelay = DockRevealDelay.halfSecond

    /// What to write to the Dock; a nil field is left as it is.
    struct Changes: Equatable {
        var autoHide: Bool?
        var revealDelaySeconds: Double?

        var isEmpty: Bool { autoHide == nil && revealDelaySeconds == nil }
    }

    /// Automatic hiding is turned on unless it already is. The delay is only
    /// written when the Dock has none stored, so a delay the user chose stays.
    static func changes(alreadyApplied: Bool, dockAutoHide: Bool?, dockDelay: Double?) -> Changes {
        guard !alreadyApplied else { return Changes() }
        return Changes(
            autoHide: DockAutoHide.isOn(dockValue: dockAutoHide) == autoHide ? nil : autoHide,
            revealDelaySeconds: dockDelay == nil ? revealDelay.seconds : nil)
    }
}
