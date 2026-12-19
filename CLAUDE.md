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

# Release DMG -> dist/WiBar-<version>.dmg. Developer ID signed and notarized, or not made:
# needs SIGN_ID (a "Developer ID Application" identity) and NOTARY_PROFILE, from the
# environment or Config/Local.env, and refuses to start without both.
./scripts/make-dmg.sh
./scripts/make-dmg.sh --dev           # local use only, no Developer ID -> dist/WiBar-<version>-dev.dmg
./scripts/make-dmg.sh --skip-build    # repackage dist/WiBar.app (combines with --dev)
```

End-to-end tests run in a throwaway VM, never on this Mac (needs [Tart](https://tart.run): `brew install openai/tools/tart`):

```bash
./scripts/e2e-image.sh                # once (and after an Xcode update, with --force): build the VM image "wibar-e2e"
./scripts/e2e.sh                      # build, clone the image, run all of WiBarUITests in the clone, delete it
./scripts/e2e.sh ClickBehaviorTests   # one suite; Suite/testName for one test
./scripts/e2e.sh --gui --keep         # show the VM's screen; leave the VM running afterwards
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

## End-to-end tests

`WiBarUITests/` (scheme `WiBarE2E`) drives the real app through its accessibility tree with XCUITest — XCTest, since Swift Testing cannot automate UI. The tests kill WiBar, wipe its preferences and take over keyboard and mouse, so every one is skipped unless `WIBAR_E2E_ROOT` is set, which only `E2E/guest-run.sh` does inside the VM. Never run this scheme on the host.

- **Flow:** `scripts/e2e.sh` builds on the host (ad hoc signed), stages into `build/e2e/stage` (shared into the VM), clones the image, and runs `E2E/guest-run.sh` in the clone over SSH. Results land in `build/e2e/results/` (`result.xcresult` holds a screenshot of every failure).
- **Accessibility grant:** the image holds a self-signed certificate ("WiBar E2E") and a grant made to a WiBar signed with it (`ProvisioningTests`, run by `scripts/e2e-image.sh`, flips the switch in System Settings). `guest-run.sh` re-signs every build with that certificate, so the grant survives rebuilds. An ad hoc copy, `WiBar-untrusted.app`, is kept for the first-run permission tests.
- **Fixture apps:** `E2E/WindowFixture/main.swift`, compiled into `FixtureA/B/C.app`. A test tells one what to do with its windows (`FixtureApp`: distributed notifications) and reads back what really happened (`/tmp/wibar-e2e/<id>.json`). Assert real effects through the fixture, what the bar shows through `WiBar.tab(_:)`, and which window is in front of which through `Desktop.stackedTitles(of:)` (the window server's order, matched to the window numbers the fixtures report).
- **App side:** the only hooks are accessibility identifiers, defined in `Model/AccessibilityID.swift`; a window tab's identifier carries `.focused` / `.minimized`. The tests' copy lives in `WiBarUITests/Support/WiBarApp.swift` — keep the two in step.
- **Second monitor:** a VM has one display; `SecondDisplay` starts `E2E/VirtualDisplay/main.m`, which attaches a virtual one through the private `CGVirtualDisplay` API. Test tooling only, never part of the app.

Rules the tests depend on (each one cost a failed run to learn):

- Click WiBar's panels with `Pointer.click` / `Pointer.rightClick`, never `element.click()`: XCUITest activates the element's app first, and a tab click on the *focused* window minimizes it — after an activation it is no longer focused.
- Start apps with `E2E.open` (as `WiBar.launch` and `FixtureApp.launch` do): LaunchServices hands the opened app the opener's environment, and with the runner's XCTest variables WiBar takes itself for a unit-test host and does not start.
- Windows that appear together are listed in stacking order; when a test asserts tab order, open them with `launchFixture(_:windowsInOrder:)`.
- What a tab click does depends on live focus, so say which outcome a click is meant to have: `clickToFocus` / `clickToMinimize` / `clickToRestore` (`E2ETestCase`) check the state before the click and wait for the window and the bars after it. To put one app's window in front of another app's, click its tab — that brings forward that window alone — and check the result with `expectStack`.
- XCUITest cannot hold a modifier down across a key press in a way the event tap sees, so the switcher overlay (⌘ held) is not covered; a quick ⌘Tab is.
- `build_and_stage` empties the staging folder but never replaces it: a running VM holds that folder, and a replaced one is a dead mount.

## Hard constraints

- **Coordinates:** all model/logic code uses Cocoa coordinates (bottom-left origin). CG/AX top-left rects are flipped at the source layer via `flippedToCocoa(primaryScreenHeight:)` and never leak past `SystemWindowSource`.
- **Private API:** exactly one is allowed in the app — `_AXUIElementGetWindow`, declared once in `AXHelpers.swift`. No others. (`E2E/VirtualDisplay`, test tooling that only ever runs in the test VM, uses `CGVirtualDisplay`; it is not built into any app target.)
- **AX timeouts:** AX is synchronous IPC on the main thread, and the SDK applies a messaging timeout only to the exact element it was set on. All AX calls therefore go through `AXHelpers.swift`, which bounds every element it creates or reads (`AXUIElement.messagingTimeout`); never call `AXUIElementCreate*`/`Copy*`/`Set*`/`PerformAction` elsewhere. Call sites skip a pid that `AXCooldowns.shared` has parked and report every outcome back to it; multi-request reads of one app use `AXReader`, which stops at the first timeout. An app answers nothing for the ~0.5 s one of its windows animates into or out of the Dock, and a request sent just before the animation can be accepted and then dropped: code that minimizes or restores a window announces it (`AXCooldowns.noteAnimating`, as `WindowActions` does) and sends follow-ups only after the pause. Decisions on a click (minimize vs. focus) use live AX state, not the tracked flags, which lag.
- **Permissions:** one TCC permission total (Accessibility). Window titles are always read via AX, never via CG — CG titles would require Screen Recording.
- **App Sandbox stays OFF** (AX requirement).
- **Project file:** uses filesystem-synchronized groups (objectVersion 77) — creating/deleting a file on disk under `WiBar/`, `WiBarTests/` or `WiBarUITests/` updates the target automatically. Never edit `project.pbxproj` to add files; only edit it for build settings.

## Testing the app live — gotchas

- The app is ad-hoc signed, so **every rebuild revokes the Accessibility grant**; it must be re-enabled in System Settings → Privacy & Security → Accessibility after each rebuild.
- Always launch via `open path/to/WiBar.app`, never by running the binary from a terminal — a terminal-launched binary inherits the shell's Accessibility trust, which masks the untrusted first-run path (this hid a real permission-window crash once).
- On macOS 26, `NSHostingView` must not drive fixed window sizing (`sizingOptions = []` on the permission window) or AppKit's constraint-loop guard crashes the app.
- The bundle ID is `com.new-wave-software.WiBar`. If a sandbox container for it ever exists (`~/Library/Containers/com.new-wave-software.WiBar/`), `defaults write com.new-wave-software.WiBar …` silently targets that container, which the non-sandboxed app never reads. To seed prefs the app will actually see, write by path: `defaults write ~/Library/Preferences/com.new-wave-software.WiBar <key> …`.
