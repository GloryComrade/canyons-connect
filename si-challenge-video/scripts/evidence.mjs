// Screenshot the source page for the Pew fact (evidence visual).
import { chromium } from 'playwright';
const url = 'https://www.pewresearch.org/social-trends/2025/03/13/pressures-teens-are-facing/';
const browser = await chromium.launch({ channel: 'chrome' });
const page = await browser.newPage({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 2 });
await page.goto(url, { waitUntil: 'domcontentloaded', timeout: 60000 });
await page.waitForTimeout(4000);
// close cookie banners if any
for (const t of ['Accept', 'I agree', 'Close', 'Got it']) {
  const b = page.getByRole('button', { name: t });
  if (await b.count()) { await b.first().click().catch(() => {}); }
}
await page.screenshot({ path: 'assets/evidence/pew-top.png' });
const loc = page.getByText(/pressure to get good grades/i).first();
if (await loc.count()) {
  await loc.scrollIntoViewIfNeeded();
  await page.evaluate(() => window.scrollBy(0, -250));
  await page.waitForTimeout(800);
  await page.screenshot({ path: 'assets/evidence/pew-fact.png' });
  console.log('fact text:', (await loc.textContent()).slice(0, 300));
}
console.log('title:', await page.title());
await browser.close();
