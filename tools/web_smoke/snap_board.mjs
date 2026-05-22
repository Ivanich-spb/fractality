import { createServer } from "node:http";
import { readFile } from "node:fs/promises";
import path from "node:path";
const root = "/Users/ivanich/Documents/fractality/export/web";
const port = 8077;
const server = createServer(async (req, res) => {
  try {
    const url = new URL(req.url || "/", `http://127.0.0.1:${port}`);
    const p = url.pathname === "/" ? "/index.html" : url.pathname;
    const file = path.resolve(root, "." + decodeURIComponent(p));
    if (!file.startsWith(path.resolve(root))) { res.writeHead(403); res.end(); return; }
    const data = await readFile(file);
    const ext = path.extname(file);
    const ct = { ".html":"text/html",".js":"text/javascript",".wasm":"application/wasm",".pck":"application/octet-stream",".png":"image/png",".ico":"image/x-icon" }[ext] || "application/octet-stream";
    res.writeHead(200, { "content-type": ct }); res.end(data);
  } catch { res.writeHead(404); res.end(); }
});
await new Promise(r => server.listen(port, "127.0.0.1", r));
const { chromium } = await import("playwright");
const browser = await chromium.launch({ headless: true });
const ctx = await browser.newContext({ viewport: { width: 960, height: 540 } });
const page = await ctx.newPage();
await page.goto(`http://127.0.0.1:${port}/`, { waitUntil: "domcontentloaded" });
await page.waitForSelector("canvas", { state: "visible", timeout: 15000 });
// дать сплэшу полностью отыграть и кликнуть Skip несколько раз
for (let i = 0; i < 8; i++) {
  await page.waitForTimeout(1500);
  await page.mouse.click(910, 510); // Skip
}
// должны быть в Choose mode → кликаем Start (центр-низ)
await page.mouse.click(480, 378);
await page.waitForTimeout(4000);
await page.screenshot({ path: "/tmp/board_snapshot.png", fullPage: false });
await browser.close();
await new Promise(r => server.close(r));
console.log("saved /tmp/board_snapshot.png");
