// Lays the spoken lines on one minute: trims their silence, finds the pause between two phrases, writes src/timeline.json and ../videos/*.srt.
// node tools/timing.mjs <folder with <id>.wav>
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { readWav } from './wav.mjs';

const TOTAL = 60, FPS = 60;
const from = process.argv[2];
const script = JSON.parse(readFileSync('script.json', 'utf8'));
const loud = 0.012, hop = 0.01;

const lines = script.map(({ id, phrases }) => {
  const { samples, rate } = readWav(`${from}/${id}.wav`);
  const width = Math.round(rate * hop), level = [];
  for (let i = 0; i + width <= samples.length; i += width) level.push(Math.sqrt(samples.subarray(i, i + width).reduce((sum, x) => sum + x * x, 0) / width));
  const first = level.findIndex((x) => x > loud), last = level.findLastIndex((x) => x > loud);
  const head = Math.max(0, first - 3) * hop, length = (Math.min(level.length, last + 9) - Math.max(0, first - 3)) * hop;
  // pauses inside the line, as [middle, length]
  const pauses = [];
  for (let i = first, quiet = 0; i <= last; i++) {
    if (level[i] <= loud) { quiet++; continue; }
    if (quiet >= 4) pauses.push([(i - quiet / 2) * hop - head, quiet * hop]);
    quiet = 0;
  }
  const letters = phrases.map((phrase) => phrase.length), all = letters.reduce((a, b) => a + b, 0);
  let sum = 0;
  const cuts = letters.slice(0, -1).map((count) => {
    sum += count;
    const guess = (sum / all) * length;
    const near = pauses.filter(([at]) => Math.abs(at - guess) < 0.9).sort((a, b) => (b[1] - Math.abs(b[0] - guess) * 0.25) - (a[1] - Math.abs(a[0] - guess) * 0.25))[0];
    return { at: near ? near[0] : guess, heard: Boolean(near) };
  });
  return { id, phrases, head, length, cuts };
});

const spoken = lines.reduce((sum, line) => sum + line.length, 0);
const tail = 2.4; // the last picture stays
const gap = (TOTAL - tail - spoken) / lines.length;
let now = 0;
const scenes = lines.map((line, index) => {
  const isLast = index === lines.length - 1, says = now + gap * 0.55;
  const ends = [...line.cuts.map((cut) => cut.at), line.length], starts = [0, ...line.cuts.map((cut) => cut.at)];
  const scene = {
    id: line.id, from: Math.round(now * FPS), says: +says.toFixed(3), head: +line.head.toFixed(3), length: +line.length.toFixed(3),
    phrases: line.phrases.map((text, i) => ({ text, from: +(says + starts[i]).toFixed(3), to: +(says + ends[i] + (i === line.phrases.length - 1 ? 0.25 : 0)).toFixed(3) })),
  };
  now = isLast ? TOTAL : now + gap + line.length;
  return { ...scene, frames: Math.round(now * FPS) - scene.from };
});
writeFileSync('src/timeline.json', `${JSON.stringify({ fps: FPS, frames: TOTAL * FPS, scenes }, null, 2)}\n`);

const clock = (seconds) => new Date(Math.round(seconds * 1000)).toISOString().slice(11, 23).replace('.', ',');
mkdirSync('../videos', { recursive: true });
writeFileSync('../videos/pathya-intro.en.srt', `${scenes.flatMap((scene) => scene.phrases).map((phrase, i) => `${i + 1}\n${clock(phrase.from)} --> ${clock(phrase.to)}\n${phrase.text}\n`).join('\n')}`);
console.log(`spoken ${spoken.toFixed(2)} s, gap ${gap.toFixed(2)} s`);
for (const line of lines) console.log(line.id, line.length.toFixed(2), line.cuts.map((cut) => `${cut.at.toFixed(2)}${cut.heard ? '' : ' (guess)'}`).join(' '));
