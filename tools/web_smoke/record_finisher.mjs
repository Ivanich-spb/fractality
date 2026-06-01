#!/usr/bin/env node
// Записывает killer finisher-GIF из demo-режима (?demo=finisher).
// Требует уже собранный export/web (с finisher-demo кодом). Пишет
// output/finisher.gif через playwright video + ffmpeg.
import { createServer } from "node:http";
import { readFile, mkdir, readdir, rm } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { execFile } from "node:child_process";

const here = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(here, "../..");
const root = path.join(repoRoot, "export/web");
const outDir = path.join(here, "output");
const port = 8081;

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
// убираем старые webm, чтобы взять свежий
for (const f of await readdir(outDir)) if (f.endsWith(".webm")) await rm(path.join(outDir, f));
await new Promise(r => server.listen(port, "127.0.0.1", r));

const { chromium } = await import("playwright");
const browser = await chromium.launch({ headless: true });
const ctx = await browser.newContext({
  viewport: { width: 960, height: 540 },
  recordVideo: { dir: outDir, size: { width: 960, height: 540 } },
});
const page = await ctx.newPage();
const errors = [];
page.on("pageerror", e => errors.push("pageerror: " + e.message));
await page.goto(`http://127.0.0.1:${port}/?demo=finisher`, { waitUntil: "domcontentloaded" });
await page.waitForSelector("canvas", { state: "visible", timeout: 15000 });
// демо стартует автоматически; ждём ~2 цикла finisher (Scorched Paw + Sub-Furro)
await page.waitForTimeout(20000);
await browser.close();
await new Promise(r => server.close(r));

const webm = (await readdir(outDir)).filter(f => f.endsWith(".webm")).sort().pop();
if (!webm) { console.error("video not recorded"); process.exit(1); }
const gif = path.join(outDir, "finisher.gif");
await new Promise((resolve, reject) => {
  // trim первые 3с (загрузка wasm), 14fps, 520px ширина
  execFile("ffmpeg", ["-y", "-ss", "3", "-i", path.join(outDir, webm),
    "-vf", "fps=14,scale=520:-1:flags=lanczos", gif],
    (err) => err ? reject(err) : resolve());
});
console.log("finisher gif: " + gif + (errors.length ? "\nerrors: " + errors.join("\n") : ""));
