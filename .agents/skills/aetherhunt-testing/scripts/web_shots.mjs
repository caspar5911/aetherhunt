// Plays Aetherhunt's web build in headless Chromium and saves screenshots; prints console errors.
// Usage: node web_shots.mjs <output-prefix> [url]
//   Needs `playwright-core` (npm i playwright-core) and a Chromium: set CHROME to its executable
//   (e.g. Playwright's chrome-headless-shell). Serve build/web first (see SKILL.md section 6).
import { chromium } from 'playwright-core';

const out = process.argv[2] ?? 'web';
const url = process.argv[3] ?? 'http://127.0.0.1:8151/index.html';
const browser = await chromium.launch({
  executablePath: process.env.CHROME,
  args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await (await browser.newContext({ viewport: { width: 1280, height: 720 } })).newPage();
const logs = [];
page.on('console', (m) => logs.push(`${m.type()}: ${m.text()}`));
page.on('pageerror', (e) => logs.push(`pageerror: ${e.message}`));

await page.goto(url);
await page.waitForTimeout(12000); // (the engine and game load)
await page.screenshot({ path: `${out}-1-home.png` });

// The home screen's HUNT button is bottom right; Practice is left of it.
await page.mouse.click(1105, 655);
await page.waitForTimeout(6000);
await page.screenshot({ path: `${out}-2-hunt-start.png` });

// Walk north towards the monster while holding attack, then a skill tap and a drag-aimed skill.
await page.keyboard.down('KeyW');
await page.keyboard.down('KeyJ');
await page.waitForTimeout(5000);
await page.keyboard.up('KeyW');
await page.screenshot({ path: `${out}-3-walk-attack.png` });
await page.keyboard.press('KeyK');
await page.waitForTimeout(600);
const u = 720 * 0.24; // (button layout unit: see client/ui/touch_controls.gd)
const [sx, sy] = [1280 - 1.43 * u, 720 - 1.43 * u]; // (the second skill button)
await page.mouse.move(sx, sy);
await page.mouse.down();
await page.mouse.move(sx - 120, sy - 40, { steps: 6 });
await page.waitForTimeout(400);
await page.screenshot({ path: `${out}-4-drag-aim.png` });
await page.mouse.up();
await page.keyboard.up('KeyJ');
await page.waitForTimeout(1500);
await page.screenshot({ path: `${out}-5-after.png` });

const bad = logs.filter((l) => /error|warn/i.test(l));
console.log(bad.length ? bad.slice(0, 20).join('\n') : 'no console errors or warnings');
await browser.close();
