<img src="site/assets/icon-512.png" alt="WiBar icon" width="128" height="128">

# WiBar

**[Website](https://new-wave-software.github.io/WiBar/)** · **[Download](https://github.com/new-wave-software/WiBar/releases/latest)** · **[日本語](https://new-wave-software.github.io/WiBar/ja/)**

If you use multiple displays or keep several windows open in the same app, you know how frustrating it can be to find the window you want. We built WiBar to make switching windows on macOS feel as familiar as using a taskbar on Windows or Linux.

WiBar needs macOS Accessibility permission to detect your windows and show them in the taskbar. WiBar doesn’t track you, collect data, or send any data anywhere. The code is open source, so you can inspect it and build the app yourself.

**日本語：** 複数のディスプレイを使っていたり、同じアプリでいくつもウインドウを開いていたりすると、目的のウインドウを探すのにイライラすることがあります。WiBar は、macOS でのウインドウ切り替えを Windows や Linux のタスクバーと同じ感覚で使えるようにするために作りました。

WiBar がウインドウを検出してタスクバーに表示するには、macOS のアクセシビリティ権限が必要です。WiBar はユーザーを追跡せず、データを収集せず、どこにもデータを送信しません。コードはオープンソースなので、ご自身で中身を確認し、アプリをビルドすることもできます。アプリ本体も日本語に対応しています。機能の詳しい紹介は[日本語版サイト](https://new-wave-software.github.io/WiBar/ja/)をご覧ください。

![WiBar: clicking a window's button focuses it, clicking again minimizes it, and the Start menu opens from the bar](site/assets/screens/demo.gif)

| Right-click menu | A bar on every display |
| --- | --- |
| ![Right-click menu on a window button](site/assets/screens/context-menu.png) | ![Two displays, each with its own bar](site/assets/screens/displays.png) |
| **Start menu** | **Settings, Liquid Glass bar** |
| ![Start menu](site/assets/screens/start-menu.png) | ![Settings window on the Bar pane](site/assets/screens/settings.png) |

<sub>Screens are drawn mockups (`site/`) with made-up apps; see the
[website](https://new-wave-software.github.io/WiBar/).</sub>

## Features

### Taskbar

Each display has its own taskbar showing the windows on that screen. Click a window to focus or minimize it, drag to reorder, and pin your favorite apps.

### Start menu

Open pinned apps and Finder locations, or see which apps are running.

### Window switcher

Press ⌘Tab to switch between individual windows, including minimized ones. Choose a different shortcut if you prefer.

### Tiling

Snap windows into halves, quarters, or thirds using keyboard shortcuts or the right-click menu. Click a tile group on the taskbar to bring its windows forward together.

## Recommended setup

WiBar works best with a Dock that hides automatically. The bar then sits at the
bottom edge of the screen, and the Dock slides in over it when the pointer
reaches the bottom of the screen.

WiBar sets this up for you the first time it starts: it turns on automatic
hiding for the Dock and gives it a half-second delay before it appears, so it
doesn't pop up every time you reach for the bar. You can change both later in
**Settings → Bar** or in System Settings, and WiBar keeps your choice.

## Requirements

- macOS 26.2 or later
- The **Accessibility** permission. It's the only permission WiBar asks for:
  WiBar uses it to read window titles, to focus, minimize, move and resize
  windows, and to listen for the switcher and tiling keyboard shortcuts. 

  It doesn't need Screen Recording or Input Monitoring: window titles are read
  through the Accessibility API.

## Privacy

WiBar makes no network connections: no analytics, crash reporting or accounts.

If you run into a problem or have an idea for improving WiBar, feel free to email us or open an issue in this tracker.

## Install

Download the latest `WiBar-<version>.dmg` from
[Releases](../../releases), open it and drag WiBar to Applications.

If the build isn't notarized, macOS blocks it on first launch. Open
**System Settings → Privacy & Security**, scroll down and click **Open Anyway**
next to the WiBar message. Or run:

```bash
xattr -dr com.apple.quarantine /Applications/WiBar.app
```

On first launch, WiBar asks for Accessibility access. Turn WiBar on in
**System Settings → Privacy & Security → Accessibility**.

## Building from source

You need Xcode 26.3 or later. The Xcode project is in the `WiBar/` directory:

```bash
cd WiBar

# Debug build
xcodebuild -project WiBar.xcodeproj -scheme WiBar -configuration Debug build

# Unit tests
xcodebuild test -project WiBar.xcodeproj -scheme WiBar -destination 'platform=macOS' -only-testing:WiBarTests

# End-to-end tests in a throwaway macOS VM (see CONTRIBUTING.md)
./scripts/e2e.sh

# Release build packaged as a DMG for your own Mac -> dist/WiBar-<version>-dev.dmg
./scripts/make-dmg.sh --dev
```

A fresh clone builds as is, ad-hoc signed. To sign with your own Apple
Development team, create `WiBar/Config/Local.xcconfig` (it's git-ignored):

```
DEVELOPMENT_TEAM = YOUR_TEAM_ID
```

Without `--dev` the script makes a release, `dist/WiBar-<version>.dmg`, which
is always signed with a Developer ID and notarized. It checks both settings
before building and stops if either is missing or is not the real thing:

```bash
SIGN_ID="Developer ID Application: Your Name (TEAMID)" \
NOTARY_PROFILE=my-keychain-profile \
./scripts/make-dmg.sh
```

### Accessibility and rebuilds

An ad-hoc signed build gets a new code signature every time you rebuild, so
macOS **revokes the Accessibility grant after each rebuild**. Re-enable WiBar in
System Settings → Privacy & Security → Accessibility (remove the old entry and
add it again if the toggle doesn't stick). Signing with a stable team identity
avoids this.

Launch the app with `open path/to/WiBar.app` rather than running the binary
from Terminal. A binary started from Terminal inherits Terminal's Accessibility
permission, which hides the first-run permission flow.

## Project layout

```
WiBar/
  WiBar/Model/    Pure value types and logic: window merging, tiling, shortcuts, settings, strings (unit-tested)
  WiBar/System/   Accessibility and CoreGraphics window access, event monitoring, keyboard event tap, window actions
  WiBar/UI/       Bar panels, Start menu, window switcher, Settings, permission window (SwiftUI + AppKit)
  WiBarTests/     Unit tests (Swift Testing)
  WiBarUITests/   End-to-end tests (XCUITest), run in a VM by scripts/e2e.sh
  E2E/            What those tests need: fixture app, virtual display, VM scripts
  scripts/        DMG packaging, icon generation, end-to-end test runner
site/             Website (GitHub Pages), with HTML mockups of the app
  tools/          capture.mjs renders the mockups to the PNGs and GIF in assets/screens/
```

To regenerate the screenshots after changing a mockup, run
`node site/tools/capture.mjs` (needs Google Chrome and ffmpeg).

## Contributing

Bug reports and feature ideas are welcome as [issues](../../issues). Please
don't open pull requests: We do not accept them. See
[CONTRIBUTING.md](CONTRIBUTING.md) for how to report a problem, how the code is
organized and the rules a change has to follow, and
[CHANGELOG.md](CHANGELOG.md) for what's new. To report a security problem
privately, see [SECURITY.md](SECURITY.md).

## License

WiBar is free software, licensed under the [GNU General Public License v3.0](LICENSE).
Copyright © 2026 New Wave Software.
