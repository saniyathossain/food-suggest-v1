// Makes the whole sound of the film: the spoken lines, a soft bed of music that steps back under the voice, and a small tap where a
// picture lands. Every note is worked out here, nothing is taken from elsewhere. node tools/sound.mjs
import { execFileSync } from 'node:child_process';
import { mkdirSync, readFileSync, rmSync } from 'node:fs';
import { readWav, writeWav } from './wav.mjs';

const RATE = 48000, SECONDS = 60, TOTAL = RATE * SECONDS;
const { scenes } = JSON.parse(readFileSync('src/timeline.json', 'utf8'));
const stereo = () => [new Float32Array(TOTAL), new Float32Array(TOTAL)];
const pitch = (note) => 440 * 2 ** ((note - 69) / 12);
const music = stereo(), taps = stereo(), voice = new Float32Array(TOTAL);

function ring(into, at, note, gain, { decay = 1.1, pan = 0, partials = [[1, 1], [4, 0.18], [9.2, 0.04]], attack = 0.004 } = {}) {
  const start = Math.round(at * RATE), length = Math.round(decay * 4 * RATE), left = Math.cos((pan + 1) * Math.PI / 4), right = Math.sin((pan + 1) * Math.PI / 4);
  for (let i = 0; i < length && start + i < TOTAL; i++) {
    const t = i / RATE, rise = Math.min(1, t / attack);
    let sum = 0;
    for (const [ratio, level] of partials) sum += level * Math.sin(2 * Math.PI * pitch(note) * ratio * t) * Math.exp((-t * (0.6 + ratio * 0.4)) / decay);
    into[0][start + i] += sum * rise * gain * left;
    into[1][start + i] += sum * rise * gain * right;
  }
}

function pad(at, length, note, gain) {
  const start = Math.round(at * RATE), count = Math.round((length + 1.6) * RATE);
  for (let side = 0; side < 2; side++) for (let i = 0; i < count && start + i < TOTAL; i++) {
    const t = i / RATE, rise = Math.min(1, t / 0.9), fall = Math.min(1, Math.max(0, (length + 1.6 - t) / 1.6));
    let sum = 0;
    for (const detune of [-0.06, 0.05 + side * 0.02]) { const phase = 2 * Math.PI * pitch(note + detune) * t; sum += Math.sin(phase) + 0.28 * Math.sin(2 * phase + side) + 0.1 * Math.sin(3 * phase); }
    music[side][start + i] += sum * 0.5 * gain * (rise * rise * (3 - 2 * rise)) * fall;
  }
}

function beat(at, gain) {
  const start = Math.round(at * RATE);
  for (let i = 0; i < RATE * 0.35 && start + i < TOTAL; i++) {
    const t = i / RATE, value = Math.sin(2 * Math.PI * (52 * t + 3.2 * (1 - Math.exp(-t * 30)))) * Math.exp(-t * 13) * gain;
    music[0][start + i] += value; music[1][start + i] += value;
  }
}
let seed = 7;
const noise = () => { seed = (seed * 16807) % 2147483647; return seed / 1073741823.5 - 1; };
function brush(at, gain, pan) {
  const start = Math.round(at * RATE);
  for (let i = 0, last = 0; i < RATE * 0.07 && start + i < TOTAL; i++) {
    const raw = noise(), value = (raw - last) * Math.exp((-i / RATE) * 55) * Math.min(1, i / 90) * gain;
    last = raw; music[0][start + i] += value * (1 - pan); music[1][start + i] += value * (1 + pan);
  }
}

// 96 beats a minute: one bar is 2.5 s, 24 bars make the minute
const BEAT = 0.625, BAR = BEAT * 4;
const chords = [[48, 55, 64, 71], [45, 52, 60, 67], [41, 53, 60, 69], [43, 55, 62, 69]];
const tune = [[76, 79, 83, 79], [72, 76, 79, 84], [77, 81, 84, 81], [74, 79, 81, 86]];
for (let bar = 0; bar < 24; bar++) {
  const chord = chords[bar % 4], at = bar * BAR, isLast = bar >= 23, isOpening = bar < 2;
  chord.forEach((note, i) => pad(at, BAR, note, i === 0 ? 0.075 : 0.036));
  if (isLast) { [60, 67, 72, 76, 84].forEach((note, i) => ring(music, at + i * 0.09, note, 0.09, { decay: 1.6, pan: i / 4 - 0.5 })); continue; }
  for (let step = 0; step < 8; step++) {
    const isSparse = isOpening && step % 4 !== 0;
    if (isSparse || (step === 5 && bar % 2)) continue;
    ring(music, at + step * BEAT / 2 + (step % 2 ? 0.012 : 0), tune[bar % 4][(step * 3 + bar) % 4] - (step % 4 === 0 ? 12 : 0), step % 4 === 0 ? 0.085 : 0.05, { pan: Math.sin(step * 1.9 + bar) * 0.55, decay: 0.75 });
  }
  if (isOpening) continue;
  for (let count = 0; count < 4; count++) { if (count % 2 === 0) beat(at + count * BEAT, 0.2); brush(at + (count + 0.5) * BEAT, 0.032, count % 2 ? 0.3 : -0.3); }
}

for (const scene of scenes) {
  const at = scene.from / 60;
  if (scene.id !== 'hook') { ring(taps, at + 0.2, 79, 0.05, { decay: 0.16, partials: [[1, 1], [2.7, 0.3]] }); ring(taps, at + 0.28, 86, 0.04, { decay: 0.2, partials: [[1, 1], [2.7, 0.2]] }); }
  const { samples, rate } = readWav(`voice/${scene.id}.wav`), start = Math.round(scene.says * RATE), skip = scene.head * rate, count = Math.round(scene.length * RATE);
  for (let i = 0; i < count && start + i < TOTAL; i++) {
    const place = skip + (i * rate) / RATE, low = Math.floor(place), part = place - low;
    // four points: a straight line between two samples would dull the voice
    const [a, b, c, d] = [samples[low - 1] ?? 0, samples[low] ?? 0, samples[low + 1] ?? 0, samples[low + 2] ?? 0];
    const value = b + 0.5 * part * (c - a + part * (2 * a - 5 * b + 4 * c - d + part * (3 * (b - c) + d - a)));
    voice[start + i] += value * Math.min(1, i / 400, (count - i) / 1200);
  }
}

// the bed steps back while somebody speaks, and comes up slowly after
let level = 1; const left = new Float32Array(TOTAL), right = new Float32Array(TOTAL);
const speaks = (t) => scenes.some((scene) => t > scene.says - 0.12 && t < scene.says + scene.length);
let isSpeaking = false;
for (let i = 0; i < TOTAL; i++) {
  if (i % 480 === 0) isSpeaking = speaks(i / RATE);
  level += ((isSpeaking ? 0.42 : 1) - level) / (RATE * (isSpeaking ? 0.12 : 0.45));
  const end = Math.min(1, (TOTAL - i) / (RATE * 1.8)), start = Math.min(1, i / (RATE * 0.05));
  left[i] = (music[0][i] * level * 0.8 + taps[0][i]) * end * start + voice[i] * 0.95;
  right[i] = (music[1][i] * level * 0.8 + taps[1][i]) * end * start + voice[i] * 0.95;
}
const loudest = left.reduce((most, x, i) => Math.max(most, Math.abs(x), Math.abs(right[i])), 0);
mkdirSync('out', { recursive: true });
writeWav('out/mix.wav', left.map((x) => (x / loudest) * 0.9), right.map((x) => (x / loudest) * 0.9), RATE);
execFileSync('ffmpeg', ['-v', 'error', '-y', '-i', 'out/mix.wav', '-af', 'loudnorm=I=-14:TP=-1.5:LRA=9', '-ar', '48000', '-t', String(SECONDS), 'public/sound/film.wav']);
rmSync('out/mix.wav');
console.log('public/sound/film.wav');
