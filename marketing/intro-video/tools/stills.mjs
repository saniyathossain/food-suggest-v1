// Pictures of single frames, side by side: node tools/stills.mjs <PathyaWide|PathyaTall> <out.png> <scale> <columns> <frame> <frame> …
import { execFileSync } from 'node:child_process';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { openBrowser, renderStill, selectComposition } from '@remotion/renderer';

const [id, out, scale, columns, ...frames] = process.argv.slice(2);
const folder = mkdtempSync(join(tmpdir(), 'stills-')), browser = await openBrowser('chrome');
const composition = await selectComposition({ serveUrl: 'build', id, puppeteerInstance: browser });
const files = frames.map((frame) => join(folder, `${frame}.png`)), queue = frames.map((frame, index) => [Number(frame), files[index]]);
await Promise.all([1, 2, 3, 4].map(async () => {
  for (let next = queue.shift(); next; next = queue.shift()) await renderStill({ serveUrl: 'build', composition, frame: next[0], output: next[1], scale: Number(scale), puppeteerInstance: browser, isProduction: false });
}));
await browser.close({ silent: true });
const rows = Math.ceil(frames.length / columns);
execFileSync('ffmpeg', ['-v', 'error', '-y', ...files.flatMap((file) => ['-i', file]), '-filter_complex', `${files.map((_, i) => `[${i}]`).join('')}concat=n=${files.length}:v=1,tile=${columns}x${rows}:padding=8:color=gray`, '-frames:v', '1', out]);
rmSync(folder, { recursive: true });
