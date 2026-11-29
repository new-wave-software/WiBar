// Renders the site's HTML mockups to PNG screenshots and an animated GIF
// (site/assets/screens/) with headless Chrome over the DevTools protocol.
//
//   node site/tools/capture.mjs
//
// Needs Google Chrome (or CHROME=/path/to/chrome) and ffmpeg on PATH.
import { spawn, execFileSync } from "node:child_process";
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const site = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const out = join(site, "assets", "screens");
const page = pathToFileURL(join(site, "index.html")).href;
const chromePath = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const port = 9333;

const STILLS = [
  { name: "hero", shot: "demo", t: 1.9 },
  { name: "context-menu", shot: "context" },
  { name: "displays", shot: "displays" },
  { name: "start-menu", shot: "start" },
  { name: "settings", shot: "settings" },
];
const GIF = { name: "demo", fps: 15, width: 960 };

mkdirSync(out, { recursive: true });
const profile = mkdtempSync(join(tmpdir(), "wibar-capture-"));
const chrome = spawn(chromePath, [
  "--headless=new", `--remote-debugging-port=${port}`, `--user-data-dir=${profile}`,
  "--hide-scrollbars", "--allow-file-access-from-files", "about:blank",
], { stdio: "ignore" });

try {
  const target = await openTarget();
  const cdp = await connect(target.webSocketDebuggerUrl);
  await cdp.send("Page.enable");

  const load = async (shot, scale, t = 0) => {
    await cdp.send("Emulation.setDeviceMetricsOverride",
      { width: 1280, height: 720, deviceScaleFactor: scale, mobile: false });
    const loaded = cdp.once("Page.loadEventFired");
    await cdp.send("Page.navigate", { url: `${page}?shot=${shot}&t=${t}` });
    await loaded;
    await cdp.send("Runtime.evaluate", { expression: "document.fonts.ready", awaitPromise: true });
  };
  const screenshot = async (file) => {
    const { data } = await cdp.send("Page.captureScreenshot", { format: "png" });
    writeFileSync(file, Buffer.from(data, "base64"));
  };

  for (const still of STILLS) {
    await load(still.shot, 2, still.t ?? 0);
    await screenshot(join(out, `${still.name}.png`));
    console.log(`${still.name}.png`);
  }

  // GIF: step the demo's clock frame by frame, then let ffmpeg build a palette.
  const frames = mkdtempSync(join(tmpdir(), "wibar-frames-"));
  await load("demo", 1);
  const { result } = await cdp.send("Runtime.evaluate", { expression: "WiBarDemo.length", returnByValue: true });
  const count = Math.round(result.value * GIF.fps);
  for (let i = 0; i < count; i++) {
    await cdp.send("Runtime.evaluate", { expression: `WiBarDemo.renderAt(${i / GIF.fps})` });
    await screenshot(join(frames, `f${String(i).padStart(4, "0")}.png`));
  }
  execFileSync("ffmpeg", [
    "-y", "-loglevel", "error", "-framerate", String(GIF.fps), "-i", join(frames, "f%04d.png"),
    "-vf", `scale=${GIF.width}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=192:stats_mode=diff[p];[b][p]paletteuse=dither=sierra2_4a:diff_mode=rectangle`,
    "-loop", "0", join(out, `${GIF.name}.gif`),
  ]);
  rmSync(frames, { recursive: true, force: true });
  console.log(`${GIF.name}.gif (${count} frames)`);
  cdp.close();
} finally {
  const exited = new Promise((r) => chrome.once("exit", r));
  chrome.kill();
  await exited;
  rmSync(profile, { recursive: true, force: true });
}

async function openTarget() {
  for (let attempt = 0; attempt < 50; attempt++) {
    try {
      const res = await fetch(`http://127.0.0.1:${port}/json/new?about:blank`, { method: "PUT" });
      if (res.ok) return res.json();
    } catch {}
    await new Promise((r) => setTimeout(r, 200));
  }
  throw new Error("Chrome did not start");
}

function connect(url) {
  const ws = new WebSocket(url);
  let nextId = 0;
  const pending = new Map();
  const waiters = new Map();
  ws.onmessage = ({ data }) => {
    const msg = JSON.parse(data);
    if (msg.id && pending.has(msg.id)) {
      const { resolve, reject } = pending.get(msg.id);
      pending.delete(msg.id);
      msg.error ? reject(new Error(msg.error.message)) : resolve(msg.result);
    } else if (msg.method && waiters.has(msg.method)) {
      waiters.get(msg.method)(msg.params);
      waiters.delete(msg.method);
    }
  };
  return new Promise((ready) => {
    ws.onopen = () => ready({
      send: (method, params = {}) => new Promise((resolve, reject) => {
        const id = ++nextId;
        pending.set(id, { resolve, reject });
        ws.send(JSON.stringify({ id, method, params }));
      }),
      once: (method) => new Promise((resolve) => waiters.set(method, resolve)),
      close: () => ws.close(),
    });
  });
}
