// Counts how often things happen and tells our own server (POST /api/v1/app/events). Never who, never an address or what was looked for: a page
// is only its kind. Sums go out half a minute after the first of them, and when the page is put away. A failed sending is forgotten: counting
// may never be felt.
import { mayPassOn } from '@/lib/countsanswer';
import { match } from '@/lib/router';
import { note, noteTo, type Happening } from '@/lib/note';
import type { AppEvent, AppEvents, AppScreen } from '@/lib/types';
import { watchSpeed } from '@/lib/speed';

const ADDRESS = '/api/v1/app/events';
const EVERY_MS = 30_000;
/** What the server takes at once, and the most of one kind. */
const MOST_LINES = 50;
const MOST_COUNT = 1000;

const PLAIN: Record<string, AppScreen> = {
  '/': 'today', '/plan': 'plan', '/planner': 'log', '/fasting': 'fasting', '/foods': 'foods', '/recipes': 'recipes', '/recipes/make': 'maker', '/recipes/idea': 'idea',
  '/recipes/idea/cook': 'cook', '/medicines': 'medicines', '/read': 'read', '/tools/bmi': 'bmi', '/pricing': 'pricing', '/login': 'sign_in', '/register': 'sign_in', '/forgot': 'sign_in', '/reset': 'sign_in',
  '/account': 'account', '/welcome': 'account',
};
const ABOUT_ONE: [string, AppScreen][] = [
  ['/condition/:slug', 'condition'], ['/food/:slug', 'food'], ['/recipe/:slug/cook', 'cook'], ['/recipe/:slug', 'recipe'], ['/medicines/:slug', 'medicine'], ['/read/:slug', 'article'],
];

/** The kind of page an address shows; undefined for the admin's pages and for addresses that lead nowhere. */
export const screenOf = (path: string): AppScreen | undefined => PLAIN[path] ?? ABOUT_ONE.find(([pattern]) => match(pattern, path))?.[1];

const held = new Map<string, AppEvent>();
let timer = 0;
/** Made for this visit, kept nowhere, and sent only by somebody who said yes. */
let visit = '';

function sendHeld(): void {
  window.clearTimeout(timer);
  timer = 0;
  const events = [...held.values()].slice(0, MOST_LINES);
  held.clear();
  if (events.length === 0) return;
  if (mayPassOn()) visit ||= crypto.randomUUID?.() ?? '';
  const body: AppEvents = { platform: 'web', version: '', events, ...(mayPassOn() && visit ? { visit } : {}) };
  const text = JSON.stringify(body);
  if (navigator.sendBeacon?.(ADDRESS, new Blob([text], { type: 'application/json' }))) return;
  void fetch(ADDRESS, { method: 'POST', body: text, headers: { 'content-type': 'application/json' }, keepalive: true }).catch(() => undefined);
}

function count(happening: Happening): void {
  const about = { ...('screen' in happening && { screen: happening.screen }), ...('grade' in happening && { grade: happening.grade }) };
  const key = `${happening.name}/${Object.values(about).join('/')}`;
  const before = held.get(key)?.count ?? 0;
  held.set(key, { name: happening.name, ...about, count: Math.min(before + 1, MOST_COUNT) });
  if (timer === 0) timer = window.setTimeout(sendHeld, EVERY_MS);
}

let isStarted = false;

/** Begins counting; the page that is open is the first one. */
export function startCounting(path: string): void {
  if (isStarted) return;
  isStarted = true;
  noteTo(count);
  note({ name: 'opened' });
  const landed = screenOf(path);
  if (landed) watchSpeed(landed);
  // after the speeds were noted (lib/speed.ts listens first)
  document.addEventListener('visibilitychange', () => document.visibilityState === 'hidden' && sendHeld());
  window.addEventListener('pagehide', sendHeld);
}
