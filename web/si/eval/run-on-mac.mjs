// Runs the SI accuracy test in real Chrome (WebGPU) and saves the results.
// Usage (from this folder):  npm i playwright@1 --no-save && node run-on-mac.mjs
// Optional: MODELS="Llama-3.2-3B-Instruct-q4f16_1-MLC:3,Qwen2.5-1.5B-Instruct-q4f16_1-MLC:2"
// PROMPT=v3 (default), v2 or v1 picks the rules version.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import os from 'node:os';
import { fileURLToPath } from 'node:url';
import { chromium } from 'playwright';

const dir = path.dirname(fileURLToPath(import.meta.url));
// In the app repo the page lives in web/si/eval and loads ../web-llm.js, so serve web/si.
const inRepo = fs.existsSync(path.join(dir, '..', 'web-llm.js'));
const root = inRepo ? path.join(dir, '..') : dir;
const pagePath = inRepo ? '/eval/index.html' : '/index.html';
const types = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.txt': 'text/plain' };
const server = http.createServer((req, res) => {
  const p = path.join(root, decodeURIComponent(new URL(req.url, 'http://x').pathname));
  if (!p.startsWith(root) || !fs.existsSync(p) || fs.statSync(p).isDirectory()) { res.writeHead(404); return res.end(); }
  res.writeHead(200, { 'Content-Type': types[path.extname(p)] || 'application/octet-stream' });
  fs.createReadStream(p).pipe(res);
}).listen(8812);

const runs = (process.env.MODELS || 'Llama-3.2-3B-Instruct-q4f16_1-MLC:3,Qwen2.5-1.5B-Instruct-q4f16_1-MLC:2')
  .split(',').map((x) => x.split(':'));
fs.mkdirSync(path.join(dir, 'results'), { recursive: true });

// A persistent profile keeps the model download cached between runs.
const ctx = await chromium.launchPersistentContext(path.join(os.homedir(), '.canyons-si-eval-chrome'), {
  channel: 'chrome', headless: false, viewport: { width: 1100, height: 900 },
  // DIRECT=1 makes Chrome ignore any HTTP(S)_PROXY it inherits (some sandboxes drop large downloads).
  args: ['--enable-unsafe-webgpu', ...(process.env.DIRECT ? ['--no-proxy-server'] : [])],
});
const page = ctx.pages()[0] || (await ctx.newPage());
const tries = parseInt(process.env.TRIES || '10', 10);
for (const [model, repeats] of runs) {
  // Model shards that finished downloading stay cached, so a failed download is retried.
  for (let attempt = 1; attempt <= tries; attempt++) {
    console.log(`\n=== ${model} × ${repeats} (attempt ${attempt})`);
    await page.goto(`http://localhost:8812${pagePath}?model=${model}&repeats=${repeats}&prompt=${process.env.PROMPT || "v3"}&auto=1`);
    let last = '';
    const t0 = Date.now();
    var st;
    while (true) {
      await page.waitForTimeout(5000);
      st = await page.evaluate(() => ({ s: document.getElementById('status').textContent, done: window.siEval.done, err: window.siEval.error }));
      if (st.s !== last) { console.log(`${Math.round((Date.now() - t0) / 1000)}s ${st.s}`); last = st.s; }
      if (st.done || st.err) break;
      if (Date.now() - t0 > 90 * 60 * 1000) { console.log('timeout'); break; }
    }
    if (st.done) break;
    await page.waitForTimeout(5000);
  }
  const data = await page.evaluate(() => window.siEval.results());
  const file = path.join(dir, 'results', `${model}.json`);
  fs.writeFileSync(file, JSON.stringify(data, null, 2));
  await page.screenshot({ path: path.join(dir, 'results', `${model}.png`), fullPage: false });
  console.log('saved', file);
  console.log('PARAGRAPH:', await page.textContent('#paragraph'));
}
await ctx.close();
server.close();
