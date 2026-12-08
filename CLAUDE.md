# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

WiBar is a taskbar for macOS: one always-on-top bar per monitor listing that monitor's individual windows (not apps), with click-to-focus/minimize, a right-click menu, pinned apps, a Start menu and a Settings window. It is a background agent app (`LSUIElement`, menu-bar item only), Swift 5, SwiftUI + AppKit, distributed outside the App Store because the Accessibility API requires the sandbox to be OFF.

The Xcode project lives one level below the repo root, in `WiBar/` — run all build, test and script commands from there.

## Commands

Run from `WiBar/` (the Xcode project directory):

```bash
# Build
xcodebuild -project WiBar.xcodeproj -scheme WiBar -configuration Debug build -quiet

# Unit tests (expect "** TEST SUCCEEDED **")
xcodebuild test -project WiBar.xcodeproj -scheme WiBar -destination 'platform=macOS' -only-testing:WiBarTests -quiet

# Single test suite / single test
xcodebuild test -project WiBar.xcodeproj -scheme WiBar -destination 'platform=macOS' -only-testing:WiBarTests/WindowMergeTests -quiet
xcodebuild test -project WiBar.xcodeproj -scheme WiBar -destination 'platform=macOS' -only-testing:WiBarTests/WindowMergeTests/focusedWindowIsMarked -quiet

# Release build packaged as a drag-to-Applications DMG -> dist/WiBar-<version>.dmg
./scripts/make-dmg.sh                 # optional: SIGN_ID=… NOTARY_PROFILE=… for Developer ID signing
./scripts/make-dmg.sh --skip-build    # repackage dist/WiBar.app
```

Unit tests use **Swift Testing** (`import Testing`, `@Test`, `#expect`), not XCTest. Shared test fixtures live in `WiBarTests/WindowMergeTests.swift` (`enum Fix` — two synthetic screens, fake apps, snapshot builders) and are reused across test files in the module.

## Local config files (git-ignored)

The app's Info.plist is fully generated from build settings (`GENERATE_INFOPLIST_FILE` + `INFOPLIST_KEY_*`); there is no Info.plist file to maintain.

- `Config/Local.xcconfig` — optional, sets `DEVELOPMENT_TEAM`. A fresh clone builds without it (ad-hoc signed). It is pulled in by `Config/Signing.xcconfig` (the base configuration), which keeps the Team ID out of the repo.
- `docs/` (specs, plans) and `dist/` are also ignored.

## Architecture

Data flow: `WindowEventMonitor → WindowTracker.refresh() → WindowMerge.merge() → per-screen filter → BarView → WindowActions → AX`.

- **`WiBar/Model/`** — pure, fully unit-tested value types and logic (one test file per type in `WiBarTests/`). No AppKit/AX imports. Besides window merging this holds all settings enums (bar style/scale/tint/auto-hide, start-menu mode/position, language, appearance), pin logic, grouping, overflow, geometry and `L10n` strings. `WindowMerge.merge(snapshot:previous:)` does filtering (layer 0, ≥50×50, regular apps only), AX-title resolution, monitor attribution (screen holding the window's top-left corner, majority overlap if the corner is offscreen; minimized windows follow their AX restore frame, falling back to their last known screen), focus marking, and stable per-screen ordering (survivors keep position, new windows append; title changes never reorder).
- **`WiBar/System/`** — impure system layer, no unit tests. `SystemWindowSource` implements the `WindowSource` protocol by combining `CGWindowListCopyWindowInfo` (visible windows, current Space) with per-app AX trees (titles, minimized windows, focus). `WindowTracker` (`@Observable @MainActor`) is the single source of truth; the injectable `WindowSource` protocol is what makes tracker/merge logic testable with fakes. `WindowEventMonitor` feeds refreshes from NSWorkspace notifications + per-app `AXObserver`s + a 1.5 s fallback timer, all debounced (~100 ms) through `Debouncer`. `WindowActions` are failable AX wrappers that degrade to plain app activation. `FeedbackDiagnostics` gathers the non-identifying system info shown in the Feedback pane. The app makes no network calls: feedback goes to `Feedback.supportEmail` through the user's own mail app (`mailto:` prefilled with a template + that system info); no analytics.
- **Window switcher and tiling** — `SwitcherEventTap` is one active keyboard event tap on its own thread (Accessibility is enough for it; no Input Monitoring). It consults the pure `SwitcherKeyMachine`/`TileKeyMachine` under a lock and forwards actions to the main thread: `SwitcherController` shows the MRU-ordered (`WindowMRU`) switcher panel, `TileHotkeyController` handles the tiling shortcuts. `TileManager` applies slot frames from `Tiling` through `WindowActions` and keeps the ledger the bars read to draw a display's tile group. `DockPreferences` writes the Dock's minimize-effect preference and restarts the Dock.
- **`WiBar/UI/`** — `BarController` owns one borderless non-activating `BarPanel` (NSPanel, `.statusBar` level) per screen, rebuilt on screen-parameter changes and bar-height changes; each hosts a SwiftUI `BarView` filtered by `screenID`. `StartMenuController`/`StartMenuPanel` host the Start menu; `SettingsView` hosts the settings panes. Reusable views live in `UI/Components/{Bar,StartMenu,Settings,Permission,Shared}`. `AppDelegate` gates startup on `AXIsProcessTrusted()` and owns tracker/monitor/controller; it skips startup entirely under XCTest (unit tests host this app).

## Hard constraints

- **Coordinates:** all model/logic code uses Cocoa coordinates (bottom-left origin). CG/AX top-left rects are flipped at the source layer via `flippedToCocoa(primaryScreenHeight:)` and never leak past `SystemWindowSource`.
- **Private API:** exactly one is allowed — `_AXUIElementGetWindow`, declared once in `AXHelpers.swift`. No others.
- **AX timeouts:** AX is synchronous IPC on the main thread, and the SDK applies a messaging timeout only to the exact element it was set on. All AX calls therefore go through `AXHelpers.swift`, which bounds every element it creates or reads (`AXUIElement.messagingTimeout`); never call `AXUIElementCreate*`/`Copy*`/`Set*`/`PerformAction` elsewhere. Call sites skip a pid that `AXCooldowns.shared` has parked and report every outcome back to it; multi-request reads of one app use `AXReader`, which stops at the first timeout. An app answers nothing for the ~0.5 s one of its windows animates into or out of the Dock, and a request sent just before the animation can be accepted and then dropped: code that minimizes or restores a window announces it (`AXCooldowns.noteAnimating`, as `WindowActions` does) and sends follow-ups only after the pause. Decisions on a click (minimize vs. focus) use live AX state, not the tracked flags, which lag.
- **Permissions:** one TCC permission total (Accessibility). Window titles are always read via AX, never via CG — CG titles would require Screen Recording.
- **App Sandbox stays OFF** (AX requirement).
- **Project file:** uses filesystem-synchronized groups (objectVersion 77) — creating/deleting a file on disk under `WiBar/` or `WiBarTests/` updates the target automatically. Never edit `project.pbxproj` to add files; only edit it for build settings.

## Testing the app live — gotchas

- The app is ad-hoc signed, so **every rebuild revokes the Accessibility grant**; it must be re-enabled in System Settings → Privacy & Security → Accessibility after each rebuild.
- Always launch via `open path/to/WiBar.app`, never by running the binary from a terminal — a terminal-launched binary inherits the shell's Accessibility trust, which masks the untrusted first-run path (this hid a real permission-window crash once).
- On macOS 26, `NSHostingView` must not drive fixed window sizing (`sizingOptions = []` on the permission window) or AppKit's constraint-loop guard crashes the app.
- The bundle ID is `com.new-wave-software.WiBar`. If a sandbox container for it ever exists (`~/Library/Containers/com.new-wave-software.WiBar/`), `defaults write com.new-wave-software.WiBar …` silently targets that container, which the non-sandboxed app never reads. To seed prefs the app will actually see, write by path: `defaults write ~/Library/Preferences/com.new-wave-software.WiBar <key> …`.
