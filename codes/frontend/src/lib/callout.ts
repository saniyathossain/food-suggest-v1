// Lays a callout of glass beside a cut-out food: finds where the food begins (lib/silhouette.ts), draws one outline from the note to a bead
// on the food (lib/droplet.ts), bends what lies behind it (lib/bend.ts), and lets it grow out of the bead once the food has landed.
import { bend } from '@/lib/bend';
import { droplet, type Box, type Spot } from '@/lib/droplet';
import { silhouette, type Row } from '@/lib/silhouette';
import { reducedMotion } from '@/lib/utils';

export type Side = 'start' | 'end';
type Size = Readonly<{ w: number; h: number }>;
type Laid = Readonly<{ body: Box; bead: Spot; colour: string }>;
type Outlines = Readonly<{ drop: string; rest: string; near: string }>;

const CORNER = 24;
const BEAD = 16;
/** how much body and bead grow under the pointer */
const SWELL = 3;
/** clear ground between the body and the food, and how deep in the food the bead sits */
const GAP = 40;
const DEPTH = 38;
/** room round the outline for the swelling */
const PAD = 12;
/** the size the body has while it is still a drop on the bead */
const SEED = 22;
/** the food lands first */
const LANDED_MS = 620;
/** the height on the food each side points at (a share of the picture), and how far its body stands off that line */
const POINTS: Record<Side, { row: number; lift: number }> = { start: { row: 0.56, lift: 26 }, end: { row: 0.5, lift: -64 } };

/** The picture as drawn, contained in its box and centred, in the first screen's own coordinates. */
function drawn(food: HTMLElement, picture: HTMLImageElement): Box {
  const scale = Math.min(food.offsetWidth / picture.naturalWidth, food.offsetHeight / picture.naturalHeight);
  const w = picture.naturalWidth * scale;
  const h = picture.naturalHeight * scale;
  return { x: food.offsetLeft + (food.offsetWidth - w) / 2, y: food.offsetTop + (food.offsetHeight - h) / 2, w, h };
}

/** Where body and bead go, or null when the food is not there or the note has no room beside it. */
function place(side: Side, rows: Row[], food: Box, size: Size, room: number): Laid | null {
  const isStart = side === 'start';
  const { row, lift } = POINTS[side];
  const rowAt = (y: number): Row => rows[Math.floor(((y - food.y) / food.h) * rows.length)] ?? null;
  const edge = (found: NonNullable<Row>) => food.x + (isStart ? found.left : found.right) * food.w;
  const beadY = food.y + food.h * row;
  const touched = rowAt(beadY);
  if (!touched) return null;
  const top = beadY + lift - size.h / 2;
  const beside = Array.from({ length: 9 }, (_, step) => rowAt(top + (size.h * step) / 8)).flatMap((found) => (found ? [edge(found)] : []));
  const touch = edge(touched);
  const x = isStart ? Math.min(touch, ...beside) - GAP - size.w : Math.max(touch, ...beside) + GAP;
  if (x < 0 || x + size.w > room) return null;
  return { body: { x, y: top, w: size.w, h: size.h }, bead: { x: touch + (isStart ? DEPTH : -DEPTH), y: beadY }, colour: touched.colour };
}

/** A wrapped line leaves the note wider than its words: draw it in to the longest line. */
function hug(note: HTMLElement) {
  note.style.width = '';
  const range = document.createRange();
  const words = document.createTreeWalker(note, NodeFilter.SHOW_TEXT);
  let longest = 0;
  while (words.nextNode()) {
    range.selectNodeContents(words.currentNode);
    longest = Math.max(longest, range.getBoundingClientRect().width);
  }
  const { paddingLeft, paddingRight } = getComputedStyle(note);
  note.style.width = `${Math.ceil(longest + parseFloat(paddingLeft) + parseFloat(paddingRight)) + 1}px`;
}

/** Sizes the layer round the outline, puts the words in place and returns the three outlines: a drop, at rest, under the pointer. */
function arrange(layer: HTMLElement, note: HTMLElement, side: Side, { body, bead, colour }: Laid): Outlines & { width: number; height: number } {
  const left = Math.min(body.x, bead.x - BEAD) - PAD;
  const top = Math.min(body.y, bead.y - BEAD) - PAD;
  const width = Math.max(body.x + body.w, bead.x + BEAD) + PAD - left;
  const height = Math.max(body.y + body.h, bead.y + BEAD) + PAD - top;
  const own = { x: body.x - left, y: body.y - top, w: body.w, h: body.h };
  const end = { x: bead.x - left, y: bead.y - top };
  Object.assign(layer.style, { left: `${left}px`, top: `${top}px`, width: `${width}px`, height: `${height}px` });
  Object.assign(note.style, { left: `${own.x}px`, top: `${own.y}px` });
  layer.style.setProperty('--food', colour);
  layer.style.setProperty('--bead', `${end.x}px ${end.y}px`);
  const seed = { x: side === 'start' ? end.x - BEAD - SEED : end.x + BEAD, y: end.y - SEED / 2, w: SEED, h: SEED };
  const wide = { x: own.x - SWELL, y: own.y - SWELL, w: own.w + SWELL * 2, h: own.h + SWELL * 2 };
  return {
    width,
    height,
    drop: droplet({ body: seed, bead: end, radius: CORNER, beadRadius: BEAD }),
    rest: droplet({ body: own, bead: end, radius: CORNER, beadRadius: BEAD }),
    near: droplet({ body: wide, bead: end, radius: CORNER + SWELL, beadRadius: BEAD + SWELL }),
  };
}

type Parts = Readonly<{ layer: HTMLElement; pane: HTMLElement; note: HTMLElement; front: HTMLElement; food: HTMLElement; picture: HTMLImageElement }>;

function findParts(layer: HTMLElement): Parts | null {
  const front = layer.parentElement;
  const pane = layer.querySelector<HTMLElement>('.callout-glass');
  const note = layer.querySelector<HTMLElement>('.callout-words');
  const food = front?.querySelector<HTMLElement>('.front-food');
  const picture = food?.querySelector('img');
  return front && pane && note && food && picture ? { layer, pane, note, front, food, picture } : null;
}

/** Gives the glass, its rim and its shade one outline. */
function wear({ layer, pane }: Parts, outline: string) {
  const value = `path("${outline}")`;
  pane.style.clipPath = value;
  for (const line of layer.querySelectorAll('path')) {
    line.setAttribute('d', outline);
    line.style.setProperty('d', value);
  }
}

/** Keeps a callout in place for as long as it is shown. Returns how to stop. */
export function layCallout(root: HTMLElement, side: Side): () => void {
  const parts = findParts(root);
  if (!parts) return () => undefined;
  const { layer, pane, note, front, food, picture } = parts;
  const stop = new AbortController();
  let rows: Row[] | null = null;
  let outlines: Outlines | null = null;
  let unbend = () => {};
  let timer = 0;
  const show = (outline: string) => {
    layer.dataset.shown = '';
    wear(parts, outline);
  };
  const lay = () => {
    window.clearTimeout(timer);
    unbend();
    hug(note);
    rows ??= silhouette(picture);
    const laid = rows && place(side, rows, drawn(food, picture), { w: note.offsetWidth, h: note.offsetHeight }, front.clientWidth);
    if (!laid) {
      delete layer.dataset.shown;
      // back in the corner, where a hidden note cannot widen the page
      for (const part of [layer, note]) part.removeAttribute('style');
      return;
    }
    const { width, height, ...drawnOutlines } = arrange(layer, note, side, laid);
    outlines = drawnOutlines;
    unbend = bend(pane, { width, height, outline: drawnOutlines.rest, rim: 8, reach: 30 });
    if ('shown' in layer.dataset || reducedMotion()) {
      show(drawnOutlines.rest);
      return;
    }
    wear(parts, drawnOutlines.drop);
    timer = window.setTimeout(() => show(drawnOutlines.rest), LANDED_MS);
  };
  const observer = new ResizeObserver(lay);
  // the words must have their own font before they are measured
  void Promise.all([document.fonts.ready, picture.decode()]).then(
    () => !stop.signal.aborted && observer.observe(front),
    () => undefined,
  );
  document.fonts.addEventListener('loadingdone', () => 'shown' in layer.dataset && lay(), { signal: stop.signal });
  note.addEventListener('pointerenter', () => outlines && wear(parts, outlines.near), { signal: stop.signal });
  note.addEventListener('pointerleave', () => outlines && wear(parts, outlines.rest), { signal: stop.signal });
  return () => {
    stop.abort();
    observer.disconnect();
    window.clearTimeout(timer);
    unbend();
  };
}
