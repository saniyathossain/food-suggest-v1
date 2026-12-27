// The ring of a cooking timer, played by the browser itself (no sound file). It is laid out ahead on the sound card's own clock: a tab at
// the back is only woken once a minute, a tone that is already laid out comes on time.
const NOTES = [880, 1175];
const NOTE_S = 0.22;
const RINGS = 12;
const RING_EVERY_S = 2.2;
const LOUD = 0.28;

let sound: AudioContext | null = null;
const laidOut = new Map<string, OscillatorNode[]>();

/** Only a press may open the sound, and the timers are started by one. */
function open(): AudioContext | null {
  if (typeof AudioContext === 'undefined') return null;
  sound ??= new AudioContext();
  void sound.resume().catch(() => undefined);
  return sound;
}

function note(context: AudioContext, pitch: number, at: number): OscillatorNode {
  const tone = context.createOscillator();
  const volume = context.createGain();
  tone.type = 'triangle';
  tone.frequency.value = pitch;
  volume.gain.setValueAtTime(0, at);
  volume.gain.linearRampToValueAtTime(LOUD, at + 0.02);
  volume.gain.exponentialRampToValueAtTime(0.001, at + NOTE_S);
  tone.connect(volume).connect(context.destination);
  tone.start(at);
  tone.stop(at + NOTE_S);
  return tone;
}

export function silence(id: string): void {
  for (const tone of laidOut.get(id) ?? []) tone.disconnect();
  laidOut.delete(id);
  if (laidOut.size > 0 || !sound) return;
  void sound.close().catch(() => undefined);
  sound = null;
}

/** Rings for `id` at a moment, in place of what was laid out for it before. */
export function ringAt(id: string, moment: number): void {
  const context = open();
  if (!context) return;
  for (const tone of laidOut.get(id) ?? []) tone.disconnect();
  const from = context.currentTime + Math.max(0, moment - Date.now()) / 1000;
  const tones = Array.from({ length: RINGS }, (_, ring) => NOTES.map((pitch, at) => note(context, pitch, from + ring * RING_EVERY_S + at * NOTE_S)));
  laidOut.set(id, tones.flat());
}
