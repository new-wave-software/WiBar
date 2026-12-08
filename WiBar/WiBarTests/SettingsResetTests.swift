import Testing
@testable import WiBar

struct SettingsResetTests {

    @Test func keysAreUnique() {
        #expect(Set(SettingsReset.keys).count == SettingsReset.keys.count)
    }

    @Test func coversOptionsFromEveryPane() {
        let keys = Set(SettingsReset.keys)
        #expect(keys.contains(AppLanguage.storageKey))
        #expect(keys.contains(BarStyle.storageKey))
        #expect(keys.contains(TitleStyle.storageKey))
        #expect(keys.contains(SwitcherShortcut.storageKey))
        #expect(keys.contains(TileHotkeys.storageKey))
    }

    @Test func keepsUserContentAndState() {
        let keys = Set(SettingsReset.keys)
        #expect(!keys.contains(TaskbarPins.storageKey))
        #expect(!keys.contains("pinnedAppPaths"))
        #expect(!keys.contains(Tiling.entriesStorageKey))
        #expect(!keys.contains(DockDefaults.appliedStorageKey))
        #expect(!keys.contains(SettingsPaneID.storageKey))
    }
}

/// The values an untouched install (and "Reset All Settings") lands on.
struct SettingsDefaultsTests {

    @Test func barDefaults() {
        #expect(BarStyle.default == .liquidGlass)
        #expect(BarTint.default == 0)
        #expect(BarScale.default == .compact)
        #expect(BarScale.compactOnSecondaryDefault)
        #expect(DockLayout.default == .behind)
    }

    @Test func switcherAndTilingDefaults() {
        #expect(SwitcherShortcut.default == .commandTab)
        #expect(SwitcherScope.default == .currentDisplay)
        #expect(Tiling.enabledDefault)
        #expect(!Tiling.quartersDefault)
        #expect(!Tiling.thirdsDefault)
    }

    @Test func buttonDefaults() {
        #expect(WindowGrouping.alwaysByAppDefault)
        #expect(TitleTruncation.default == .end)
        #expect(BarTooltips.defaultValue)
        #expect(StartMenuMode.resolve(storedRaw: 0, legacyPositionRaw: 0) == .bar)
        #expect(StartMenuPosition.effectiveBarEdge(rawValue: 0) == .left)
    }
}
