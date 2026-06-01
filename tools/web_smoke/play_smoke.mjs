#!/usr/bin/env node
// Прогон первой партии в реальном браузере: R3-проверка (нет boot/console
// ошибок во время игры) + источник геймплейных скриншотов и GIF (R2).
// Экспорт билда должен быть уже собран (npm run smoke / web_smoke.mjs делают это).
import { createServer } from "node:http";
import { readFile, mkdir } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { execFile } from "node:child_process";

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, "../..");
const root = path.join(repoRoot, "export/web");
const outDir = path.join(here, "output");
const port = 8079;

const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url || "/", `http://127.0.0.1:${port}`);
    const p = url.pathname === "/" ? "/index.html" : url.pathname;
    const file = path.resolve(root, "." + decodeURIComponent(p));
    if (!file.startsWith(path.resolve(root))) { res.writeHead(403); res.end(); return; }
    const data = await readFile(file);
    const ext = path.extname(file);
    const ct = { ".html":"text/html",".js":"text/javascript",".wasm":"application/wasm",".pck":"application/octet-stream",".png":"image/png",".ico":"image/x-icon" }[ext] || "application/octet-stream";
    res.writeHead(200, { "content-type": ct, "cross-origin-opener-policy":"same-origin", "cross-origin-embedder-policy":"require-corp" });
    res.end(data);
  } catch { res.writeHead(404); res.end(); }
});

await mkdir(outDir, { recursive: true });
await new Promise(r => server.listen(port, "127.0.0.1", r));

const { chromium } = await import("playwright");
const browser = await chromium.launch({ headless: true });
const ctx = await browser.newContext({
  viewport: { width: 960, height: 540 },
  recordVideo: { dir: outDir, size: { width: 960, height: 540 } },
});
const page = await ctx.newPage();
const errors = [];
page.on("console", m => { if (m.type() === "error") errors.push("console: " + m.text()); });
page.on("pageerror", e => errors.push("pageerror: " + e.message));
page.on("requestfailed", r => errors.push("requestfailed: " + r.url()));

await page.goto(`http://127.0.0.1:${port}/`, { waitUntil: "domcontentloaded" });
await page.waitForSelector("canvas", { state: "visible", timeout: 15000 });
for (let i = 0; i < 8; i++) { await page.waitForTimeout(1200); await page.mouse.click(910, 510); }
await page.waitForTimeout(1500);
await page.screenshot({ path: path.join(outDir, "gameplay-menu.png") });

await page.mouse.click(480, 463); // Start
await page.waitForTimeout(3000);
await page.screenshot({ path: path.join(outDir, "gameplay-match-start.png") });

// Центры клеток (960x540): board_center + (cell_col-1, cell_row-1)*36.
const bx = [345, 480, 615], by = [120, 245, 370];
const cell = (b, c) => [bx[b % 3] + ((c % 3) - 1) * 36, by[Math.floor(b / 3)] + (Math.floor(c / 3) - 1) * 36];
const moves = [[4,4],[4,0],[0,0],[0,4],[4,8],[8,8],[8,4],[4,2],[2,4],[4,6],[6,4],[4,1],[1,4],[4,3],[3,4]];
for (const [b, c] of moves) {
  const [x, y] = cell(b, c);
  await page.mouse.click(x, y);
  await page.waitForTimeout(1100);
}
await page.waitForTimeout(800);
await page.screenshot({ path: path.join(outDir, "gameplay-match-played.png") });

await browser.close(); // финализирует video
await new Promise(r => server.close(r));

// webm → gif (если есть ffmpeg)
const fs = await import("node:fs/promises");
const files = await fs.readdir(outDir);
const webm = files.filter(f => f.endsWith(".webm")).sort().pop();
if (webm) {
  const gif = path.join(outDir, "gameplay.gif");
  await new Promise((resolve) => {
    // -ss 11: пропускаем Godot boot + splash skip, чтобы GIF начинался с игры.
    execFile("ffmpeg", ["-y", "-ss", "11", "-i", path.join(outDir, webm),
      "-vf", "fps=12,scale=480:-1:flags=lanczos", gif],
      (err) => { console.log(err ? "ffmpeg gif skipped: " + err.message : "gif: " + gif); resolve(); });
  });
}

if (errors.length) {
  console.error("PLAY SMOKE FAILED — ошибки во время партии:\n" + errors.join("\n"));
  process.exit(1);
}
console.log("Play smoke passed. Скриншоты и GIF в " + outDir);
