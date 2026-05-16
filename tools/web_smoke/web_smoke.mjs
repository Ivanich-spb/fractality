#!/usr/bin/env node
import { createServer } from "node:http";
import { spawn } from "node:child_process";
import { mkdir, readFile } from "node:fs/promises";
import { existsSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const scriptDir = path.dirname(fileURLToPath(import.meta.url));
const repoRoot = path.resolve(scriptDir, "../..");
const godotBin = process.env.GODOT_BIN || path.join(repoRoot, "Godot.app/Contents/MacOS/Godot");
const exportDir = path.join(repoRoot, "export/web");
const exportPath = path.join(exportDir, "index.html");
const outputDir = path.join(scriptDir, "output");
const port = Number(process.env.WEB_SMOKE_PORT || "8060");

async function main() {
	if (!existsSync(godotBin)) {
		throw new Error(`Godot binary not found: ${godotBin}. Set GODOT_BIN to override.`);
	}

	const { chromium, devices } = await loadPlaywright();
	await mkdir(exportDir, { recursive: true });
	await mkdir(outputDir, { recursive: true });
	await run(godotBin, ["--headless", "--export-release", "Web MVP", exportPath], repoRoot);

	const server = await startServer(exportDir, port);
	let browser;
	try {
		browser = await chromium.launch({ headless: true });
		const desktop = await smokePage(browser, `http://127.0.0.1:${port}/`, {
			name: "desktop-960x540",
			viewport: { width: 960, height: 540 },
			screenshotPath: path.join(outputDir, "desktop-960x540.png"),
		});
		const mobile = await smokePage(browser, `http://127.0.0.1:${port}/`, {
			name: "mobile-landscape",
			viewport: { width: 800, height: 360 },
			device: devices["Pixel 5 landscape"],
			screenshotPath: path.join(outputDir, "mobile-landscape.png"),
		});
		const errors = [...desktop.errors, ...mobile.errors];
		if (errors.length > 0) {
			throw new Error(`Web smoke found boot errors:\n${errors.join("\n")}`);
		}
		console.log(`Web smoke passed. Screenshots: ${desktop.screenshotPath}, ${mobile.screenshotPath}`);
	} finally {
		if (browser) {
			await browser.close();
		}
		await new Promise((resolve) => server.close(resolve));
	}
}

async function loadPlaywright() {
	try {
		return await import("playwright");
	} catch (error) {
		throw new Error("Playwright package is not available. Install it locally with `npm install --save-dev playwright` or run from an environment that provides Playwright.");
	}
}

async function run(command, args, cwd) {
	await new Promise((resolve, reject) => {
		const child = spawn(command, args, { cwd, stdio: "inherit" });
		child.on("error", reject);
		child.on("exit", (code) => {
			if (code === 0) {
				resolve();
			} else {
				reject(new Error(`${path.basename(command)} exited with code ${code}`));
			}
		});
	});
}

async function startServer(root, requestedPort) {
	const server = createServer(async (request, response) => {
		try {
			const url = new URL(request.url || "/", `http://127.0.0.1:${requestedPort}`);
			const requestedPath = url.pathname === "/" ? "/index.html" : url.pathname;
			const filePath = path.resolve(root, `.${decodeURIComponent(requestedPath)}`);
			if (!filePath.startsWith(path.resolve(root))) {
				response.writeHead(403);
				response.end("Forbidden");
				return;
			}
			const bytes = await readFile(filePath);
			response.writeHead(200, { "content-type": contentType(filePath) });
			response.end(bytes);
		} catch (_error) {
			response.writeHead(404);
			response.end("Not found");
		}
	});
	await new Promise((resolve, reject) => {
		server.once("error", reject);
		server.listen(requestedPort, "127.0.0.1", resolve);
	});
	return server;
}

async function smokePage(browser, url, options) {
	const errors = [];
	const contextOptions = {
		viewport: options.viewport,
	};
	if (options.device) {
		Object.assign(contextOptions, options.device, { viewport: options.viewport });
	}
	const context = await browser.newContext(contextOptions);
	const page = await context.newPage();
	page.on("console", (message) => {
		if (message.type() === "error") {
			errors.push(`[${options.name}] console: ${message.text()}`);
		}
	});
	page.on("pageerror", (error) => errors.push(`[${options.name}] pageerror: ${error.message}`));
	page.on("requestfailed", (request) => {
		errors.push(`[${options.name}] request failed: ${request.url()} ${request.failure()?.errorText || ""}`);
	});

	await page.goto(url, { waitUntil: "domcontentloaded" });
	await page.waitForSelector("canvas", { state: "visible", timeout: 15000 });
	for (const delayMs of [1500, 2500, 3500]) {
		await page.waitForTimeout(delayMs);
		await page.mouse.click(options.viewport.width - 62, options.viewport.height - 36);
	}
	await page.waitForTimeout(11000);
	await page.screenshot({ path: options.screenshotPath, fullPage: false });
	await context.close();
	return { errors, screenshotPath: options.screenshotPath };
}

function contentType(filePath) {
	const ext = path.extname(filePath);
	return {
		".html": "text/html; charset=utf-8",
		".js": "text/javascript; charset=utf-8",
		".wasm": "application/wasm",
		".pck": "application/octet-stream",
		".png": "image/png",
		".jpg": "image/jpeg",
		".jpeg": "image/jpeg",
		".ico": "image/x-icon",
	}[ext] || "application/octet-stream";
}

main().catch((error) => {
	console.error(error.message);
	process.exit(1);
});
