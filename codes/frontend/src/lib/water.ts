// The physics of the water in a figure card (Prep): a row of columns that pull on each other, two slow swells on top, and a level that
// pours to its goal. Pure numbers; lib/watertank.ts draws it.
export type Water = {
  width: number;
  height: number;
  gap: number;
  level: number;
  goal: number;
  pour: number;
  seconds: number;
  rise: Float32Array;
  speed: Float32Array;
};

type Wave = readonly [tall: number, tight: number, fast: number, start: number];

const GAP = 5;
const RUN = 300;
const REST = 1.7;
const RUB = 260;
const PULL = 14;
const HOLD = 5.8;
const STEP = 1 / 120;
const LONGEST = 0.05;
const BRIM = 0.9;
const LEAST = 0.05;
const STEEPEST = 13;
const CLIMB = 3.4;
const REACH = 6;
const DEEP = 16;
const LIFT = 6;
const FELT = 0.6;
const NEAR: readonly Wave[] = [
  [3.6, 0.0305, 1.12, 0],
  [2.1, 0.0523, -1.47, 1.9],
  [0.8, 0.0897, 1.93, 4.1],
];
const FAR: readonly Wave[] = [
  [4.2, 0.0262, -0.96, 2.4],
  [2.4, 0.0471, 1.31, 0.6],
  [0.8, 0.081, -1.8, 5.2],
];

const bell = (away: number): number => Math.exp((-away * away) / 2);
const within = (value: number, most: number): number => Math.max(-most, Math.min(most, value));

export function makeWater(width: number, height: number, seconds: number): Water {
  const count = Math.max(2, Math.ceil(width / GAP) + 1);
  return { width, height, gap: width / (count - 1), level: 0, goal: 0, pour: 0, seconds, rise: new Float32Array(count), speed: new Float32Array(count) };
}

const deepOf = ({ height, level }: Water): number => height * BRIM * level;
export const topOf = (water: Water): number => water.height - deepOf(water);

function push(water: Water, pushAt: (x: number) => number): void {
  water.speed.forEach((speed, index) => {
    water.speed[index] = speed + pushAt(index * water.gap);
  });
}

export function fillTo(water: Water, share: number): void {
  const goal = share > 0 ? Math.max(LEAST, Math.min(1, share)) : 0;
  const change = (goal - water.goal) * water.height * 0.95;
  water.goal = goal;
  push(water, (x) => change * Math.cos((Math.PI * x) / water.width));
}

export type Stroke = { x: number; y: number; across: number; down: number };

export function stir(water: Water, { x, y, across, down }: Stroke): void {
  const over = topOf(water) - y;
  const felt = over < 0 ? 1 : Math.max(0.2, 1 - over / 70);
  const cut = Math.max(0, 1 - Math.abs(over) / 26);
  push(water, (column) => {
    const away = (column - x) / 24;
    return (across * 7 * felt * away - down * 7 * cut) * bell(away);
  });
}

export const drop = (water: Water, x: number): void => push(water, (column) => -520 * bell((column - x) / 12));

function step(water: Water): void {
  const { rise, speed, gap } = water;
  const last = rise.length - 1;
  const pull = (RUN / gap) ** 2;
  const rub = RUB / gap ** 2;
  const bend = (row: Float32Array, index: number): number => (row[Math.max(0, index - 1)] ?? 0) + (row[Math.min(last, index + 1)] ?? 0) - 2 * (row[index] ?? 0);
  for (let index = 0; index <= last; index += 1) {
    const now = speed[index] ?? 0;
    speed[index] = now + (bend(rise, index) * pull + bend(speed, index) * rub - now * REST) * STEP;
  }
  let sum = 0;
  for (let index = 0; index <= last; index += 1) {
    rise[index] = (rise[index] ?? 0) + (speed[index] ?? 0) * STEP;
    sum += rise[index] ?? 0;
  }
  const mean = sum / rise.length;
  const most = Math.min(STEEPEST, deepOf(water) * 0.8);
  for (let index = 0; index <= last; index += 1) rise[index] = within((rise[index] ?? 0) - mean, most);
  water.pour += ((water.goal - water.level) * PULL - water.pour * HOLD) * STEP;
  water.level += water.pour * STEP;
  water.seconds += STEP;
}

export function flow(water: Water, seconds: number): void {
  for (let left = Math.min(LONGEST, seconds); left > 0; left -= STEP) step(water);
}

export function settle(water: Water): void {
  water.level = water.goal;
  water.pour = 0;
  water.rise.fill(0);
  water.speed.fill(0);
}

export const isStill = ({ goal, level, pour, speed }: Water): boolean => Math.abs(goal - level) < 0.002 && Math.abs(pour) < 0.004 && speed.every((one) => Math.abs(one) < 3);

function edge(water: Water, waves: readonly Wave[], lift: number, felt: number): Float32Array {
  const { rise, gap, width, seconds } = water;
  const size = Math.min(1, deepOf(water) / DEEP);
  const top = topOf(water);
  return rise.map((pushed, index) => {
    const x = index * gap;
    const swell = waves.reduce((sum, [tall, tight, fast, start]) => sum + tall * Math.sin(tight * x - fast * seconds + start), 0);
    const climb = CLIMB * (Math.exp(-x / REACH) + Math.exp((x - width) / REACH));
    return top - size * (swell + climb + lift) - pushed * felt;
  });
}

export const edgesOf = (water: Water): { near: Float32Array; far: Float32Array } => ({ near: edge(water, NEAR, 0, 1), far: edge(water, FAR, LIFT, FELT) });
