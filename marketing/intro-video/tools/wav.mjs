// Reads and writes plain WAV files (float or 16 bit), as arrays of samples.
import { readFileSync, writeFileSync } from 'node:fs';

export function readWav(path) {
  const file = readFileSync(path);
  let at = 12, format, channels, rate, bits;
  while (at < file.length) {
    const name = file.toString('latin1', at, at + 4), size = file.readUInt32LE(at + 4), body = at + 8;
    if (name === 'fmt ') [format, channels, rate, bits] = [file.readUInt16LE(body), file.readUInt16LE(body + 2), file.readUInt32LE(body + 4), file.readUInt16LE(body + 14)];
    if (name === 'data') {
      const step = bits / 8, count = Math.floor(Math.min(size, file.length - body) / step), samples = new Float32Array(count);
      for (let i = 0; i < count; i++) samples[i] = bits === 32 && format !== 1 ? file.readFloatLE(body + i * 4) : file.readInt16LE(body + i * 2) / 32768;
      return { samples, rate, channels };
    }
    at = body + size + (size % 2);
  }
  throw new Error(`no sound in ${path}`);
}

export function writeWav(path, left, right, rate) {
  const bytes = left.length * 4, file = Buffer.alloc(44 + bytes);
  file.write('RIFF', 0); file.writeUInt32LE(36 + bytes, 4); file.write('WAVEfmt ', 8);
  file.writeUInt32LE(16, 16); file.writeUInt16LE(1, 20); file.writeUInt16LE(2, 22); file.writeUInt32LE(rate, 24);
  file.writeUInt32LE(rate * 4, 28); file.writeUInt16LE(4, 32); file.writeUInt16LE(16, 34); file.write('data', 36); file.writeUInt32LE(bytes, 40);
  const whole = (value) => Math.round(Math.max(-1, Math.min(1, value)) * 32767);
  for (let i = 0; i < left.length; i++) { file.writeInt16LE(whole(left[i]), 44 + i * 4); file.writeInt16LE(whole(right[i]), 46 + i * 4); }
  writeFileSync(path, file);
}
