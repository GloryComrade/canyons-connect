import { chromium } from 'playwright';
import fs from 'fs';
const base = 'http://localhost:8765';
fs.mkdirSync('build/probe', { recursive: true });
const b = await chromium.launch({ channel: 'chrome', headless: true });
const page = await b.newPage({ viewport: { width: 1280, height: 720 }, colorScheme: 'dark' });
await page.clock.setFixedTime(new Date('2026-12-15T19:30:00-07:00'));
const sem = async () => { await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await page.waitForTimeout(300); };
await page.goto(base + '/'); await page.waitForTimeout(4000); await sem();
await page.getByRole('button').filter({ hasText: /continue with google/i }).first().click();
await page.waitForTimeout(2500);
await page.goto(base + '/#/home'); await page.waitForTimeout(2500); await sem();
await page.screenshot({ path: 'build/probe/home.png' });
for (const [name, y] of [['r300', 300], ['r360', 360], ['r425', 425], ['r490', 490], ['r555', 555]]) {
  await page.mouse.click(43, y); await page.waitForTimeout(3500); await sem();
  await page.screenshot({ path: `build/probe/${name}.png` });
  const t = await page.evaluate(() => document.body.innerText);
  console.log('==', name, page.url(), '\n', t.slice(0, 700).replace(/\n+/g, ' | '));
  console.log('  AI hits:', (t.match(/\bAI\b|artificial intelligence/gi) || []).length);
}
await b.close();
