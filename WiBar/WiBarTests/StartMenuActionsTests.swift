import Foundation
import Testing
@testable import WiBar

/// A throwaway defaults domain per test, so cases can't see each other's
/// writes and the developer's real prefs are never touched.
private func scratchDefaults() -> UserDefaults {
    let suite = "StartMenuActionsTests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

struct StartMenuActionsTests {
    @Test func autoHideTogglesFromUnsetKey() {
        let defaults = scratchDefaults()
        StartMenuActions(defaults: defaults).toggleAutoHide()
        #expect(defaults.integer(forKey: BarAutoHide.storageKey)
                == BarAutoHide.off.toggledAllDisplays().rawValue)
    }

    @Test func autoHideRoundTripsBackToOff() {
        let defaults = scratchDefaults()
        let actions = StartMenuActions(defaults: defaults)
        actions.toggleAutoHide()
        actions.toggleAutoHide()
        #expect(defaults.integer(forKey: BarAutoHide.storageKey)
                == BarAutoHide.off.rawValue)
    }

    @Test func autoHideTreatsGarbageRawValueAsOff() {
        let defaults = scratchDefaults()
        defaults.set(9999, forKey: BarAutoHide.storageKey)
        StartMenuActions(defaults: defaults).toggleAutoHide()
        #expect(defaults.integer(forKey: BarAutoHide.storageKey)
                == BarAutoHide.off.toggledAllDisplays().rawValue)
    }

    @Test func barSizeTogglesFromUnsetKey() {
        let defaults = scratchDefaults()
        StartMenuActions(defaults: defaults).toggleBarSize()
        #expect(defaults.integer(forKey: BarScale.storageKey)
                == BarScale.default.toggledCompact().rawValue)
    }

    @Test func barSizeRoundTripsBackToDefault() {
        let defaults = scratchDefaults()
        let actions = StartMenuActions(defaults: defaults)
        actions.toggleBarSize()
        actions.toggleBarSize()
        #expect(defaults.integer(forKey: BarScale.storageKey)
                == BarScale.default.rawValue)
    }

    @Test func barSizeTreatsGarbageRawValueAsDefault() {
        let defaults = scratchDefaults()
        defaults.set(-7, forKey: BarScale.storageKey)
        StartMenuActions(defaults: defaults).toggleBarSize()
        #expect(defaults.integer(forKey: BarScale.storageKey)
                == BarScale.default.toggledCompact().rawValue)
    }
}
