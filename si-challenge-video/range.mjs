// node range.mjs start end out.mp4  -> renders compose.html frames [start,end) at 30 fps
import { chromium } from 'playwright'; import { spawn } from 'child_process';
const [a, b, out] = [+process.argv[2], +process.argv[3], process.argv[4]];
const br = await chromium.launch(); const p = await br.newPage({ viewport: { width: 1920, height: 1080 } });
p.on('pageerror', e => console.log('ERR', e.message));
await p.goto('http://localhost:8766/compose.html'); await p.evaluate(() => window.init('timeline.json?' + Date.now()));
const fps = 30, f0 = Math.round(a * fps), f1 = Math.round(b * fps);
const ff = spawn('ffmpeg', ['-y', '-v', 'error', '-f', 'image2pipe', '-framerate', '30', '-c:v', 'mjpeg', '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '17', '-pix_fmt', 'yuv420p', '-r', '30', out], { stdio: ['pipe', 'inherit', 'inherit'] });
for (let i = f0; i < f1; i++) { await p.evaluate(t => window.renderAt(t), i / fps); const buf = await p.screenshot({ type: 'jpeg', quality: 93 }); if (!ff.stdin.write(buf)) await new Promise(r => ff.stdin.once('drain', r)); }
ff.stdin.end(); await new Promise(r => ff.on('close', r)); await br.close(); console.log(out, f1 - f0, 'frames');
