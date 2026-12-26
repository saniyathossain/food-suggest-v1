// The grey shapes of something still on its way, painted by one layer that lies over the page's own panes (after the GitHub Actions checker's
// lib/ink.ts): every box marked data-bone and every line of a text marked data-lines is an opening in it, so one band of light crosses them
// all. The light is a transform on the compositor (after Shell Console's lib/livemotion/sweep.ts) and runs on the document's clock: however
// late a layer or a lone bone (.shimmer) starts, it joins the light already under way. Styles: styles/ink.css.
import { reducedMotion } from '@/lib/utils';

/** how thick the bar of a line is, as a part of the size of its letters */
const THICK = 0.62;
const LINE_ROUND_PX = 7;
const MELT_MS = 180;
/** longer than anything on a page takes to come in */
const STANDING_MS = 900;

/** What is melting away, by the name of its layer. */
const melting = new Map<string, HTMLElement>();

const rounded = (value: number): number => Math.round(value * 10) / 10;

function box(x: number, y: number, width: number, height: number, round: number): string {
  const radius = rounded(Math.min(round, width / 2, height / 2));
  const [across, down] = [rounded(width - 2 * radius), rounded(height - 2 * radius)];
  const corner = (toX: number, toY: number) => `a${radius} ${radius} 0 0 1 ${toX} ${toY}`;
  return `M${rounded(x + radius)} ${rounded(y)}h${across}${corner(radius, radius)}v${down}${corner(-radius, radius)}h${-across}${corner(-radius, -radius)}v${-down}${corner(radius, -radius)}z`;
}

/** A soft hill, for a chart: it fills its box from the floor up. */
function hill(x: number, y: number, width: number, height: number): string {
  const at = (across: number, down: number) => `${rounded(x + width * across)} ${rounded(y + height * down)}`;
  return `M${at(0, 1)}L${at(0, 0.62)}C${at(0.12, 0.5)} ${at(0.18, 0.22)} ${at(0.3, 0.32)}S${at(0.46, 0.74)} ${at(0.58, 0.5)}S${at(0.76, 0.06)} ${at(0.86, 0.2)}S${at(0.96, 0.4)} ${at(1, 0.34)}L${at(1, 1)}Z`;
}

/** A row that scrolls (data-cut) cuts off what stands outside it. */
function seen(node: Element, frame: DOMRect): DOMRect {
  const row = node.closest('[data-cut]')?.getBoundingClientRect();
  if (!row) return frame;
  const [left, top] = [Math.max(frame.left, row.left), Math.max(frame.top, row.top)];
  return new DOMRect(left, top, Math.max(0, Math.min(frame.right, row.right) - left), Math.max(0, Math.min(frame.bottom, row.bottom) - top));
}

/** A bone as large as its own box, with that box's corners. */
function boneOf(node: HTMLElement, from: DOMRect): string {
  const frame = seen(node, node.getBoundingClientRect());
  if (frame.width < 1 || frame.height < 1) return '';
  const [x, y] = [frame.left - from.left, frame.top - from.top];
  if (node.dataset.bone === 'hill') return hill(x, y, frame.width, frame.height);
  const corner = getComputedStyle(node).borderTopLeftRadius;
  return box(x, y, frame.width, frame.height, corner.includes('%') ? (parseFloat(corner) / 100) * frame.width : parseFloat(corner));
}

/** One bar for each line the text breaks into. */
function linesOf(node: HTMLElement, from: DOMRect): string {
  const thick = parseFloat(getComputedStyle(node).fontSize) * THICK;
  const text = document.createRange();
  text.selectNodeContents(node);
  return Array.from(text.getClientRects(), (whole) => {
    const line = seen(node, whole);
    return line.width < 1 || line.height < 1 ? '' : box(line.left - from.left, (line.top + line.bottom - thick) / 2 - from.top, line.width, thick, LINE_ROUND_PX);
  }).join('');
}

function shapeOf(host: Element, from: DOMRect): string {
  return Array.from(host.querySelectorAll<HTMLElement>('[data-bone], [data-lines]'))
    .filter((node) => node.closest('.bones') === host)
    .map((node) => ('lines' in node.dataset ? linesOf(node, from) : boneOf(node, from)))
    .join('');
}

/** Puts the light of a layer or a lone bone on the band that crosses the window: its place across it, and the shared clock. */
export function inStep(node: HTMLElement): void {
  node.style.setProperty('--x', `${Math.round(node.getBoundingClientRect().left)}px`);
  for (const animation of node.getAnimations({ subtree: true })) {
    if (animation instanceof CSSAnimation && animation.animationName === 'shimmer-sweep') animation.startTime = 0;
  }
}

let standing = 0;
/** What takes the place of a shape is already there, so it does not come in once more (styles/ink.css). */
function stand(): void {
  document.documentElement.classList.add('standing');
  window.clearTimeout(standing);
  standing = window.setTimeout(() => document.documentElement.classList.remove('standing'), STANDING_MS);
}

/** The real thing is there: it shows through the shapes at once, and they go. */
function melt(layer: HTMLElement): void {
  stand();
  const { top, left, width, height } = layer.getBoundingClientRect();
  if (reducedMotion() || !width || top > window.innerHeight) return;
  const last = layer.cloneNode() as HTMLElement;
  Object.assign(last.style, { inset: 'auto', top: `${top + window.scrollY}px`, left: `${left + window.scrollX}px`, width: `${width}px`, height: `${height}px`, animation: 'none' });
  document.body.append(last);
  inStep(last);
  const name = layer.dataset.of ?? '';
  melting.get(name)?.remove();
  melting.set(name, last);
  const over = () => {
    last.remove();
    if (melting.get(name) === last) melting.delete(name);
  };
  void last.animate({ opacity: 0 }, { duration: MELT_MS, easing: 'ease-out', fill: 'forwards' }).finished.then(over, over);
}

/** For the layer itself, as its ref: paints the shapes of the element it stands in, again when that changes size or a font arrives. */
export function ink(layer: HTMLElement | null): (() => void) | undefined {
  const host = layer?.parentElement;
  if (!layer || !host) return undefined;
  // the same shapes from a later step take the place of the last ones; nothing melts
  melting.get(layer.dataset.of ?? '')?.remove();
  const draw = () => {
    layer.style.clipPath = `path("${shapeOf(host, layer.getBoundingClientRect())}")`;
    inStep(layer);
    host.dataset.drawn = '';
  };
  draw();
  let width = host.offsetWidth;
  let height = host.offsetHeight;
  const size = new ResizeObserver(() => {
    if (host.offsetWidth === width && host.offsetHeight === height) return;
    width = host.offsetWidth;
    height = host.offsetHeight;
    draw();
  });
  size.observe(host);
  document.fonts.addEventListener('loadingdone', draw);
  return () => {
    document.fonts.removeEventListener('loadingdone', draw);
    size.disconnect();
    melt(layer);
  };
}
