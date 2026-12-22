// Turn on the SI study helper for real and ask questions. Keeps a browser
// profile in .chrome-profile so the model download is cached.
// Usage: node scripts/si-test.mjs <base-url> <outdir> "question 1" "question 2"
import { chromium } from 'playwright';
import fs from 'fs';

const base = process.argv[2] || 'http://localhost:8765';
const out = process.argv[3] || 'explore/si';
const questions = process.argv.slice(4);
fs.mkdirSync(out, { recursive: true });

const ctx = await chromium.launchPersistentContext('.chrome-profile', {
  channel: 'chrome',
  headless: !process.env.HEADED,
  viewport: { width: 1280, height: 720 },
  colorScheme: 'dark',
  args: ['--enable-unsafe-webgpu'],
});
const page = ctx.pages()[0] || (await ctx.newPage());
if (process.env.FAKE_TIME) await page.clock.setFixedTime(new Date(process.env.FAKE_TIME));
page.on('console', (m) => { if (m.type() === 'error') console.log('console error:', m.text().slice(0, 300)); });
const sem = async () => { await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await page.waitForTimeout(300); };

await page.goto(base + '/');
await page.waitForTimeout(4000);
await sem();
await page.getByRole('button').filter({ hasText: /continue with google/i }).first().click();
await page.waitForTimeout(2000);
await page.goto(base + '/#/si-helper');
await page.waitForTimeout(2500);
await sem();
const t0 = Date.now();
const turnOn = page.getByRole('button').filter({ hasText: /turn on study helper/i });
if (await turnOn.count()) {
  await turnOn.first().click();
  let last = '';
  while (true) {
    await page.waitForTimeout(3000);
    const p = await page.evaluate(() => window.canyonsSI.isLoaded());
    const txt = await page.evaluate(() => document.body.innerText.match(/Getting ready… \d+%|Starting…|could not start[^\n]*/)?.[0] || '');
    if (txt !== last) { console.log(Math.round((Date.now() - t0) / 1000) + 's', txt); last = txt; }
    if (p || /could not/.test(txt)) break;
    if (Date.now() - t0 > 15 * 60 * 1000) { console.log('timeout'); break; }
  }
}
console.log('loaded in', Math.round((Date.now() - t0) / 1000), 's');
await page.waitForTimeout(1500);
await sem();
await page.screenshot({ path: `${out}/ready.png` });
let i = 0;
for (const q of questions) {
  i++;
  await page.mouse.click(600, 680);
  await page.waitForTimeout(300);
  await page.keyboard.type(q, { delay: 20 });
  await page.keyboard.press('Enter');
  const s = Date.now();
  // wait until the "SI can make mistakes" footer count matches i
  while (Date.now() - s < 180000) {
    await page.waitForTimeout(1000);
    await sem();
    const n = await page.evaluate(() => (document.body.innerText.match(/SI can make mistakes/g) || []).length);
    if (n >= i) break;
  }
  console.log(`Q${i} answered in ${Math.round((Date.now() - s) / 1000)}s`);
  await page.screenshot({ path: `${out}/q${i}.png` });
}
const text = await page.evaluate(() => [...document.querySelectorAll('flt-semantics')].map((e) => e.textContent).filter((t) => /Study helper/.test(t)).pop());
console.log('TRANSCRIPT:\n' + text);
await ctx.close();
