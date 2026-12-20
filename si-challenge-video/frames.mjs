// node frames.mjs out.png t1 t2 ... -> contact sheet of frames at those times
import { chromium } from 'playwright'; import { execFileSync } from 'child_process';
const [out, ...ts] = process.argv.slice(2);
const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1920, height: 1080 } });
p.on('pageerror', e => console.log('ERR', e.message));
await p.goto('http://localhost:8766/compose.html'); await p.evaluate(() => window.init('timeline.json?' + Date.now()));
const files = [];
for (const t of ts) { await p.evaluate(t => window.renderAt(t), +t); const f = `/tmp/vid/fr-${t}.png`; await p.screenshot({ path: f }); files.push(f); }
await b.close();
execFileSync('ffmpeg', ['-y', '-v', 'error', ...files.flatMap(f => ['-i', f]), '-filter_complex', files.map((_, i) => `[${i}]scale=640:360[v${i}]`).join(';') + ';' + files.map((_, i) => `[v${i}]`).join('') + `xstack=inputs=${files.length}:layout=` + files.map((_, i) => `${(i % 3) * 640}_${Math.floor(i / 3) * 360}`).join('|'), out]);
console.log(out);
