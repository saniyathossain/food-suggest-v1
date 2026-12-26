// Draws the water of a figure card on its canvas (Prep's tank): one frame loop for every tank on screen, asleep when nothing moves, when
// the page scrolls and for reduced motion. The pointer stirs it, a press drops into it. Loaded only when a card is on the page.
import { drop, edgesOf, fillTo, flow, isStill, makeWater, settle, stir, topOf, type Water } from "@/lib/water";
import { PAINTS, type OpenTank, type Paint } from "@/lib/waterpaints";
import { reducedMotion } from "@/lib/utils";

type Tank = {
  canvas: HTMLCanvasElement;
  pen: CanvasRenderingContext2D;
  water: Water;
  paints: Readonly<Record<Paint, string>> | null;
  drawn: number;
  used: number;
  pace: number;
};

const DENSEST = 1.5;
const QUICK = 14;
const SLOW = 30;
const REST_MS = 2500;
const EASE_MS = 600;
const WORDS = { from: 6, to: 118, fade: 10 };
const LIT = 26;
const ONE_PUSH = 100;
const FAR_JUMP = 40;
const SCROLL_MS = 120;

const seen = new Set<Tank>();
const tanks = new Set<Tank>();
let frame = 0;
let scrolled = -SCROLL_MS;
let watching = false;

function paintsOf(canvas: HTMLCanvasElement): Readonly<Record<Paint, string>> {
  const colours = [...canvas.children].map((one) => getComputedStyle(one).color);
  const colourOf = (name: Paint): string => colours[PAINTS.indexOf(name)] ?? "transparent";
  return { far: colourOf("far"), light: colourOf("light"), clear: colourOf("clear"), skin: colourOf("skin"), body: colourOf("body"), deep: colourOf("deep"), rim: colourOf("rim") };
}

function trace(pen: CanvasRenderingContext2D, heights: Float32Array, gap: number, back = false): void {
  const last = heights.length - 1;
  const columnOf = (place: number): number => (back ? last - place : place);
  const heightAt = (place: number): number => heights[columnOf(place)] ?? 0;
  pen.lineTo(columnOf(0) * gap, heightAt(0));
  for (let place = 1; place < last; place += 1) {
    pen.quadraticCurveTo(columnOf(place) * gap, heightAt(place), ((columnOf(place) + columnOf(place + 1)) / 2) * gap, (heightAt(place) + heightAt(place + 1)) / 2);
  }
  pen.lineTo(columnOf(last) * gap, heightAt(last));
}

function fillUnder({ pen, water }: Tank, heights: Float32Array, paint: string | CanvasGradient): void {
  pen.beginPath();
  pen.moveTo(0, water.height);
  trace(pen, heights, water.gap);
  pen.lineTo(water.width, water.height);
  pen.fillStyle = paint;
  pen.fill();
}

function rim({ pen, water, paints }: Tank, near: Float32Array): void {
  if (paints === null) return;
  const top = topOf(water);
  pen.beginPath();
  pen.moveTo(0, near[0] ?? 0);
  trace(pen, near, water.gap);
  pen.lineWidth = 1.5;
  const behind = Math.min(1, Math.max(0, Math.min(top - WORDS.from, WORDS.to - top) / WORDS.fade));
  pen.globalAlpha = 1 - behind;
  pen.strokeStyle = paints.rim;
  pen.stroke();
  if (behind > 0) {
    const aside = pen.createLinearGradient(0, 0, water.width, 0);
    aside.addColorStop(0.45, paints.clear);
    aside.addColorStop(0.85, paints.rim);
    pen.globalAlpha = behind;
    pen.strokeStyle = aside;
    pen.stroke();
  }
  pen.globalAlpha = 1;
}

function draw(tank: Tank): void {
  const { pen, water, paints } = tank;
  const { width, height, gap } = water;
  pen.clearRect(0, 0, width, height);
  if (paints === null || water.level < 0.002) return;
  const { near, far } = edgesOf(water);
  const top = topOf(water);
  fillUnder(tank, far, paints.far);

  const sheen = pen.createLinearGradient(0, 0, width, 0);
  sheen.addColorStop(0, paints.light);
  sheen.addColorStop(0.5, paints.clear);
  sheen.addColorStop(1, paints.light);
  pen.beginPath();
  pen.moveTo(0, far[0] ?? 0);
  trace(pen, far, gap);
  trace(pen, near, gap, true);
  pen.fillStyle = sheen;
  pen.fill();

  const body = pen.createLinearGradient(0, top - 8, 0, height);
  body.addColorStop(0, paints.skin);
  body.addColorStop(Math.min(0.9, LIT / Math.max(LIT, height - top + 8)), paints.body);
  body.addColorStop(1, paints.deep);
  fillUnder(tank, near, body);
  rim(tank, near);
}

const isUsed = ({ used, water }: Tank, now: number): boolean => now - used < REST_MS || !isStill(water);

function advance(tank: Tank, now: number): void {
  const spent = now - tank.drawn;
  if (spent < (isStill(tank.water) ? SLOW : QUICK)) return;
  tank.drawn = now;
  tank.pace += ((isUsed(tank, now) ? 1 : 0) - tank.pace) * (1 - Math.exp(-spent / EASE_MS));
  flow(tank.water, (spent / 1000) * tank.pace);
  draw(tank);
}

function turn(now: number): void {
  if (now - scrolled > SCROLL_MS) for (const tank of seen) advance(tank, now);
  const goesOn = [...seen].some((tank) => tank.pace > 0.02 || isUsed(tank, now));
  frame = goesOn ? requestAnimationFrame(turn) : 0;
}

function wake(tank: Tank): void {
  if (!seen.has(tank)) return;
  tank.used = performance.now();
  if (frame !== 0) return;
  for (const one of seen) one.drawn = tank.used;
  frame = requestAnimationFrame(turn);
}

function watchPage(): void {
  if (watching) return;
  watching = true;
  window.addEventListener("scroll", () => (scrolled = performance.now()), { passive: true });
  new MutationObserver(() => {
    for (const tank of tanks) {
      if (tank.paints === null) continue;
      tank.paints = paintsOf(tank.canvas);
      draw(tank);
    }
  }).observe(document.documentElement, { attributeFilter: ["data-theme"] });
}

function listen(tank: Tank, card: HTMLElement): () => void {
  let last = { x: 0, y: 0, at: 0 };
  const placeOf = (event: PointerEvent): { x: number; y: number } => {
    const box = tank.canvas.getBoundingClientRect();
    return { x: event.clientX - box.left, y: event.clientY - box.top };
  };
  const move = (event: PointerEvent): void => {
    const now = placeOf(event);
    const across = now.x - last.x;
    const down = now.y - last.y;
    if (event.timeStamp - last.at < ONE_PUSH && Math.abs(across) < FAR_JUMP) stir(tank.water, { ...now, across, down });
    last = { ...now, at: event.timeStamp };
    wake(tank);
  };
  const press = (event: PointerEvent): void => {
    drop(tank.water, placeOf(event).x);
    wake(tank);
  };
  card.addEventListener("pointermove", move, { passive: true });
  card.addEventListener("pointerdown", press, { passive: true });
  return () => {
    card.removeEventListener("pointermove", move);
    card.removeEventListener("pointerdown", press);
  };
}

function fit(tank: Tank): void {
  const { canvas, pen, water } = tank;
  const { clientWidth: width, clientHeight: height } = canvas;
  if (width === water.width && height === water.height) return;
  const dense = Math.min(DENSEST, window.devicePixelRatio);
  canvas.width = Math.round(width * dense);
  canvas.height = Math.round(height * dense);
  pen.setTransform(dense, 0, 0, dense, 0, 0);
  const { level, goal, pour, seconds } = water;
  Object.assign(water, makeWater(width, height, seconds), { level, goal, pour });
}

function begin(tank: Tank): void {
  const { goal } = tank.water;
  tank.paints = paintsOf(tank.canvas);
  fit(tank);
  tank.water.goal = 0;
  fillTo(tank.water, goal);
  if (reducedMotion()) settle(tank.water);
}

export function openTank(canvas: HTMLCanvasElement, share: number): OpenTank | null {
  const pen = canvas.getContext("2d");
  const card = canvas.parentElement;
  if (pen === null || card === null) return null;
  const tank: Tank = { canvas, pen, water: makeWater(1, 1, Math.random() * 60), paints: null, drawn: 0, used: 0, pace: 1 };
  const calm = reducedMotion();
  fillTo(tank.water, share);
  tanks.add(tank);
  watchPage();
  const sizes = new ResizeObserver(() => {
    if (tank.paints === null) begin(tank);
    else fit(tank);
    draw(tank);
  });
  sizes.observe(canvas);
  const eye = new IntersectionObserver((entries) => {
    if (entries.at(-1)?.isIntersecting !== true) {
      seen.delete(tank);
      return;
    }
    seen.add(tank);
    wake(tank);
  });
  if (!calm) eye.observe(canvas);
  const deaf = calm ? null : listen(tank, card);
  return {
    fill: (next) => {
      fillTo(tank.water, next);
      wake(tank);
      if (!calm) return;
      settle(tank.water);
      draw(tank);
    },
    close: () => {
      sizes.disconnect();
      eye.disconnect();
      deaf?.();
      seen.delete(tank);
      tanks.delete(tank);
    },
  };
}
