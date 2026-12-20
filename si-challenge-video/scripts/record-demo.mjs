// Real screen recording of the demo story (mock data, fake clock = Tue 7:30 PM).
// Writes demo/demo-raw.webm and demo/marks.json (seconds into the recording).
// Usage: node scripts/record-demo.mjs http://localhost:8765
import { chromium } from 'playwright';
import fs from 'fs';

const base = process.argv[2] || 'http://localhost:8765';
fs.mkdirSync('demo/raw', { recursive: true });
for (const f of fs.readdirSync('demo/raw')) fs.unlinkSync('demo/raw/' + f);

const ctx = await chromium.launchPersistentContext('.chrome-profile', {
  channel: 'chrome',
  headless: true,
  viewport: { width: 1280, height: 720 },
  colorScheme: 'dark',
  args: ['--enable-unsafe-webgpu'],
  recordVideo: { dir: 'demo/raw', size: { width: 1280, height: 720 } },
});
const page = ctx.pages()[0] || (await ctx.newPage());
const t0 = Date.now();
const marks = {};
const mark = (k) => { marks[k] = +((Date.now() - t0) / 1000).toFixed(2); console.log(k, marks[k]); };

await page.clock.setFixedTime(new Date('2026-12-15T19:30:00-07:00'));
// Visible cursor (headless Chrome draws none).
await page.addInitScript(() => {
  const add = () => {
    const c = document.createElement('div');
    c.id = 'demo-cursor';
    c.innerHTML = '<svg width="28" height="28" viewBox="0 0 28 28"><path d="M4 2 L4 22 L9.5 17 L13.5 26 L17 24.5 L13 15.8 L20.5 15.8 Z" fill="#fff" stroke="#111" stroke-width="1.6" stroke-linejoin="round"/></svg>';
    Object.assign(c.style, { position: 'fixed', left: '0', top: '0', zIndex: 2147483647, pointerEvents: 'none', transform: 'translate(640px,360px)', filter: 'drop-shadow(0 2px 3px rgba(0,0,0,.5))' });
    document.documentElement.appendChild(c);
    const move = (e) => { c.style.transform = `translate(${e.clientX - 4}px,${e.clientY - 2}px)`; };
    window.addEventListener('pointermove', move, true);
    window.addEventListener('mousemove', move, true);
    window.addEventListener('pointerdown', () => { c.style.scale = '0.85'; }, true);
    window.addEventListener('pointerup', () => { c.style.scale = '1'; }, true);
  };
  if (document.documentElement) add(); else document.addEventListener('DOMContentLoaded', add);
});

const sem = async () => { await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await page.waitForTimeout(200); };
const pos = { x: 640, y: 360 };
async function moveTo(x, y, steps = 28) { await page.mouse.move(x, y, { steps }); pos.x = x; pos.y = y; }
async function clickAt(x, y) { await moveTo(x, y); await page.waitForTimeout(250); await page.mouse.click(x, y); }
async function clickEl(loc) {
  const b = await loc.boundingBox();
  await clickAt(b.x + Math.min(b.width / 2, 160), b.y + b.height / 2);
}
const wait = (ms) => page.waitForTimeout(ms);

// Sign in (cut out of the video).
await page.goto(base + '/');
await wait(4000);
await sem();
await page.getByRole('button').filter({ hasText: /continue with google/i }).first().click();
await wait(2500);
// Warm the image cache so photos are on screen when we visit (cut out of the video).
for (const r of ['/#/photo-drop', '/#/utah-view']) {
  await page.goto(base + r); await wait(2500);
  await page.mouse.wheel(0, 420); await wait(3500);
}
await page.goto(base + '/#/home');
await wait(2500);
await sem();
await page.mouse.move(700, 140);

// 1. Home
mark('home');
await wait(1200);
await moveTo(330, 150);
await wait(1500);
await moveTo(560, 250, 30);
await wait(1200);
// 2. Due soon
await page.mouse.wheel(0, 300);
await wait(600);
mark('due');
await moveTo(240, 230, 30);
await wait(1500);
await moveTo(260, 330, 20);
await wait(2500);
// 3. Grades
await clickAt(43, 165);
await wait(600);
mark('grades');
await wait(1000);
await moveTo(500, 300, 30);
await wait(2500);
// 3b. Integrated apps: The Utah View, Photo Drop, Setlists
const aiCheck = async (k) => { const t = await page.evaluate(() => document.body.innerText); if (/\bAI\b|artificial intelligence/i.test(t)) console.log('WARNING AI text visible at', k); };
await clickAt(43, 360);
await wait(700);
mark('utah');
await sem();
await moveTo(680, 620, 30);
await wait(1800);
await page.mouse.wheel(0, 260);
await wait(1800);
await aiCheck('utah');
await clickAt(43, 425);
await wait(800);
mark('photo');
await moveTo(600, 400, 30);
await wait(1200);
await page.mouse.wheel(0, 420);
await wait(2000);
await sem(); await aiCheck('photo');
await clickAt(43, 490);
await wait(700);
mark('setlists');
await moveTo(600, 265, 30);
await wait(2600);
await sem(); await aiCheck('setlists');
// 4. Open the SI helper
await clickAt(43, 35);
await wait(900);
mark('open');
await sem();
await clickEl(page.getByRole('button').filter({ hasText: /ask the study helper/i }).first());
await wait(1500);
await sem();
const turnOn = page.getByRole('button').filter({ hasText: /turn on study helper/i });
if (await turnOn.count()) {
  await clickEl(turnOn.first());
  mark('loading');
  for (let i = 0; i < 300; i++) {
    await wait(500);
    if (await page.evaluate(() => window.canyonsSI.isLoaded())) break;
  }
  await wait(1200);
}
mark('ready');
// 5. Ask
await clickAt(560, 680);
await wait(400);
mark('ask');
await page.keyboard.type('What should I work on tonight?', { delay: 70 });
await wait(500);
await page.keyboard.press('Enter');
mark('thinking');
await moveTo(900, 420, 40);
for (let i = 0; i < 240; i++) {
  await wait(500);
  if (i === 2) mark('streaming');
  const n = await page.evaluate(() => (document.body.innerText.match(/SI can make mistakes/g) || []).length);
  if (n >= 1) break;
  if (i % 4 === 0) await sem();
}
mark('answer');
await wait(3500);
// 6. What the helper sees
await sem();
await clickEl(page.getByRole('button').filter({ hasText: /what the helper sees/i }).first()).catch(async () => clickAt(640, 173));
await wait(500);
mark('data');
await wait(5000);
// 7. Plan
await clickAt(640, 173);
await wait(700);
mark('plan');
await moveTo(800, 420, 30);
await wait(5000);
mark('end');

const video = page.video();
await ctx.close();
const p = await video.path();
fs.renameSync(p, 'demo/demo-raw.webm');
fs.writeFileSync('demo/marks.json', JSON.stringify(marks, null, 1));
console.log('saved demo/demo-raw.webm');
