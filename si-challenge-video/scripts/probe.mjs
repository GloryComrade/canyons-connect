// Explore the app: sign in (mock), visit screens, screenshot, dump visible labels.
// Usage: node scripts/probe.mjs <base-url> <outdir> [routes...]
import { chromium } from 'playwright';
import fs from 'fs';

const base = process.argv[2] || 'http://localhost:8765';
const out = process.argv[3] || 'explore';
const routes = process.argv.slice(4);
fs.mkdirSync(out, { recursive: true });

const browser = await chromium.launch({
  channel: 'chrome',
  headless: process.env.HEADED ? false : true,
  args: ['--enable-unsafe-webgpu', '--enable-features=Vulkan'],
});
const page = await browser.newPage({ viewport: { width: 1280, height: 720 }, colorScheme: 'dark' });
page.on('console', (m) => { if (m.type() === 'error') console.log('console error:', m.text().slice(0, 200)); });

async function semantics() {
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
  await page.waitForTimeout(400);
}
async function labels() {
  return page.evaluate(() => [...document.querySelectorAll('flt-semantics [role], flt-semantics span, flt-semantics')]
    .map((e) => (e.getAttribute('aria-label') || e.textContent || '').trim()).filter(Boolean)
    .filter((v, i, a) => a.indexOf(v) === i).slice(0, 80));
}

await page.goto(base + '/');
await page.waitForTimeout(5000);
await semantics();
console.log('gpu:', await page.evaluate(() => !!navigator.gpu), 'si bridge:', await page.evaluate(() => !!window.canyonsSI));
await page.screenshot({ path: `${out}/00-start.png` });
console.log('start labels:', JSON.stringify(await labels()));
// Sign in (mock): click a button containing "Sign in" / "Continue"
const btn = page.getByRole('button').filter({ hasText: /sign in|continue|google/i }).first();
if (await btn.count()) { await btn.click(); await page.waitForTimeout(2500); }
await semantics();
for (const r of ['home', ...routes]) {
  await page.goto(`${base}/#/${r}`);
  await page.waitForTimeout(2500);
  await semantics();
  await page.screenshot({ path: `${out}/${r.replace(/\//g, '_')}.png`, fullPage: false });
  console.log(`[${r}]`, JSON.stringify(await labels()));
}
await browser.close();
