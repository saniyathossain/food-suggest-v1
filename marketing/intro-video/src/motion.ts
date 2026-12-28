import { Easing, interpolate, spring } from 'remotion';
import timeline from './timeline.json';

export const FPS = timeline.fps;
export const FRAMES = timeline.frames;

export type SceneId = 'hook' | 'meet' | 'signs' | 'search' | 'day' | 'meals' | 'mood' | 'cook' | 'medicines' | 'fasting' | 'family' | 'more' | 'end';

export const scenes = timeline.scenes;

export function sceneOf(id: SceneId) {
  const scene = scenes.find((one) => one.id === id);
  if (!scene) throw new Error(`no scene ${id}`);
  return scene;
}

/** The frame, counted from the start of its scene, at which a phrase is spoken. */
export function spokenAt(id: SceneId, phrase: number): number {
  const scene = sceneOf(id);
  return Math.round(scene.phrases[phrase].from * FPS) - scene.from;
}

export const startOf = (id: SceneId): number => sceneOf(id).from;
/** The same, counted from the start of the film. */
export const wordAt = (id: SceneId, phrase: number): number => startOf(id) + spokenAt(id, phrase);

const OUT = Easing.bezier(0.16, 1, 0.3, 1);
const BOTH = Easing.bezier(0.65, 0, 0.35, 1);

/** 0 to 1: quick at first, settles softly. */
export const arrive = (frame: number, at: number, length = 48): number =>
  interpolate(frame, [at, at + length], [0, 1], { easing: OUT, extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

/** 0 to 1: slow at both ends, for something that travels. */
export const travel = (frame: number, at: number, length = 60): number =>
  interpolate(frame, [at, at + length], [0, 1], { easing: BOTH, extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });

/** 1 while the film is dark, for the nights of fasting. */
export const nightAt = (frame: number): number => {
  const { from, frames } = sceneOf('fasting');
  return travel(frame, from, 26) - travel(frame, from + frames - 18, 26);
};

/** 0 to 1 with a small overshoot, for something light that lands. */
export const land = (frame: number, at: number): number => spring({ frame: frame - at, fps: FPS, config: { damping: 15, stiffness: 130, mass: 0.8 } });

export const mix = (from: number, to: number, part: number): number => from + (to - from) * part;

/** The countdown of the cooking page, still running. */
export function countdown(frame: number): string {
  const left = 19 * 60 + 57 - Math.floor(Math.max(0, frame) / FPS);
  return `${Math.floor(left / 60)}:${String(left % 60).padStart(2, '0')}`;
}
