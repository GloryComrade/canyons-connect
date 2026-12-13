// Render compose.html frame by frame.
//   node scripts/render.mjs stills      -> stills/shot-NN.png + stills/contact-sheet.png
//   node scripts/render.mjs video       -> build/video-noaudio.mp4
//   node scripts/render.mjs frame 12.3  -> stills/frame-12.3.png
// Needs: python3 -m http.server 8766 running in si-video/.
import { chromium } from 'playwright';
import { spawn, execFileSync } from 'child_process';
import fs from 'fs';

const mode = process.argv[2] || 'stills';
const base = 'http://localhost:8766';
const browser = await chromium.launch({ channel: 'chrome', args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage({ viewport: { width: 1920, height: 1080 }, deviceScaleFactor: 1 });
page.on('console', (m) => { if (m.type() === 'error') console.log('page error:', m.text()); });
page.on('pageerror', (e) => console.log('page exception:', e.message));
await page.goto(`${base}/compose.html`);
const duration = await page.evaluate(() => window.init('timeline.json?' + Date.now()));
const tl = JSON.parse(fs.readFileSync('timeline.json', 'utf8'));
console.log('duration', duration);

if (mode === 'stills') {
  fs.mkdirSync('stills', { recursive: true });
  for (const f of fs.readdirSync('stills')) if (f.startsWith('shot-')) fs.unlinkSync('stills/' + f);
  const files = [];
  for (let i = 0; i < tl.shots.length; i++) {
    const s = tl.shots[i];
    const t = Math.min(s.end - 0.05, s.start + Math.max(1.6, (s.end - s.start) * 0.6));
    await page.evaluate((t) => window.renderAt(t), t);
    const f = `stills/shot-${String(i + 1).padStart(2, '0')}.png`;
    await page.screenshot({ path: f });
    files.push(f);
    console.log(f, s.visual, t.toFixed(2));
  }
  const cols = 5, rows = Math.ceil(files.length / cols);
  execFileSync('ffmpeg', ['-y', '-v', 'error', '-framerate', '1', '-pattern_type', 'glob', '-i', 'stills/shot-*.png',
    '-vf', `scale=480:270,tile=${cols}x${rows}:padding=6:color=0x222222`, '-frames:v', '1', 'stills/contact-sheet.png']);
  console.log('stills/contact-sheet.png');
} else if (mode === 'frame') {
  const t = parseFloat(process.argv[3]);
  await page.evaluate((t) => window.renderAt(t), t);
  fs.mkdirSync('stills', { recursive: true });
  await page.screenshot({ path: `stills/frame-${t}.png` });
} else {
  fs.mkdirSync('build', { recursive: true });
  const fps = tl.fps;
  const n = Math.round(duration * fps);
  const ff = spawn('ffmpeg', ['-y', '-v', 'error', '-f', 'image2pipe', '-framerate', String(fps), '-c:v', 'mjpeg', '-i', '-',
    '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p', '-r', String(fps), 'build/video-noaudio.mp4'],
    { stdio: ['pipe', 'inherit', 'inherit'] });
  const t0 = Date.now();
  for (let i = 0; i < n; i++) {
    await page.evaluate((t) => window.renderAt(t), i / fps);
    const buf = await page.screenshot({ type: 'jpeg', quality: 93 });
    if (!ff.stdin.write(buf)) await new Promise((r) => ff.stdin.once('drain', r));
    if (i % 150 === 0) console.log(`frame ${i}/${n}  ${((Date.now() - t0) / 1000).toFixed(0)}s`);
  }
  ff.stdin.end();
  await new Promise((r) => ff.on('close', r));
  console.log('build/video-noaudio.mp4');
}
await browser.close();
