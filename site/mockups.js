// HTML mockups of WiBar on a macOS desktop. The site shows these instead of
// real screenshots, and site/tools/capture.mjs renders them to the PNGs and
// GIF used by the README. Apps and window titles are generic stand-ins.
(() => {
  const SCREEN_W = 1280;
  const SCREEN_H = 720;

  // ---- Language ----------------------------------------------------------

  // The Japanese page (site/ja/) shows the mockups with the app's own Japanese
  // strings. Scenes are written in English and translated where they are drawn.
  const JA = {
    "Pinned": "ピン留め済み", "WiBar actions": "WiBar の操作", "System": "システム", "Open apps": "起動中のアプリ",
    "Apps without windows": "ウインドウのないアプリ", "Close all": "すべて終了",
    "Order windows by app": "ウインドウをアプリごとに並べる", "Hide WiBar": "WiBar を隠す",
    "Toggle bar size": "バーのサイズを切り替え", "Settings": "設定", "Feedback": "フィードバック", "Quit WiBar": "WiBar を終了",
    "Activity Monitor": "アクティビティモニタ", "Downloads": "ダウンロード", "Documents": "書類",
    "Applications": "アプリケーション", "Home": "ホーム", "Recents": "最近の項目", "Trash": "ゴミ箱",
    "Files": "ファイル", "Music": "ミュージック", "Calendar": "カレンダー", "Mail": "メール", "Browser": "ブラウザ",
    "Notes": "メモ", "Terminal": "ターミナル", "Calculator": "計算機",
    "Bring to Front": "手前に表示", "Minimize": "最小化", "Close Window": "ウインドウを閉じる", "Move to": "移動先",
    "Pin to Taskbar": "タスクバーにピン留め", "Quit Browser": "ブラウザを終了",
    "Built-in Display": "内蔵ディスプレイ", "External Display": "外部ディスプレイ",
    "General": "一般", "Bar": "バー", "Taskbar buttons": "タスクバーボタン", "Search": "検索",
    "Taskbar": "タスクバー", "Windows": "ウインドウ", "App": "アプリ", "Window Switcher": "ウインドウスイッチャー",
    "Tiling": "タイル表示", "With the Dock": "Dock との配置", "Cover the Dock": "Dock を覆う", "Style": "スタイル", "Liquid Glass": "リキッドグラス", "Bar tint": "バーのティント",
    "Size": "サイズ", "Normal": "標準", "Compact on other displays": "他のディスプレイではコンパクト",
    "Hide bar": "バーを隠す", "Off": "オフ", "Maximized windows stop above the bar": "最大化したウインドウをバーの上で止める",
    "Inbox — 3 unread": "受信トレイ — 未読 3 件", "Roadmap 2026": "ロードマップ 2026",
    "WiBar — Release notes": "WiBar — リリースノート",
    "Mon 26 Oct&nbsp;&nbsp;9:41": "10月26日(月)&nbsp;&nbsp;9:41", "Pause": "一時停止", "Play": "再生",
  };
  const LANG = new URLSearchParams(location.search).get("lang") || document.documentElement.lang;
  const tr = (s) => (LANG === "ja" && JA[s]) || s;

  // ---- Icons -------------------------------------------------------------

  const tile = (from, to, glyph) => `
    <svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true">
      <defs><linearGradient id="g${from.slice(1)}" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="${from}"/><stop offset="1" stop-color="${to}"/></linearGradient></defs>
      <rect x="0.5" y="0.5" width="19" height="19" rx="4.6" fill="url(#g${from.slice(1)})"/>${glyph}</svg>`;

  const APP_ICONS = {
    mail: tile("#4a97f7", "#1c6ee8",
      `<rect x="4" y="6" width="12" height="8.4" rx="1.3" fill="#fff"/>
       <path d="M4.6 6.7 10 10.8l5.4-4.1" stroke="#1c6ee8" stroke-width="1.1" fill="none"/>`),
    browser: tile("#33c0b0", "#12867c",
      `<circle cx="10" cy="10" r="5.6" stroke="#fff" stroke-width="1.3" fill="none"/>
       <path d="M10 5.8 11.4 10 10 14.2 8.6 10z" fill="#fff"/>`),
    notes: tile("#ffd95e", "#f0b400",
      `<rect x="5" y="6" width="10" height="1.4" rx=".7" fill="#7a5c00" opacity=".75"/>
       <rect x="5" y="9.2" width="10" height="1.4" rx=".7" fill="#7a5c00" opacity=".75"/>
       <rect x="5" y="12.4" width="6.5" height="1.4" rx=".7" fill="#7a5c00" opacity=".75"/>`),
    terminal: tile("#43464f", "#1d1f24",
      `<path d="M5.5 7 8.5 10l-3 3" stroke="#62e08f" stroke-width="1.5" fill="none" stroke-linecap="round"/>
       <rect x="9.6" y="12.3" width="5" height="1.4" rx=".7" fill="#e8e8e8"/>`),
    music: tile("#ff7894", "#ef3762",
      `<path d="M8.2 13.4V6.6l5.8-1.3v6.9" stroke="#fff" stroke-width="1.4" fill="none"/>
       <circle cx="6.8" cy="13.5" r="1.7" fill="#fff"/><circle cx="12.6" cy="12.3" r="1.7" fill="#fff"/>`),
    files: tile("#7cc1ff", "#2f8cf0",
      `<path d="M4 6.5h4.2l1.4 1.4H16v6.6H4z" fill="#fff"/>`),
    calendar: tile("#ffffff", "#eeeeef",
      `<rect x="0.5" y="0.5" width="19" height="19" rx="4.6" fill="none" stroke="#d6d6da"/>
       <rect x="4" y="3.6" width="12" height="3" rx="1" fill="#f2503a"/>
       <text x="10" y="15" font-size="7.4" font-weight="600" text-anchor="middle" fill="#222" font-family="-apple-system, sans-serif">26</text>`),
    calc: tile("#ffa94a", "#e07a10",
      `<rect x="5" y="5" width="4" height="4" rx="1" fill="#fff"/><rect x="11" y="5" width="4" height="4" rx="1" fill="#fff"/>
       <rect x="5" y="11" width="4" height="4" rx="1" fill="#fff"/><rect x="11" y="11" width="4" height="4" rx="1" fill="#fff" opacity=".7"/>`),
    activity: tile("#3a3d44", "#1f2126",
      `<path d="M4 10.5h3l1.5-4 2.5 7 1.5-4.5 1 1.5H16" stroke="#4cd964" stroke-width="1.3" fill="none" stroke-linejoin="round"/>`),
    mission: tile("#8273f0", "#4834d4",
      `<rect x="4" y="5" width="5" height="4" rx="1" fill="#fff"/><rect x="11" y="5" width="5" height="4" rx="1" fill="#fff"/>
       <rect x="5.5" y="11" width="9" height="4.4" rx="1" fill="#fff" opacity=".85"/>`),
  };

  const folder = (glyph) => `
    <svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true">
      <path d="M2 5.5A1.5 1.5 0 0 1 3.5 4h4.2l1.6 1.6h7.2A1.5 1.5 0 0 1 18 7.1v8A1.5 1.5 0 0 1 16.5 16.6h-13A1.5 1.5 0 0 1 2 15.1z" fill="#4fa2ec"/>
      <path d="M2 8.2h16v6.9a1.5 1.5 0 0 1-1.5 1.5h-13A1.5 1.5 0 0 1 2 15.1z" fill="#79bbf5"/>
      <g stroke="#3f8ad6" stroke-width="1.2" fill="none" stroke-linecap="round" stroke-linejoin="round">${glyph}</g></svg>`;

  const PLACE_ICONS = {
    downloads: folder(`<path d="M10 9.6v4.4M8.2 12.3 10 14l1.8-1.7"/>`),
    documents: folder(`<path d="M8.4 9.8h3.2M8.4 11.8h3.2M8.4 13.8h2"/>`),
    applications: folder(`<path d="M8.2 14.2 10 9.6l1.8 4.6M8.8 12.7h2.4"/>`),
    home: folder(`<path d="M8 12v2.2h4V12M7.4 12.4 10 10l2.6 2.4"/>`),
    recents: `<svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="7.6" fill="#a774e8"/>
      <path d="M10 6.2V10l2.6 1.6" stroke="#fff" stroke-width="1.5" fill="none" stroke-linecap="round"/></svg>`,
    trash: `<svg width="20" height="20" viewBox="0 0 20 20" aria-hidden="true"><path d="M5 6.2h10l-.9 10a1 1 0 0 1-1 .9H6.9a1 1 0 0 1-1-.9z" fill="#eeeef2" stroke="#9a9aa3"/>
      <rect x="4" y="3.8" width="12" height="2.2" rx="1.1" fill="#c9c9cf"/></svg>`,
  };

  // Line glyphs standing in for the SF Symbols the app uses.
  const SYMBOLS = {
    grid2: `<rect x="2.5" y="2.5" width="4.5" height="4.5" rx="1.1"/><rect x="9" y="2.5" width="4.5" height="4.5" rx="1.1"/>
            <rect x="2.5" y="9" width="4.5" height="4.5" rx="1.1"/><rect x="9" y="9" width="4.5" height="4.5" rx="1.1"/>`,
    order: `<rect x="1.5" y="2.5" width="3.4" height="3.4" rx=".8"/><rect x="6.3" y="2.5" width="3.4" height="3.4" rx=".8"/>
            <rect x="11.1" y="2.5" width="3.4" height="3.4" rx=".8"/><path d="M1.5 8.8h13"/>
            <rect x="1.5" y="11" width="6" height="2.6" rx=".8"/><rect x="8.5" y="11" width="6" height="2.6" rx=".8"/>`,
    eyeSlash: `<path d="M1.5 8s2.4-4.5 6.5-4.5S14.5 8 14.5 8s-2.4 4.5-6.5 4.5S1.5 8 1.5 8z"/><circle cx="8" cy="8" r="2"/><path d="M2.5 2.5l11 11"/>`,
    compress: `<rect x="2" y="2" width="12" height="12" rx="2"/><path d="M5.5 5 8 7.2 10.5 5M5.5 11 8 8.8l2.5 2.2"/>`,
    gear: `<circle cx="8" cy="8" r="2.1"/><circle cx="8" cy="8" r="4.6"/>
           <path d="M8 1.6v1.8M8 12.6v1.8M1.6 8h1.8M12.6 8h1.8M3.5 3.5l1.3 1.3M11.2 11.2l1.3 1.3M3.5 12.5l1.3-1.3M11.2 4.8l1.3-1.3"/>`,
    bubble: `<path d="M1.8 3h8.4v5.6H6L3.6 10.6v-2H1.8z"/><path d="M12.2 6.2h2v5.6h-1.6v2L10.2 11.8H7.4"/>`,
    power: `<path d="M8 1.8v5.8"/><path d="M4.6 4.2a5 5 0 1 0 6.8 0"/>`,
    front: `<rect x="2" y="5" width="9" height="8" rx="1.5"/><path d="M5 2.8h7.4A1.6 1.6 0 0 1 14 4.4v6.4"/>`,
    minimize: `<path d="M9.5 6.5 14 2M9.5 6.5V3.4M9.5 6.5h3.1M6.5 9.5 2 14M6.5 9.5v3.1M6.5 9.5H3.4"/>`,
    close: `<path d="M4 4l8 8M12 4l-8 8"/>`,
    move: `<rect x="1.5" y="5.5" width="9" height="7" rx="1.2"/><path d="M5.5 5.5V4a1.2 1.2 0 0 1 1.2-1.2h6.6A1.2 1.2 0 0 1 14.5 4v5a1.2 1.2 0 0 1-1.2 1.2h-2.8"/>`,
    pin: `<path d="M6 2h4l-.5 4 2.5 2.6H4L6.5 6z"/><path d="M8 8.6V14"/>`,
    chevron: `<path d="M6 3.5 10.5 8 6 12.5"/>`,
    bar: `<rect x="2" y="2.5" width="12" height="11" rx="1.8"/><path d="M2.5 10h11" stroke-width="2.4"/>`,
    tabs: `<rect x="2" y="2.5" width="12" height="4.5" rx="1.2"/><rect x="2" y="9" width="12" height="4.5" rx="1.2"/>`,
    switcher: `<rect x="5" y="2.5" width="9" height="7" rx="1.4"/><path d="M11 9.5v2.6a1.4 1.4 0 0 1-1.4 1.4H3.4A1.4 1.4 0 0 1 2 12.1V7.9a1.4 1.4 0 0 1 1.4-1.4H5"/>`,
    split: `<rect x="2" y="3" width="12" height="10" rx="1.8"/><path d="M8 3v10"/>`,
    search: `<circle cx="7" cy="7" r="4.2"/><path d="M10.2 10.2 13.6 13.6"/>`,
    wibar: `<path d="M3 3.2 5.2 11 8 4.5l2.8 6.5L13 3.2" stroke-width="1.15"/><path d="M3.5 13.6h9" stroke-width="1.7"/>`,
  };

  const sym = (name, size = 16, width = 1.3) =>
    `<svg width="${size}" height="${size}" viewBox="0 0 16 16" fill="none" stroke="currentColor"
      stroke-width="${width}" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${SYMBOLS[name]}</svg>`;

  const CURSOR = `<svg class="cursor" viewBox="0 0 22 30" aria-hidden="true">
    <path d="M2 1.5v22.4l5.5-5.3 3.6 8.4 3.6-1.6-3.5-8.2h7.6z" fill="#111" stroke="#fff" stroke-width="1.5" stroke-linejoin="round"/></svg>`;

  // ---- Windows -----------------------------------------------------------

  const sk = (x, y, w, h, cls = "") =>
    `<div class="sk ${cls}" style="left:${x}px;top:${y}px;width:${Math.round(w)}px;height:${h}px"></div>`;

  // Skeleton content for each kind of window: abstract shapes, no real data.
  function windowContent(kind, w, h) {
    let s = "";
    if (kind === "mail") {
      const lw = Math.round(w * 0.36);
      s += `<div style="position:absolute;left:0;top:0;bottom:0;width:${lw}px;border-right:1px solid #e6e6ea;background:#f6f6f9"></div>`;
      s += `<div style="position:absolute;left:6px;top:8px;width:${lw - 12}px;height:46px;border-radius:7px;background:#d9e6fc"></div>`;
      for (let i = 0; i * 52 + 60 < h; i++) {
        const y = 14 + i * 52;
        s += sk(16, y, lw * 0.45, 8, "dark") + sk(16, y + 16, lw - 40, 7) + sk(16, y + 29, lw - 70, 7);
      }
      const x = lw + 24;
      s += sk(x, 22, w * 0.3, 12, "dark") + sk(x, 44, w * 0.18, 8);
      for (let i = 0; i * 20 + 100 < h; i++) s += sk(x, 82 + i * 20, (w - x - 30) * (i % 4 === 3 ? 0.55 : 0.95), 8);
    } else if (kind === "browser") {
      s += `<div style="position:absolute;left:0;right:0;top:0;height:34px;background:#f6f6f9;border-bottom:1px solid #ececf0"></div>`;
      s += sk(w * 0.25, 10, w * 0.5, 14, "");
      s += sk(40, 62, w - 80, h * 0.28, "blue");
      const y0 = 62 + h * 0.28 + 24;
      s += sk(40, y0, w * 0.4, 14, "dark");
      for (let i = 0; i < 3 && y0 + 34 + i * 18 < h - 70; i++) s += sk(40, y0 + 34 + i * 18, (w - 80) * (i === 2 ? 0.6 : 1), 8);
      const cw = (w - 80 - 32) / 3;
      for (let i = 0; i < 3; i++) s += sk(40 + i * (cw + 16), h - 66, cw, 46);
    } else if (kind === "notes") {
      const x = Math.round(w * 0.14);
      s += sk(x, 30, w * 0.42, 16, "dark");
      for (let i = 0; i * 20 + 90 < h; i++) {
        const blank = i % 6 === 5;
        if (!blank) s += sk(x, 70 + i * 20, (w - 2 * x) * (i % 6 === 4 ? 0.5 : 1), 8);
      }
    } else if (kind === "terminal") {
      for (let i = 0; i * 18 + 40 < h; i++) {
        s += sk(14, 14 + i * 18, 60, 8, "green") + sk(82, 14 + i * 18, (w - 110) * [0.5, 0.8, 0.35, 0.65][i % 4], 8);
      }
    }
    return s;
  }

  function win(o) {
    return `<div class="win${o.inactive ? " inactive" : ""}"${o.id ? ` id="${o.id}"` : ""}
      style="left:${o.x}px;top:${o.y}px;width:${o.w}px;height:${o.h}px;z-index:${o.z || 1}">
      <div class="titlebar"><div class="lights"><i></i><i></i><i></i></div><div class="wtitle">${tr(o.title)}</div></div>
      <div class="wbody${o.kind === "terminal" ? " term" : ""}">${windowContent(o.kind, o.w, o.h - 37)}</div></div>`;
  }

  // ---- Bar ---------------------------------------------------------------

  function barItem(item) {
    const id = item.id ? ` data-id="${item.id}"` : "";
    if (item.start) return `<div class="startbtn${item.open ? " open" : ""}"${id}>${sym("grid2", 14)}</div>`;
    if (item.pin) return `<div class="pinbtn"${id}>${APP_ICONS[item.pin]}</div>`;
    const cls = ["tab", item.focused && "focused", item.min && "min", item.hover && "hover"].filter(Boolean).join(" ");
    const badge = item.badge ? `<span class="badge">${item.badge}</span>` : "";
    return `<div class="${cls}"${id}><div class="ico">${APP_ICONS[item.app]}${badge}</div><span class="label">${tr(item.title)}</span></div>`;
  }

  const bar = (items, style = "classic") =>
    `<div class="bar bar--${style}">${items.map(barItem).join("")}</div>`;

  const menubar = () => `
    <div class="menubar"><span class="spacer"></span>
      ${sym("wibar", 16)}
      <svg width="22" height="12" viewBox="0 0 22 12" aria-hidden="true"><rect x=".5" y=".5" width="18" height="11" rx="3" fill="none" stroke="#fff" opacity=".8"/><rect x="2" y="2" width="13" height="8" rx="1.6" fill="#fff"/><rect x="19.6" y="4" width="1.6" height="4" rx=".8" fill="#fff" opacity=".8"/></svg>
      <span>${tr("Mon 26 Oct&nbsp;&nbsp;9:41")}</span></div>`;

  const desktop = (inner, { w = SCREEN_W, h = SCREEN_H, scale = 1 } = {}) =>
    `<div class="screen" style="width:${w}px;height:${h}px${scale !== 1 ? `;transform:scale(${scale})` : ""}">
      <div class="wallpaper"></div>${menubar()}${inner}</div>`;

  // ---- Menus -------------------------------------------------------------

  const row = (icon, label, hover) =>
    `<div class="row${hover ? " hover" : ""}" data-row="${label}"><span class="ico">${icon}</span>${tr(label)}</div>`;

  function startMenu({ style = "classic", hoverRow = null, id = "" } = {}) {
    const r = (icon, label) => row(icon, label, label === hoverRow);
    return `<div class="panel startmenu${style === "glass" ? " glass" : ""}"${id ? ` id="${id}"` : ""}>
      <div class="col" style="width:230px">
        <div class="sm-head">${tr("Pinned")}</div>
        ${r(APP_ICONS.files, "Files")}${r(APP_ICONS.music, "Music")}${r(APP_ICONS.calendar, "Calendar")}
        <div class="sm-div"></div>
        <div class="sm-head">${tr("WiBar actions")}</div>
        ${r(sym("order"), "Order windows by app")}${r(sym("eyeSlash"), "Hide WiBar")}
        ${r(sym("compress"), "Toggle bar size")}${r(sym("gear"), "Settings")}
        ${r(sym("bubble"), "Feedback")}${r(sym("power"), "Quit WiBar")}
      </div>
      <div class="vdiv"></div>
      <div class="col" style="width:180px">
        <div class="sm-head">${tr("System")}</div>
        ${r(APP_ICONS.activity, "Activity Monitor")}${r(APP_ICONS.mission, "Mission Control")}
        <div class="sm-div"></div>
        <div class="sm-head">Finder</div>
        ${r(PLACE_ICONS.downloads, "Downloads")}${r(PLACE_ICONS.documents, "Documents")}
        ${r(PLACE_ICONS.applications, "Applications")}${r(PLACE_ICONS.home, "Home")}
        ${r(PLACE_ICONS.recents, "Recents")}${r(PLACE_ICONS.trash, "Trash")}
      </div>
      <div class="vdiv"></div>
      <div class="col" style="width:190px">
        <div class="sm-head">${tr("Open apps")}</div>
        ${r(APP_ICONS.mail, "Mail")}${r(APP_ICONS.browser, "Browser")}
        ${r(APP_ICONS.notes, "Notes")}${r(APP_ICONS.terminal, "Terminal")}
      </div>
      <div class="vdiv"></div>
      <div class="col" style="width:200px">
        <div class="sm-head">${tr("Apps without windows")} <span class="act">${tr("Close all")}</span></div>
        ${r(APP_ICONS.music, "Music")}${r(APP_ICONS.calc, "Calculator")}
      </div>
    </div>`;
  }

  const menuItem = (icon, label, { hl = false, chevron = false } = {}) =>
    `<div class="item${hl ? " hl" : ""}">${sym(icon, 15)}<span>${tr(label)}</span>${chevron ? `<span class="chev">${sym("chevron", 12, 1.6)}</span>` : ""}</div>`;

  // ---- Scene data ----------------------------------------------------------

  // The main desktop: four visible windows, one minimized terminal.
  const HERO_WINDOWS = {
    notes: { x: 70, y: 196, w: 520, h: 380, title: "quarterly-report.md", kind: "notes" },
    release: { x: 560, y: 54, w: 640, h: 400, title: "WiBar — Release notes", kind: "browser" },
    roadmap: { x: 380, y: 112, w: 700, h: 470, title: "Roadmap 2026", kind: "browser" },
    mail: { x: 120, y: 62, w: 640, h: 440, title: "Inbox — 3 unread", kind: "mail" },
  };
  const HERO_TABS = [
    { id: "mail", app: "mail", title: "Inbox — 3 unread", badge: "3" },
    { id: "roadmap", app: "browser", title: "Roadmap 2026" },
    { id: "release", app: "browser", title: "WiBar — Release notes" },
    { id: "notes", app: "notes", title: "quarterly-report.md" },
    { id: "terminal", app: "terminal", title: "zsh — 80×24", min: true },
  ];
  const HERO_PINS = [{ start: true, id: "start" }, { pin: "files", id: "pin-files" }, { pin: "music", id: "pin-music" }];

  function heroDesktop({ front = "mail", style = "classic", tabs = {}, startOpen = false, extra = "" } = {}) {
    const order = ["notes", "release", "roadmap", "mail"].filter((k) => k !== front).concat(front);
    const wins = order.map((k, i) => win({ ...HERO_WINDOWS[k], id: `w-${k}`, z: i + 1, inactive: k !== front })).join("");
    const pins = HERO_PINS.map((p) => (p.start ? { ...p, open: startOpen } : p));
    const items = pins.concat(HERO_TABS.map((t) => ({ ...t, focused: t.id === front, ...(tabs[t.id] || {}) })));
    return desktop(wins + bar(items, style) + extra);
  }

  const SCENES = {
    hero: () => heroDesktop(),

    context: {
      html: () => heroDesktop({
        front: "roadmap",
        tabs: { roadmap: { hover: true } },
        extra: `<div class="panel ctxmenu" id="ctx" style="position:absolute;bottom:42px">
            ${menuItem("front", "Bring to Front")}${menuItem("minimize", "Minimize")}${menuItem("close", "Close Window")}
            ${menuItem("move", "Move to", { hl: true, chevron: true })}${menuItem("pin", "Pin to Taskbar")}
            <div class="sep"></div>${menuItem("power", "Quit Browser")}</div>
          <div class="panel ctxmenu" id="ctx-sub" style="position:absolute;min-width:170px">${menuItem("move", "External Display")}</div>
          ${CURSOR}`,
      }),
      // Anchor the menu to the tab it was opened from, like the real one.
      layout(screen, rectOf) {
        const tabRect = rectOf(screen.querySelector('[data-id="roadmap"]'));
        const ctx = screen.querySelector("#ctx");
        ctx.style.left = `${tabRect.x + 20}px`;
        const ctxRect = rectOf(ctx);
        const moveRect = rectOf(ctx.querySelector(".item.hl"));
        const sub = screen.querySelector("#ctx-sub");
        sub.style.left = `${ctxRect.x + ctxRect.w - 4}px`;
        sub.style.top = `${moveRect.y - 5}px`;
        const cursor = screen.querySelector(".cursor");
        cursor.style.left = `${moveRect.x + 120}px`;
        cursor.style.top = `${moveRect.y + 8}px`;
      },
    },

    start: () => heroDesktop({ startOpen: true, extra: startMenu({ hoverRow: "Order windows by app" }) }),

    settings: () => {
      const wins = win({ ...HERO_WINDOWS.release, inactive: true, z: 1 }) + win({ ...HERO_WINDOWS.mail, z: 2, inactive: true });
      const items = HERO_PINS.concat(HERO_TABS.map((t) => ({ ...t, focused: t.id === "mail" })));
      const srow = (icon, label, sel) =>
        `<div class="srow${sel ? " sel" : ""}">${sym(icon, 15, 1.4)}${tr(label)}</div>`;
      const sgroup = (label) => `<div class="sgroup">${tr(label)}</div>`;
      const frow = (label, control) => `<div class="frow"><span>${tr(label)}</span>${control}</div>`;
      const pop = (v) => `<span class="pop">${tr(v)}<svg width="8" height="10" viewBox="0 0 8 10" aria-hidden="true"><path d="M1.5 3.8 4 1.5l2.5 2.3M1.5 6.2 4 8.5l2.5-2.3" stroke="#555" stroke-width="1.2" fill="none" stroke-linecap="round" stroke-linejoin="round"/></svg></span>`;
      const settings = `<div class="settings" style="left:300px;top:118px;width:690px;height:430px;z-index:5">
        <div class="side"><div class="lights"><i></i><i></i><i></i></div>
          <div class="ssearch">${sym("search", 12, 1.6)}${tr("Search")}</div>
          ${sgroup("Taskbar")}${srow("bar", "Bar", true)}${srow("tabs", "Taskbar buttons")}
          ${sgroup("Windows")}${srow("switcher", "Window Switcher")}${srow("split", "Tiling")}
          ${sgroup("App")}${srow("gear", "General")}${srow("bubble", "Feedback")}</div>
        <div class="detail"><h4>${tr("Bar")}</h4><div class="group">
          ${frow("Style", pop("Liquid Glass"))}
          ${frow("Bar tint", `<span class="slider"><span style="font-size:11px">○</span><span class="track"><b></b><i></i></span><span style="font-size:11px">●</span></span>`)}
          ${frow("Size", pop("Normal"))}
          ${frow("Compact on other displays", `<span class="toggle"></span>`)}
          ${frow("Hide bar", pop("Off"))}
          ${frow("With the Dock", pop("Cover the Dock"))}
          ${frow("Maximized windows stop above the bar", `<span class="toggle on"></span>`)}
        </div></div></div>`;
      return desktop(wins + settings + bar(items, "glass"));
    },

    displays: () => {
      const small = { w: 800, h: 450, scale: 576 / 800 };
      const left = desktop(
        win({ x: 60, y: 50, w: 470, h: 320, title: "Inbox — 3 unread", kind: "mail", z: 2 }) +
        win({ x: 380, y: 120, w: 360, h: 260, title: "zsh — 80×24", kind: "terminal", z: 1, inactive: true }) +
        bar([{ start: true }, { pin: "files" }, { pin: "music" },
          { app: "mail", title: "Inbox — 3 unread", badge: "3", focused: true },
          { app: "terminal", title: "zsh — 80×24" }]), small);
      const right = desktop(
        win({ x: 200, y: 44, w: 540, h: 340, title: "Roadmap 2026", kind: "browser", z: 2 }) +
        win({ x: 40, y: 90, w: 360, h: 280, title: "quarterly-report.md", kind: "notes", z: 1, inactive: true }) +
        bar([{ app: "browser", title: "Roadmap 2026", focused: true },
          { app: "notes", title: "quarterly-report.md" },
          { app: "browser", title: "WiBar — Release notes", min: true }]), small);
      const monitor = (x, name, inner) => `
        <div class="monitor" style="left:${x}px;top:150px;width:596px;height:344px">
          <div class="bezel"><div class="glass">${inner}</div></div>
          <div class="name">${tr(name)}</div></div>`;
      return `<div class="screen"><div class="desk-room"></div>${monitor(34, "Built-in Display", left)}${monitor(650, "External Display", right)}</div>`;
    },
  };

  // ---- Mounting ----------------------------------------------------------

  // Rect of an element in unscaled screen points.
  function rectIn(screen) {
    return (el) => {
      const s = screen.getBoundingClientRect();
      const r = el.getBoundingClientRect();
      const k = s.width / screen.offsetWidth;
      return { x: (r.left - s.left) / k, y: (r.top - s.top) / k, w: r.width / k, h: r.height / k };
    };
  }

  function fit(stage) {
    const screen = stage.querySelector(":scope > .screen");
    if (screen) screen.style.transform = `scale(${stage.clientWidth / SCREEN_W})`;
  }

  function mount(stage, name) {
    const scene = SCENES[name];
    const html = typeof scene === "function" ? scene() : scene.html();
    stage.innerHTML = html;
    fit(stage);
    const screen = stage.querySelector(":scope > .screen");
    if (scene.layout) scene.layout(screen, rectIn(screen));
    return screen;
  }

  // ---- The animated demo -------------------------------------------------

  const DEMO_LENGTH = 10.6;
  const clamp01 = (v) => Math.min(1, Math.max(0, v));
  const ease = (p) => (p < 0.5 ? 4 * p * p * p : 1 - Math.pow(-2 * p + 2, 3) / 2);
  const lerp = (a, b, p) => a + (b - a) * p;
  const CLICKS = [[1.6, 1.75], [2.6, 2.75], [3.8, 3.95], [5.5, 5.65], [9.0, 9.15], [10.0, 10.15]];

  function demoState(t) {
    const s = { front: "mail", minimized: 0, menu: 0 };
    if (t >= 1.7) s.front = "roadmap";
    if (t >= 2.7) {
      s.minimized = ease(clamp01((t - 2.7) / 0.4));
      s.front = "mail";
    }
    if (t >= 3.9) {
      s.minimized = 1 - ease(clamp01((t - 3.9) / 0.4));
      s.front = "roadmap";
    }
    if (t >= 5.6) s.menu = ease(clamp01((t - 5.6) / 0.18));
    if (t >= 9.1) s.menu = 1 - ease(clamp01((t - 9.1) / 0.15));
    if (t >= 10.05) s.front = "mail";
    return s;
  }

  function createDemo(stage) {
    stage.innerHTML = heroDesktop({ extra: startMenu({ id: "demo-menu" }) + CURSOR });
    fit(stage);
    const screen = stage.querySelector(":scope > .screen");
    const rectOf = rectIn(screen);
    const center = (el) => { const r = rectOf(el); return [r.x + r.w / 2, r.y + r.h / 2]; };
    const q = (sel) => screen.querySelector(sel);

    const menu = q("#demo-menu");
    const cursor = q(".cursor");
    const hoverables = [...screen.querySelectorAll(".bar [data-id], #demo-menu .row")]
      .map((el) => ({ el, r: rectOf(el) }));
    const tabs = Object.fromEntries(HERO_TABS.map((t) => [t.id, q(`.bar [data-id="${t.id}"]`)]));
    const wins = Object.fromEntries(Object.keys(HERO_WINDOWS).map((k) => [k, q(`#w-${k}`)]));

    const M = center(tabs.mail);
    const R = center(tabs.roadmap);
    const S = center(q('[data-id="start"]'));
    const O = center(q('#demo-menu [data-row="Order windows by app"]'));
    O[0] -= 40;
    const PATH = [[0, M], [0.6, M], [1.5, R], [4.6, R], [5.4, S], [6.0, S], [6.8, O], [8.4, O], [8.9, S], [9.2, S], [9.9, M], [DEMO_LENGTH, M]];
    const roadmap = HERO_WINDOWS.roadmap;
    const roadmapTab = center(tabs.roadmap);

    function cursorAt(t) {
      for (let i = 1; i < PATH.length; i++) {
        const [t1, b] = PATH[i];
        const [t0, a] = PATH[i - 1];
        if (t <= t1) {
          const p = ease(clamp01((t - t0) / (t1 - t0)));
          return [lerp(a[0], b[0], p), lerp(a[1], b[1], p)];
        }
      }
      return M;
    }

    function renderAt(t) {
      const s = demoState(t);
      const order = ["notes", "release", "roadmap", "mail"].filter((k) => k !== s.front).concat(s.front);
      order.forEach((k, i) => {
        wins[k].style.zIndex = i + 1;
        wins[k].classList.toggle("inactive", k !== s.front);
      });

      // Minimize: the window shrinks into its own tab.
      const p = s.minimized;
      const k = 1 - 0.95 * p;
      const cx = lerp(roadmap.x + roadmap.w / 2, roadmapTab[0], p);
      const cy = lerp(roadmap.y + roadmap.h / 2, roadmapTab[1], p);
      const w = wins.roadmap;
      w.style.transformOrigin = "0 0";
      w.style.transform = p ? `translate(${cx - (roadmap.w * k) / 2 - roadmap.x}px, ${cy - (roadmap.h * k) / 2 - roadmap.y}px) scale(${k})` : "";
      w.style.opacity = 1 - p * p;
      w.style.visibility = p >= 1 ? "hidden" : "";

      for (const t2 of HERO_TABS) {
        tabs[t2.id].classList.toggle("focused", t2.id === s.front && !(t2.id === "roadmap" && p > 0.5));
      }
      tabs.roadmap.classList.toggle("min", p > 0.5);

      menu.style.opacity = s.menu;
      menu.style.transform = `translateY(${(1 - s.menu) * 10}px)`;
      menu.style.visibility = s.menu > 0 ? "" : "hidden";
      q('[data-id="start"]').classList.toggle("open", s.menu > 0.5);

      const [x, y] = cursorAt(t);
      const down = CLICKS.some(([a, b]) => t >= a && t < b);
      cursor.style.left = `${x}px`;
      cursor.style.top = `${y}px`;
      cursor.style.transform = down ? "scale(0.88)" : "";
      for (const { el, r } of hoverables) {
        const isRow = el.classList.contains("row");
        const inside = x >= r.x && x <= r.x + r.w && y >= r.y && y <= r.y + r.h;
        el.classList.toggle("hover", inside && (!isRow || s.menu > 0.9));
      }
    }

    return { renderAt, length: DEMO_LENGTH };
  }

  // ---- Page wiring ---------------------------------------------------------

  const params = new URLSearchParams(location.search);
  const shot = params.get("shot");

  if (shot) {
    // Capture mode (site/tools/capture.mjs): one scene at exactly 1280×720.
    document.documentElement.classList.add("shot");
    const stage = document.createElement("div");
    stage.className = "stage";
    document.body.replaceChildren(stage);
    if (shot === "demo") {
      window.WiBarDemo = createDemo(stage);
      window.WiBarDemo.renderAt(Number(params.get("t") || 0));
    } else {
      mount(stage, shot);
    }
    return;
  }

  for (const stage of document.querySelectorAll(".stage[data-scene]")) {
    mount(stage, stage.dataset.scene);
    new ResizeObserver(() => fit(stage)).observe(stage);
  }

  const demoStage = document.querySelector(".stage[data-demo]");
  if (demoStage) {
    const demo = createDemo(demoStage);
    new ResizeObserver(() => fit(demoStage)).observe(demoStage);
    const toggle = document.querySelector("[data-demo-toggle]");
    const reduced = matchMedia("(prefers-reduced-motion: reduce)").matches;
    let playing = !reduced;
    let visible = true;
    let elapsed = reduced ? 1.8 : 0;
    let last = null;

    const frame = (now) => {
      if (playing && visible) {
        if (last !== null) elapsed = (elapsed + (now - last) / 1000) % demo.length;
        last = now;
        demo.renderAt(elapsed);
      } else {
        last = null;
      }
      requestAnimationFrame(frame);
    };
    demo.renderAt(elapsed);
    requestAnimationFrame(frame);

    const syncToggle = () => {
      toggle.textContent = tr(playing ? "Pause" : "Play");
      toggle.setAttribute("aria-pressed", String(!playing));
    };
    toggle?.addEventListener("click", () => { playing = !playing; syncToggle(); });
    if (toggle) syncToggle();
    new IntersectionObserver(([entry]) => { visible = entry.isIntersecting; }).observe(demoStage);
  }
})();
