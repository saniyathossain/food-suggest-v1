// The cooking timers: kept on this device by the moment they end, so a page left, reloaded or opened in another tab counts the same time.
// Whoever starts one hears it: its ringing is laid out in the sound card there and then (lib/bell), which a tab at the back cannot delay.
import { useSyncExternalStore } from 'react';
import { ringAt, silence } from '@/lib/bell';

export type CookTimer = Readonly<{
  id: string;
  /** the recipe it belongs to; null for one the cook set for themself */
  recipe: Readonly<{ slug: string; title: string }> | null;
  /** which step, from 0 */
  step: number | null;
  total: number;
  /** when it ends; null while it is paused */
  until: number | null;
  /** what was left when it was paused */
  left: number;
  /** "30 to 40 minutes": how much longer it may take after the ring */
  more: number;
}>;

export type NewTimer = Pick<CookTimer, 'recipe' | 'step' | 'total' | 'more'>;

const KEY = 'pathya.timers';
const MOST = 6;
const MINUTE_MS = 60_000;
/** One that rang and that nobody put away leaves on its own. */
const FORGOTTEN_MS = 2 * 60 * MINUTE_MS;

const isTimer = (value: unknown): value is CookTimer => {
  const timer = value as Partial<CookTimer> | null;
  return typeof timer?.id === 'string' && Number.isFinite(timer.total) && Number.isFinite(timer.left) && Number.isFinite(timer.more) && (timer.until === null || Number.isFinite(timer.until));
};

function load(): CookTimer[] {
  try {
    const saved: unknown = JSON.parse(localStorage.getItem(KEY) ?? '[]');
    return Array.isArray(saved) ? saved.filter(isTimer).filter((timer) => timer.until === null || timer.until > Date.now() - FORGOTTEN_MS) : [];
  } catch {
    return [];
  }
}

let timers = load();
const listeners = new Set<() => void>();

function show(next: CookTimer[]): void {
  timers = next;
  listeners.forEach((listener) => listener());
}

function save(next: CookTimer[]): void {
  try {
    localStorage.setItem(KEY, JSON.stringify(next));
  } catch {
    // storage blocked: the timers live as long as this tab
  }
  show(next);
}

/** Which of them this tab rings for, so that a second tab does not ring along. It outlives a reload. */
const MINE = 'pathya.timers.mine';

function ringHere(id: string, until: number): void {
  ringAt(id, until);
  try {
    sessionStorage.setItem(MINE, JSON.stringify([...new Set([...ringsHere(), id])].slice(-MOST)));
  } catch {
    // storage blocked: a reload forgets the ring, never the time
  }
}

function ringsHere(): string[] {
  try {
    const saved: unknown = JSON.parse(sessionStorage.getItem(MINE) ?? '[]');
    return Array.isArray(saved) ? saved.filter((id) => typeof id === 'string') : [];
  } catch {
    return [];
  }
}

// after a reload the browser wants a press before it lets a page make a sound
if (timers.length > 0) {
  const again = () => {
    const mine = ringsHere();
    for (const { id, until } of timers) if (until !== null && until > Date.now() && mine.includes(id)) ringAt(id, until);
  };
  window.addEventListener('pointerdown', again, { once: true, capture: true });
}

window.addEventListener('storage', ({ key }) => {
  if (key !== KEY) return;
  const before = timers;
  show(load());
  // put away, paused or moved in another tab: what was laid out here is no longer true
  for (const { id, until } of before) if (timers.find((timer) => timer.id === id)?.until !== until) silence(id);
});

function change(id: string, make: (timer: CookTimer) => CookTimer): void {
  const now = timers.find((timer) => timer.id === id);
  if (!now) return;
  const next = make(now);
  if (next.until === null) silence(id);
  else ringHere(id, next.until);
  save(timers.map((timer) => (timer.id === id ? next : timer)));
}

/** How much is left of it, never below 0. */
export const leftOf = (timer: CookTimer, now: number): number => (timer.until === null ? timer.left : Math.max(0, timer.until - now));

export const isUp = (timer: CookTimer, now: number): boolean => timer.until !== null && timer.until <= now;

export const isFull = (): boolean => timers.length >= MOST;

export function startTimer(timer: NewTimer): void {
  if (isFull()) return;
  const id = crypto.randomUUID();
  const until = Date.now() + timer.total;
  ringHere(id, until);
  save([...timers, { ...timer, id, until, left: timer.total }]);
}

export const pauseTimer = (id: string): void => change(id, (timer) => ({ ...timer, left: leftOf(timer, Date.now()), until: null }));

export const resumeTimer = (id: string): void => change(id, (timer) => ({ ...timer, until: Date.now() + timer.left }));

/** One minute more, also after it rang. */
export const addMinute = (id: string): void =>
  change(id, (timer) => {
    const left = leftOf(timer, Date.now()) + MINUTE_MS;
    return { ...timer, left, total: Math.max(timer.total, left), until: timer.until === null ? null : Date.now() + left };
  });

export function putAway(id: string): void {
  silence(id);
  save(timers.filter((timer) => timer.id !== id));
}

export function useTimers(): readonly CookTimer[] {
  return useSyncExternalStore(
    (listener) => {
      listeners.add(listener);
      return () => {
        listeners.delete(listener);
      };
    },
    () => timers,
  );
}

/** "4:07", from an hour on "1:02:09". */
export function clockText(seconds: number): string {
  const two = (value: number) => String(value).padStart(2, '0');
  const [hours, minutes] = [Math.floor(seconds / 3600), Math.floor((seconds % 3600) / 60)];
  return hours > 0 ? `${hours}:${two(minutes)}:${two(seconds % 60)}` : `${minutes}:${two(seconds % 60)}`;
}
