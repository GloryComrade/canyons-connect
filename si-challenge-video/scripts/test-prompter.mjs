// Smoke test for output/prompter.html with a fake camera: follow mode for a few seconds, then line mode.
import { chromium } from 'playwright';
const browser = await chromium.launch({ channel: 'chrome', args: ['--use-fake-ui-for-media-stream', '--use-fake-device-for-media-stream', '--autoplay-policy=no-user-gesture-required'] });
const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 }, acceptDownloads: true, permissions: ['camera', 'microphone'] });
const page = await ctx.newPage();
page.on('pageerror', (e) => console.log('ERR', e.message));
await page.goto('http://localhost:8767/prompter.html');
await page.waitForTimeout(800);
console.log('status:', await page.textContent('#status'));
await page.click('#camBtn');
await page.waitForTimeout(800);
await page.click('#followBtn');
await page.waitForTimeout(9000);
console.log('follow now:', await page.textContent('#now'), '| next:', await page.textContent('#next'));
await page.screenshot({ path: 'stills/prompter-follow.png' });
const dls = [];
page.on('download', (d) => dls.push(d.suggestedFilename()));
await page.click('#stopBtn');
await page.waitForTimeout(2000);
await page.click('#lineBtn');
await page.waitForTimeout(500);
for (const k of ['Space', 'Space', 'Space', 'r', 'Space', 'Space']) { await page.keyboard.press(k); await page.waitForTimeout(400); }
console.log('line now:', await page.textContent('#meta'));
await page.click('#stopBtn');
await page.waitForTimeout(2000);
console.log('downloads:', dls);
await browser.close();
