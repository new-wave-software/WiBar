/// "Reset all settings": the UserDefaults keys behind every option in the
/// Settings window. Removing them puts each option back on its default,
/// because every reader treats an unset key as the default.
///
/// Deliberately not listed, since they are the user's content or state
/// rather than options: pinned apps (taskbar and Start menu), the tile
/// ledger, the "Dock defaults applied" marker and the last-viewed pane.
/// The Dock's auto-hide and reveal delay live in the Dock's own preferences;
/// the reset puts those back through `DockPreferences.resetToDefaults()`.
/// The minimize effect and launch at login are left as they are.
enum SettingsReset {
    static let keys: [String] = [
        AppLanguage.storageKey,
        AppearanceMode.storageKey,
        BarStyle.storageKey,
        BarTint.storageKey,
        BarScale.storageKey,
        BarScale.compactOnSecondaryStorageKey,
        BarAutoHide.storageKey,
        DockLayout.storageKey,
        MaximizeGuard.disabledStorageKey,
        TitleStyle.storageKey,
        TitleTruncation.storageKey,
        WindowGrouping.alwaysByAppStorageKey,
        BarTooltips.storageKey,
        StartMenuMode.storageKey,
        StartMenuPosition.storageKey,
        WindowSwitcher.enabledStorageKey,
        SwitcherShortcut.storageKey,
        SwitcherScope.storageKey,
        SwitcherHotkey.keyCodeStorageKey,
        SwitcherHotkey.modifiersStorageKey,
        Tiling.enabledStorageKey,
        Tiling.quartersStorageKey,
        Tiling.thirdsStorageKey,
        Tiling.gapStorageKey,
        TileHotkeys.enabledStorageKey,
        TileHotkeys.storageKey,
    ]
}
