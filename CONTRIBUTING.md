# Contributing to WiBar

Bug reports and feature ideas are welcome. Please send them as
[issues](../../issues), not pull requests: We do not accept pull requests,
and ones that are opened will be closed without review. If you've already
worked out a fix, describe it in the issue (a link to your fork or a patch is
fine) and it will be picked up from there.

## Reporting a bug

Open an [issue](../../issues) and include:

- what you were doing and what went wrong
- what you expected instead
- steps to reproduce, and whether it happens every time
- the system information from **Settings → Feedback → Copy System Information**
  (versions, Mac model, display sizes and changed settings; no window titles or
  app names)

A screenshot or short screen recording helps for anything visual. Check that it
shows no window titles you'd rather keep private.

## Suggesting a feature or a change

Open an [issue](../../issues) describing what you'd like WiBar to do and the
problem it solves for you. Suggestions have to fit the
[rules below](#rules-a-change-has-to-follow); for example, anything that needs a
second permission or a network call won't be taken.

## Building and testing

The source is here to read, build and fork.

You need Xcode 26.3 or later and macOS 26.2 or later. Run everything from the
`WiBar/` directory (the one holding `WiBar.xcodeproj`):

```bash
cd WiBar

# Build
xcodebuild -project WiBar.xcodeproj -scheme WiBar -configuration Debug build -quiet

# Unit tests (expect "** TEST SUCCEEDED **")
xcodebuild test -project WiBar.xcodeproj -scheme WiBar -destination 'platform=macOS' -only-testing:WiBarTests -quiet
```

A fresh clone builds ad-hoc signed with no setup. See the README for signing
with your own team and for why the Accessibility grant is revoked after each
ad-hoc rebuild.

### End-to-end tests

`WiBarUITests/` drives the real app — clicks tabs, opens menus, presses the
shortcuts — and checks what happens to real windows. Because those tests take
over the keyboard and mouse and need an Accessibility grant that survives
rebuilds, they run in a throwaway macOS VM, never on your Mac. You need
[Tart](https://tart.run) (`brew install openai/tools/tart`) and about 80 GB of
disk.

```bash
# Once, and again after updating Xcode (add --force): build the VM image.
# Downloads a ~30 GB macOS image the first time and copies your Xcode into it.
./scripts/e2e-image.sh

# Build, run every test in a fresh clone of the image, delete the clone
./scripts/e2e.sh

# One suite or one test; --gui shows the VM's screen while it runs
./scripts/e2e.sh ClickBehaviorTests
./scripts/e2e.sh --gui TabMenuTests/testMenuClosesTheWindow
```

Results, including a screenshot of every failure, are in
`build/e2e/results/result.xcresult`. The tests point WiBar at small fixture
apps (`E2E/WindowFixture`) whose windows they control, and find WiBar's
controls by the identifiers in `WiBar/Model/AccessibilityID.swift`. `CLAUDE.md`
describes how the pieces fit and the rules a new test has to follow.

## How the code is organized

Data flows one way:
`WindowEventMonitor → WindowTracker.refresh() → WindowMerge.merge() → per-screen filter → BarView → WindowActions → AX`.

- `WiBar/Model/` holds pure value types and logic with no AppKit or
  Accessibility imports. Every type has a test file in `WiBarTests/`.
- `WiBar/System/` is the impure layer: Accessibility, CoreGraphics, the keyboard
  event tap, Dock preferences. It has no unit tests, so keep logic out of it.
- `WiBar/UI/` holds the panels and SwiftUI views.

When you add behavior, put the decision in `Model/` with tests and keep the
`System/` and `UI/` code that applies it thin.

## Rules a change has to follow

- **One permission.** WiBar asks for Accessibility and nothing else. Window
  titles are read through the Accessibility API, never through CoreGraphics,
  which would need Screen Recording.
- **No network calls.** No analytics, crash reporting or update checks.
- **One private API.** `_AXUIElementGetWindow`, declared once in
  `AXHelpers.swift`. Don't add others. (The end-to-end tests' virtual second
  display uses another, but it lives in `E2E/` and is never built into the
  app.)
- **Accessibility calls go through `AXHelpers.swift`.** AX is synchronous IPC on
  the main thread; the helpers put a messaging timeout on every element. Don't
  call `AXUIElementCreate*`, `Copy*`, `Set*` or `PerformAction` anywhere else.
  Call sites skip a pid that `AXCooldowns.shared` has parked and report each
  outcome back to it.
- **Cocoa coordinates in model code.** CG and AX top-left rectangles are flipped
  in `SystemWindowSource` and never leak past it.
- **App Sandbox stays off.** The Accessibility API requires it.
- **Strings go in `L10n.swift`**, in both English and Japanese. A key without
  both translations doesn't compile.
- **Don't edit `project.pbxproj` to add files.** The project uses
  filesystem-synchronized groups, so a file created under `WiBar/`,
  `WiBarTests/` or `WiBarUITests/` joins its target automatically. Edit the
  project file only for build settings.

## License

WiBar is licensed under the [GNU General Public License v3.0](LICENSE).
