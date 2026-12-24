/// Every user-facing string in the app, in English and Japanese. Views look
/// strings up through `AppLanguage.Resolved`'s subscript so switching the
/// language in Settings re-renders live. The per-language properties are
/// exhaustive switches: adding a key without both translations is a compile
/// error.
enum L10n {
    enum Key: CaseIterable, Sendable {
        // Settings — General
        case general
        case launchAtLogin
        case appearance
        case appearanceAuto
        case appearanceLight
        case appearanceDark
        case language
        case languageSystem
        case resetSettings
        case resetSettingsHelp
        case resetSettingsConfirmTitle
        case resetSettingsConfirm
        case cancel
        case links
        case linkWebsite
        case linkLatestVersion
        case linksHelp

        // Settings — sidebar groups
        case groupTaskbar
        case groupWindows
        case groupApp
        case search
        case searchNoResults

        // Settings — Bar
        case bar
        case style
        case styleLiquidGlass
        case styleClassic
        case size
        case sizeNormal
        case sizeCompact
        case sizeMatchDock
        case compactOnSecondary
        case hideBar
        case hideOff
        case hideSecondaryDisplays
        case hideAllDisplays
        case barTint
        case dockLayout
        case dockLayoutHelp
        case dockCover
        case dockAbove
        case dockAround
        case dockBehind
        case maximizedRespectBar
        case maximizedRespectBarHelp
        case minimizeEffect
        case minimizeEffectHelp
        case effectGenie
        case effectScale
        case effectSuck
        case dockAutoHide
        case dockAutoHideHelp
        case dockRevealDelay
        case dockRevealDelayHelp
        case delaySystemDefault
        case delayNone
        case delayHalfSecond
        case delayOneSecond
        case delayTwoSeconds
        case delayThreeSeconds
        case look
        case behavior
        case tintClear
        case tintSolid

        // Settings — Taskbar buttons
        case taskbarButtons
        case alwaysOrderByApp
        case tabTitle
        case titleTitleOnly
        case titleRaw
        case titleAppAndTitle
        case titleAppOnly
        case longTitles
        case trimMiddle
        case trimEnd
        case showTooltips

        // Settings — Start menu
        case startMenu
        case show
        case showOff
        case showInMenuBar
        case showInBarLeft
        case showInBarRight

        // Settings — Window switcher
        case windowSwitcher
        case switcherShortcut
        case switcherScope
        case scopeAllDisplays
        case scopeCurrentDisplay
        case scopeActiveApp
        case shortcutCustom
        case customShortcut
        case recordShortcut
        case pressShortcut
        case shortcutNeedsModifier
        case shortcutShiftReserved
        case shortcutKeyReserved
        case switcherFootnote
        case minimizedTag

        // Settings — Permissions
        case permissions
        case accessibility
        case granted
        case notGranted
        case requestAccess
        case openSystemSettings

        // Settings — Feedback
        case feedback
        case feedbackIntroNoTrackingTitle
        case feedbackIntroNoTracking
        case feedbackIntroAskTitle
        case feedbackIntroAsk
        case feedbackEmailUs
        case feedbackWriteEmail
        case feedbackCopyAddress
        case feedbackCopied
        case feedbackNoMailApp
        case feedbackWhatToInclude
        case feedbackIncludeWhatHappened
        case feedbackIncludeExpected
        case feedbackIncludeSteps
        case feedbackIncludeScreenshot
        case feedbackIncludeSystemInfo
        case feedbackSystemInfo
        case feedbackSystemInfoHelp
        case feedbackCopySystemInfo
        case feedbackTemplateWhatHappened
        case feedbackTemplateExpected
        case feedbackTemplateSteps
        case feedbackTemplateHowOften
        case sendFeedbackEllipsis

        // Settings — About
        case about

        // Menu bar extra
        case settingsEllipsis
        case quitWiBar

        // Window tab context menu
        case bringToFront
        case restore
        case minimize
        case closeWindow
        case moveToDisplay
        case pinToTaskbar
        case unpinFromTaskbar

        // Tiling — settings pane and the tab menu's Tile submenu
        case tiling
        case tilingEnabled
        case tilingEnabledHelp
        case tilingQuarters
        case tilingQuartersHelp
        case tilingThirds
        case tilingThirdsHelp
        case tilingGap
        case tilingGapNone
        case tilingGapSmall
        case tilingGapLarge
        case tilingFootnote
        case tile
        case tileFillEmptySpace
        case tileHalf
        case tileQuarter
        case tileThird
        case tileLeftHalf
        case tileRightHalf
        case tileTopHalf
        case tileBottomHalf
        case tileTopLeft
        case tileTopRight
        case tileBottomLeft
        case tileBottomRight
        case tileLeftThird
        case tileCenterThird
        case tileRightThird
        case untile
        case untileAll
        case tilingShortcuts
        case tilingHotkeysEnabled
        case tilingHotkeysHelp
        case tileHotkeyUp
        case tileHotkeyDown
        case tileHotkeyLayouts
        case tileHotkeyDisplayLeft
        case tileHotkeyDisplayRight
        case shortcutInUse
        case shortcutUsedBySwitcher
        case shortcutUsedByTiling
        case restoreDefaultShortcuts

        // Start menu content
        case pinned
        case wibarActions
        case orderWindowsByApp
        case hideWiBar
        case toggleBarSize
        case settings
        case systemSection
        case finderSection
        case openApps
        case pinToStart
        case unpinFromStart
        case showAllWindows
        case closeApp
        case startMenuTooltip
        case appsWithoutWindows
        case closeAll

        // Start menu links
        case activityMonitor
        case missionControl
        case downloads
        case documents
        case applications
        case home
        case recents
        case trash

        // Permission window
        case permissionTitle
        case permissionWhy
        case permissionStep1
        case permissionStep2
        case permissionStep3
        case permissionPrivacy
        case openAccessibilitySettings
    }

    static func string(_ key: Key, _ language: AppLanguage.Resolved) -> String {
        switch language {
        case .english: key.english
        case .japanese: key.japanese
        }
    }

    /// "Quit Safari" / "Safari を終了"
    static func quitApp(_ appName: String, _ language: AppLanguage.Resolved) -> String {
        switch language {
        case .english: "Quit \(appName)"
        case .japanese: "\(appName) を終了"
        }
    }

    /// "3 more windows" / "他 3 ウインドウ" — the bar's overflow menu.
    static func moreWindows(_ count: Int, _ language: AppLanguage.Resolved) -> String {
        switch language {
        case .english: count == 1 ? "1 more window" : "\(count) more windows"
        case .japanese: "他 \(count) ウインドウ"
        }
    }

    /// "Version 1.0" / "バージョン 1.0"
    static func version(_ version: String, _ language: AppLanguage.Resolved) -> String {
        switch language {
        case .english: "Version \(version)"
        case .japanese: "バージョン \(version)"
        }
    }
}

extension AppLanguage.Resolved {
    /// `lang[.general]` — shorthand the views use for lookups.
    subscript(_ key: L10n.Key) -> String { L10n.string(key, self) }
}

private extension L10n.Key {
    var english: String {
        switch self {
        case .general: "General"
        case .launchAtLogin: "Launch at login"
        case .appearance: "Appearance"
        case .appearanceAuto: "Auto (match system)"
        case .appearanceLight: "Light"
        case .appearanceDark: "Dark"
        case .language: "Language"
        case .languageSystem: "System"
        case .resetSettings: "Reset All Settings…"
        case .resetSettingsHelp: "Puts every WiBar option back on its default, including hiding the Dock automatically (the Dock restarts if that changes). Pinned apps are kept."
        case .resetSettingsConfirmTitle: "Reset all settings to their defaults?"
        case .resetSettingsConfirm: "Reset"
        case .cancel: "Cancel"
        case .links: "Links"
        case .linkWebsite: "WiBar website"
        case .linkLatestVersion: "Get the latest version"
        case .linksHelp: "Links open in your browser. WiBar doesn't check for updates itself; compare the latest version with the one shown in the sidebar."

        case .groupTaskbar: "Taskbar"
        case .groupWindows: "Windows"
        case .groupApp: "App"
        case .search: "Search"
        case .searchNoResults: "No results"

        case .bar: "Bar"
        case .style: "Style"
        case .styleLiquidGlass: "Liquid Glass"
        case .styleClassic: "Classic"
        case .size: "Size"
        case .sizeNormal: "Normal"
        case .sizeCompact: "Compact (2⁄3)"
        case .sizeMatchDock: "Match Dock"
        case .compactOnSecondary: "Compact on other displays"
        case .hideBar: "Hide bar"
        case .hideOff: "Off"
        case .hideSecondaryDisplays: "Secondary displays"
        case .hideAllDisplays: "All displays"
        case .barTint: "Bar tint"
        case .dockLayout: "With the Dock"
        case .dockLayoutHelp: "Applies while the Dock is showing at the bottom of the screen. Around the Dock takes the Dock's height, with up to three rows of tabs when the Dock is tall enough, and falls back to above it when the Dock leaves too little room. A Dock that hides automatically slides in over the bar, except with Cover the Dock."
        case .dockCover: "Cover the Dock"
        case .dockAbove: "Above the Dock"
        case .dockAround: "Around the Dock"
        case .dockBehind: "Behind the Dock"
        case .maximizedRespectBar: "Maximized windows stop above the bar"
        case .maximizedRespectBarHelp: "Keeps the bar visible when a window fills the screen."
        case .minimizeEffect: "Minimize effect"
        case .minimizeEffectHelp: "A system-wide Dock setting. Changing it restarts the Dock."
        case .effectGenie: "Genie"
        case .effectScale: "Scale"
        case .effectSuck: "Suck"
        case .dockAutoHide: "Automatically hide and show the Dock"
        case .dockAutoHideHelp: "A system-wide Dock setting. Changing it restarts the Dock."
        case .dockRevealDelay: "Hidden Dock appears after"
        case .dockRevealDelayHelp: "How long the pointer must rest on the screen edge before a Dock that hides automatically slides in. A system-wide Dock setting. Changing it restarts the Dock."
        case .delaySystemDefault: "System default"
        case .delayNone: "No delay"
        case .delayHalfSecond: "0.5 seconds"
        case .delayOneSecond: "1 second"
        case .delayTwoSeconds: "2 seconds"
        case .delayThreeSeconds: "3 seconds"
        case .look: "Look"
        case .behavior: "Behavior"
        case .tintClear: "Clear"
        case .tintSolid: "Solid"

        case .taskbarButtons: "Taskbar buttons"
        case .alwaysOrderByApp: "Always order by app"
        case .tabTitle: "Tab title"
        case .titleTitleOnly: "Title (app name stripped)"
        case .titleRaw: "Window title as-is"
        case .titleAppAndTitle: "App name — Title"
        case .titleAppOnly: "App name only"
        case .longTitles: "Long titles"
        case .trimMiddle: "Trim middle (Name…name)"
        case .trimEnd: "Trim end (Name…)"
        case .showTooltips: "Show tooltips on hover"

        case .startMenu: "Start menu"
        case .show: "Show"
        case .showOff: "Off"
        case .showInMenuBar: "In menu bar"
        case .showInBarLeft: "In WiBar, on the left"
        case .showInBarRight: "In WiBar, on the right"
        case .windowSwitcher: "Window Switcher"
        case .switcherShortcut: "Shortcut"
        case .switcherScope: "Show windows from"
        case .scopeAllDisplays: "All displays"
        case .scopeCurrentDisplay: "Current display"
        case .scopeActiveApp: "Active app only"
        case .shortcutCustom: "Custom"
        case .customShortcut: "Custom shortcut"
        case .recordShortcut: "Record Shortcut"
        case .pressShortcut: "Press shortcut…"
        case .shortcutNeedsModifier: "Include ⌘, ⌥ or ⌃."
        case .shortcutShiftReserved: "⇧ is reserved for going back."
        case .shortcutKeyReserved: "Esc and arrow keys are used inside the switcher."
        case .switcherFootnote: "Replaces the system ⌘Tab app switcher while enabled."
        case .minimizedTag: "minimized"

        case .permissions: "Permissions"
        case .accessibility: "Accessibility"
        case .granted: "Granted"
        case .notGranted: "Not granted"
        case .requestAccess: "Request Access…"
        case .openSystemSettings: "Open System Settings"

        case .feedback: "Feedback"
        case .feedbackIntroNoTrackingTitle: "Nothing leaves your Mac"
        case .feedbackIntroNoTracking: "WiBar has no analytics, no crash reporting and no accounts. We don't track how you use the app, and nothing about your windows, your files or your Mac is ever sent anywhere."
        case .feedbackIntroAskTitle: "So your email really matters"
        case .feedbackIntroAsk: "The flip side is that we have no way to learn what's broken or what's missing — so an email from you is the only way we can improve WiBar. Thank you for taking the time."
        case .feedbackEmailUs: "Email us"
        case .feedbackWriteEmail: "Write Email…"
        case .feedbackCopyAddress: "Copy Address"
        case .feedbackCopied: "Copied"
        case .feedbackNoMailApp: "No mail app is set up. Copy the address and the system information instead."
        case .feedbackWhatToInclude: "What to include"
        case .feedbackIncludeWhatHappened: "What you were doing and what went wrong"
        case .feedbackIncludeExpected: "What you expected to happen instead"
        case .feedbackIncludeSteps: "Steps to reproduce it, and whether it happens every time"
        case .feedbackIncludeScreenshot: "A screenshot or short screen recording if it's visual (⇧⌘5)"
        case .feedbackIncludeSystemInfo: "The system information below"
        case .feedbackSystemInfo: "System information"
        case .feedbackSystemInfoHelp: "Exactly these lines: WiBar and macOS versions, your Mac model, whether Accessibility is granted, your display sizes, WiBar's language and the WiBar settings you've changed. No window titles, no app names, no file names, no identifiers."
        case .feedbackCopySystemInfo: "Copy System Information"
        case .feedbackTemplateWhatHappened: "What happened:"
        case .feedbackTemplateExpected: "What I expected:"
        case .feedbackTemplateSteps: "Steps to reproduce:"
        case .feedbackTemplateHowOften: "How often (always / sometimes / once):"
        case .sendFeedbackEllipsis: "Send Feedback…"

        case .about: "About"

        case .settingsEllipsis: "Settings…"
        case .quitWiBar: "Quit WiBar"

        case .bringToFront: "Bring to Front"
        case .restore: "Restore"
        case .minimize: "Minimize"
        case .closeWindow: "Close Window"
        case .moveToDisplay: "Move to"
        case .pinToTaskbar: "Pin to Taskbar"
        case .unpinFromTaskbar: "Unpin from Taskbar"

        case .tiling: "Tiling"
        case .tilingEnabled: "Tile windows from the taskbar"
        case .tilingEnabledHelp: "Adds a Tile menu to the right-click menu of every window tab."
        case .tilingQuarters: "Offer quarters"
        case .tilingQuartersHelp: "Adds quarters of the display next to halves."
        case .tilingThirds: "Offer thirds"
        case .tilingThirdsHelp: "Adds thirds of the display next to halves."
        case .tilingGap: "Gap between tiles"
        case .tilingGapNone: "None"
        case .tilingGapSmall: "Small"
        case .tilingGapLarge: "Large"
        case .tilingFootnote: "Tiled windows on a display share one group on its bar; clicking the group brings all of them forward. Moving or resizing a window by hand takes it out of the group."
        case .tile: "Tile"
        case .tileFillEmptySpace: "Fill Empty Space"
        case .tileHalf: "Half"
        case .tileQuarter: "Quarter"
        case .tileThird: "Third"
        case .tileLeftHalf: "Left Half"
        case .tileRightHalf: "Right Half"
        case .tileTopHalf: "Top Half"
        case .tileBottomHalf: "Bottom Half"
        case .tileTopLeft: "Top Left"
        case .tileTopRight: "Top Right"
        case .tileBottomLeft: "Bottom Left"
        case .tileBottomRight: "Bottom Right"
        case .tileLeftThird: "Left Third"
        case .tileCenterThird: "Center Third"
        case .tileRightThird: "Right Third"
        case .untile: "Untile"
        case .untileAll: "Untile All"
        case .tilingShortcuts: "Keyboard Shortcuts"
        case .tilingHotkeysEnabled: "Tile windows with keyboard shortcuts"
        case .tilingHotkeysHelp: "Shortcuts act on the focused window. Click one to change it."
        case .tileHotkeyUp: "Maximize or Move Up"
        case .tileHotkeyDown: "Restore or Move Down"
        case .tileHotkeyLayouts: "Show Tile Layouts"
        case .tileHotkeyDisplayLeft: "Move to Display on the Left"
        case .tileHotkeyDisplayRight: "Move to Display on the Right"
        case .shortcutInUse: "Already used by another tiling shortcut."
        case .shortcutUsedBySwitcher: "Used by the window switcher."
        case .shortcutUsedByTiling: "Already used by a tiling shortcut."
        case .restoreDefaultShortcuts: "Restore Defaults"

        case .pinned: "Pinned"
        case .wibarActions: "WiBar actions"
        case .orderWindowsByApp: "Order windows by app"
        case .hideWiBar: "Hide WiBar"
        case .toggleBarSize: "Toggle bar size"
        case .settings: "Settings"
        case .systemSection: "System"
        case .finderSection: "Finder"
        case .openApps: "Open apps"
        case .pinToStart: "Pin to Start"
        case .unpinFromStart: "Unpin from Start"
        case .showAllWindows: "Show all windows"
        case .closeApp: "Close app"
        case .startMenuTooltip: "Start menu"
        case .appsWithoutWindows: "Apps without windows"
        case .closeAll: "Close all"

        case .activityMonitor: "Activity Monitor"
        case .missionControl: "Mission Control"
        case .downloads: "Downloads"
        case .documents: "Documents"
        case .applications: "Applications"
        case .home: "Home"
        case .recents: "Recents"
        case .trash: "Trash"

        case .permissionTitle: "WiBar needs Accessibility access"
        case .permissionWhy: "macOS doesn't offer a straightforward way to manage other applications windows, so we rely on the Accessibility feature to make this work — which is why the app requires the Accessibility permission."
        case .permissionStep1: "Click the button below to open System Settings."
        case .permissionStep2: "Turn on the WiBar switch in the list."
        case .permissionStep3: "macOS can be tricky: if the switch already looks on (common after an update or reinstall), turn it off and on again — or remove WiBar with the “−” button and add it back."
        case .permissionPrivacy: "WiBar never collects or sends your data. This permission is used only on your Mac to display and manage your windows. Once granted, the WiBar menu bar icon will appear automatically."
        case .openAccessibilitySettings: "Open Accessibility Settings"
        }
    }

    var japanese: String {
        switch self {
        case .general: "一般"
        case .launchAtLogin: "ログイン時に起動"
        case .appearance: "外観"
        case .appearanceAuto: "自動（システムに合わせる）"
        case .appearanceLight: "ライト"
        case .appearanceDark: "ダーク"
        case .language: "言語"
        case .languageSystem: "システム"
        case .resetSettings: "すべての設定をリセット…"
        case .resetSettingsHelp: "WiBar のすべてのオプションをデフォルトに戻します。Dock を自動的に隠す設定も含まれます（変更された場合は Dock が再起動します）。ピン留めしたアプリは保持されます。"
        case .resetSettingsConfirmTitle: "すべての設定をデフォルトに戻しますか？"
        case .resetSettingsConfirm: "リセット"
        case .cancel: "キャンセル"
        case .links: "リンク"
        case .linkWebsite: "WiBar のWebサイト"
        case .linkLatestVersion: "最新バージョンを入手"
        case .linksHelp: "リンクはブラウザで開きます。WiBar がアップデートを自動で確認することはありません。最新バージョンを、サイドバーに表示されているバージョンと比べてください。"

        case .groupTaskbar: "タスクバー"
        case .groupWindows: "ウインドウ"
        case .groupApp: "アプリ"
        case .search: "検索"
        case .searchNoResults: "結果なし"

        case .bar: "バー"
        case .style: "スタイル"
        case .styleLiquidGlass: "リキッドグラス"
        case .styleClassic: "クラシック"
        case .size: "サイズ"
        case .sizeNormal: "標準"
        case .sizeCompact: "コンパクト（2⁄3）"
        case .sizeMatchDock: "Dock に合わせる"
        case .compactOnSecondary: "他のディスプレイではコンパクト"
        case .hideBar: "バーを隠す"
        case .hideOff: "オフ"
        case .hideSecondaryDisplays: "セカンダリディスプレイ"
        case .hideAllDisplays: "すべてのディスプレイ"
        case .barTint: "バーのティント"
        case .dockLayout: "Dock との配置"
        case .dockLayoutHelp: "Dock が画面下に表示されているときに適用されます。「Dock の左右」ではバーが Dock の高さに揃い、Dock が十分に高ければタブを最大 3 段に並べます。Dock の左右に十分な余白がない場合は「Dock の上」になります。自動的に隠れる Dock は、「Dock を覆う」以外ではバーの手前に現れます。"
        case .dockCover: "Dock を覆う"
        case .dockAbove: "Dock の上"
        case .dockAround: "Dock の左右"
        case .dockBehind: "Dock の後ろ"
        case .maximizedRespectBar: "最大化したウインドウをバーの上で止める"
        case .maximizedRespectBarHelp: "ウインドウを画面いっぱいに広げてもバーが隠れません。"
        case .minimizeEffect: "最小化のエフェクト"
        case .minimizeEffectHelp: "システム全体の Dock 設定です。変更すると Dock が再起動します。"
        case .effectGenie: "ジニー"
        case .effectScale: "スケール"
        case .effectSuck: "吸い込み"
        case .dockAutoHide: "Dock を自動的に表示/非表示"
        case .dockAutoHideHelp: "システム全体の Dock 設定です。変更すると Dock が再起動します。"
        case .dockRevealDelay: "隠れた Dock が現れるまで"
        case .dockRevealDelayHelp: "自動的に隠れる Dock が現れるまでに、ポインタを画面の端に置いておく時間です。システム全体の Dock 設定です。変更すると Dock が再起動します。"
        case .delaySystemDefault: "システムデフォルト"
        case .delayNone: "遅延なし"
        case .delayHalfSecond: "0.5 秒"
        case .delayOneSecond: "1 秒"
        case .delayTwoSeconds: "2 秒"
        case .delayThreeSeconds: "3 秒"
        case .look: "外観"
        case .behavior: "動作"
        case .tintClear: "クリア"
        case .tintSolid: "ソリッド"

        case .taskbarButtons: "タスクバーボタン"
        case .alwaysOrderByApp: "常にアプリごとに並べる"
        case .tabTitle: "タブのタイトル"
        case .titleTitleOnly: "タイトル（アプリ名を除く）"
        case .titleRaw: "ウインドウタイトルをそのまま"
        case .titleAppAndTitle: "アプリ名 — タイトル"
        case .titleAppOnly: "アプリ名のみ"
        case .longTitles: "長いタイトル"
        case .trimMiddle: "中間を省略（名前…名前）"
        case .trimEnd: "末尾を省略（名前…）"
        case .showTooltips: "ホバー時にツールチップを表示"

        case .startMenu: "スタートメニュー"
        case .show: "表示"
        case .showOff: "オフ"
        case .showInMenuBar: "メニューバー内"
        case .showInBarLeft: "WiBar 内（左）"
        case .showInBarRight: "WiBar 内（右）"
        case .windowSwitcher: "ウインドウスイッチャー"
        case .switcherShortcut: "ショートカット"
        case .switcherScope: "表示するウインドウ"
        case .scopeAllDisplays: "すべてのディスプレイ"
        case .scopeCurrentDisplay: "現在のディスプレイ"
        case .scopeActiveApp: "アクティブなアプリのみ"
        case .shortcutCustom: "カスタム"
        case .customShortcut: "カスタムショートカット"
        case .recordShortcut: "ショートカットを記録"
        case .pressShortcut: "ショートカットを押してください…"
        case .shortcutNeedsModifier: "⌘、⌥、⌃ のいずれかを含めてください。"
        case .shortcutShiftReserved: "⇧ は逆方向への移動に使われます。"
        case .shortcutKeyReserved: "Esc と矢印キーはスイッチャー内で使われます。"
        case .switcherFootnote: "有効にすると、システムの ⌘Tab アプリスイッチャーを置き換えます。"
        case .minimizedTag: "最小化"

        case .permissions: "権限"
        case .accessibility: "アクセシビリティ"
        case .granted: "許可済み"
        case .notGranted: "未許可"
        case .requestAccess: "アクセスを要求…"
        case .openSystemSettings: "システム設定を開く"

        case .feedback: "フィードバック"
        case .feedbackIntroNoTrackingTitle: "Mac から外へは何も送信されません"
        case .feedbackIntroNoTracking: "WiBar は解析（アナリティクス）もクラッシュレポートもアカウントもありません。使い方を追跡することはなく、ウインドウ・ファイル・Mac に関する情報がどこかに送られることもありません。"
        case .feedbackIntroAskTitle: "だからこそ、メールが頼りです"
        case .feedbackIntroAsk: "その代わり、何が不具合で何が足りないのかを知る手段がありません。WiBar を良くできるのは、皆さまからのメールだけです。お時間をいただき、ありがとうございます。"
        case .feedbackEmailUs: "メールでのお問い合わせ"
        case .feedbackWriteEmail: "メールを作成…"
        case .feedbackCopyAddress: "アドレスをコピー"
        case .feedbackCopied: "コピーしました"
        case .feedbackNoMailApp: "メールアプリが設定されていません。アドレスとシステム情報をコピーしてお送りください。"
        case .feedbackWhatToInclude: "記載していただきたい内容"
        case .feedbackIncludeWhatHappened: "何をしていて、何が起きたか"
        case .feedbackIncludeExpected: "本来どうなるはずだったか"
        case .feedbackIncludeSteps: "再現手順と、毎回起きるかどうか"
        case .feedbackIncludeScreenshot: "見た目の問題なら、スクリーンショットや短い画面収録（⇧⌘5）"
        case .feedbackIncludeSystemInfo: "下のシステム情報"
        case .feedbackSystemInfo: "システム情報"
        case .feedbackSystemInfoHelp: "含まれるのは次の内容だけです：WiBar と macOS のバージョン、Mac の機種、アクセシビリティ許可の有無、ディスプレイのサイズ、WiBar の言語、変更した WiBar の設定。ウインドウタイトル、アプリ名、ファイル名、識別子は含まれません。"
        case .feedbackCopySystemInfo: "システム情報をコピー"
        case .feedbackTemplateWhatHappened: "起きたこと："
        case .feedbackTemplateExpected: "期待した動作："
        case .feedbackTemplateSteps: "再現手順："
        case .feedbackTemplateHowOften: "頻度（毎回／ときどき／一度だけ）："
        case .sendFeedbackEllipsis: "フィードバックを送信…"

        case .about: "このアプリについて"

        case .settingsEllipsis: "設定…"
        case .quitWiBar: "WiBar を終了"

        case .bringToFront: "手前に表示"
        case .restore: "元に戻す"
        case .minimize: "最小化"
        case .closeWindow: "ウインドウを閉じる"
        case .moveToDisplay: "移動先"
        case .pinToTaskbar: "タスクバーにピン留め"
        case .unpinFromTaskbar: "タスクバーからピン留めを外す"

        case .tiling: "タイル表示"
        case .tilingEnabled: "タスクバーからウインドウをタイル表示"
        case .tilingEnabledHelp: "各ウインドウタブの右クリックメニューに「タイル表示」を追加します。"
        case .tilingQuarters: "4 分割も選べるようにする"
        case .tilingQuartersHelp: "1/2 に加えて、画面の 1/4 も選べます。"
        case .tilingThirds: "3 分割も選べるようにする"
        case .tilingThirdsHelp: "1/2 に加えて、画面の 1/3 も選べます。"
        case .tilingGap: "タイルの間隔"
        case .tilingGapNone: "なし"
        case .tilingGapSmall: "小"
        case .tilingGapLarge: "大"
        case .tilingFootnote: "同じディスプレイでタイル表示したウインドウは、バー上で 1 つのグループにまとまります。グループをクリックするとすべてが手前に表示されます。ウインドウを手動で移動またはサイズ変更すると、グループから外れます。"
        case .tile: "タイル表示"
        case .tileFillEmptySpace: "空いている場所に配置"
        case .tileHalf: "1/2"
        case .tileQuarter: "1/4"
        case .tileThird: "1/3"
        case .tileLeftHalf: "左半分"
        case .tileRightHalf: "右半分"
        case .tileTopHalf: "上半分"
        case .tileBottomHalf: "下半分"
        case .tileTopLeft: "左上"
        case .tileTopRight: "右上"
        case .tileBottomLeft: "左下"
        case .tileBottomRight: "右下"
        case .tileLeftThird: "左 1/3"
        case .tileCenterThird: "中央 1/3"
        case .tileRightThird: "右 1/3"
        case .untile: "タイル表示を解除"
        case .untileAll: "すべてのタイル表示を解除"
        case .tilingShortcuts: "キーボードショートカット"
        case .tilingHotkeysEnabled: "キーボードショートカットでウインドウをタイル表示"
        case .tilingHotkeysHelp: "ショートカットは最前面のウインドウに作用します。変更するにはクリックします。"
        case .tileHotkeyUp: "最大化 / 上へ移動"
        case .tileHotkeyDown: "元に戻す / 下へ移動"
        case .tileHotkeyLayouts: "タイルレイアウトを表示"
        case .tileHotkeyDisplayLeft: "左のディスプレイへ移動"
        case .tileHotkeyDisplayRight: "右のディスプレイへ移動"
        case .shortcutInUse: "ほかのタイル表示ショートカットですでに使われています。"
        case .shortcutUsedBySwitcher: "ウインドウスイッチャーで使われています。"
        case .shortcutUsedByTiling: "タイル表示ショートカットですでに使われています。"
        case .restoreDefaultShortcuts: "デフォルトに戻す"

        case .pinned: "ピン留め済み"
        case .wibarActions: "WiBar の操作"
        case .orderWindowsByApp: "ウインドウをアプリごとに並べる"
        case .hideWiBar: "WiBar を隠す"
        case .toggleBarSize: "バーのサイズを切り替え"
        case .settings: "設定"
        case .systemSection: "システム"
        case .finderSection: "Finder"
        case .openApps: "起動中のアプリ"
        case .pinToStart: "スタートにピン留め"
        case .unpinFromStart: "スタートからピン留めを外す"
        case .showAllWindows: "すべてのウインドウを表示"
        case .closeApp: "アプリを終了"
        case .startMenuTooltip: "スタートメニュー"
        case .appsWithoutWindows: "ウインドウのないアプリ"
        case .closeAll: "すべて終了"

        case .activityMonitor: "アクティビティモニタ"
        case .missionControl: "Mission Control"
        case .downloads: "ダウンロード"
        case .documents: "書類"
        case .applications: "アプリケーション"
        case .home: "ホーム"
        case .recents: "最近の項目"
        case .trash: "ゴミ箱"

        case .permissionTitle: "WiBar にはアクセシビリティのアクセスが必要です"
        case .permissionWhy: "macOS には他のアプリのウインドウを直接管理する簡単な方法がないため、この機能の実現にはアクセシビリティ機能を利用しています。これが、アプリにアクセシビリティの権限が必要な理由です。"
        case .permissionStep1: "下のボタンをクリックしてシステム設定を開きます。"
        case .permissionStep2: "リストで WiBar のスイッチをオンにします。"
        case .permissionStep3: "macOS の注意点：スイッチがすでにオンに見える場合（アップデートや再インストール後によくあります）は、一度オフにしてからオンにし直すか、「−」ボタンで WiBar を削除して追加し直してください。"
        case .permissionPrivacy: "WiBar がお客様のデータを収集・送信することは一切ありません。この権限はこの Mac の中だけで、ウインドウの表示と操作のためにのみ使われます。許可されると、WiBar のメニューバーアイコンが自動的に表示されます。"
        case .openAccessibilitySettings: "アクセシビリティ設定を開く"
        }
    }
}
