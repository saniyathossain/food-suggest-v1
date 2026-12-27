// Per-viewer preferences (language, theme, saved profile) in localStorage, shared via an external store.
import { useSyncExternalStore } from 'react';
import type { FastingChoiceInput, Lang, Profile, ThemeMode } from './types';

export interface Prefs { lang: Lang; theme: ThemeMode; profile: Profile | null; water: { until: number; glasses: number; past: Record<string, number> }; fasting: FastingChoiceInput }

const KEY = 'pathya.prefs';
export const NO_FASTING: FastingChoiceInput = { place: null, method: null, night: null, madhab: null, fasts: [] };
const listeners = new Set<() => void>();

/** Before other countries were known a place was saved as `district`; its code is the same. */
function withPlace(saved: Prefs): Prefs {
  const moved = <Value extends object>(value: Value): Value => {
    const { district, ...rest } = value as Value & { district?: string | null };
    return district === undefined ? value : ({ place: district, ...rest } as unknown as Value);
  };
  return { ...saved, fasting: { ...NO_FASTING, ...moved(saved.fasting) }, profile: saved.profile && moved(saved.profile) };
}

/** The day a count of water belongs to: the one it ends on, at midnight or, before a fast, in the morning. */
export function waterDay(until: number): string {
  const end = new Date(until - 1);
  return `${end.getFullYear()}-${String(end.getMonth() + 1).padStart(2, '0')}-${String(end.getDate()).padStart(2, '0')}`;
}

/** A count of water used to be saved with its day; now it carries the moment it ends, and the counts of the days before. */
function withWaterEnd(saved: Prefs): Prefs {
  const { day, until, glasses, past } = saved.water as Partial<Prefs['water']> & { glasses: number; day?: string };
  if (day === undefined && past !== undefined) return saved;
  const ends = until ?? (day === new Date().toDateString() ? new Date().setHours(24, 0, 0, 0) : 0);
  return { ...saved, water: { until: ends, glasses, past: past ?? (ends > 0 ? { [waterDay(ends)]: glasses } : {}) } };
}

/** A link can ask for its language (`?lang=bn`, as the sitemap lists them); it wins until the reader switches. */
function askedLang(): Lang | undefined {
  const asked = new URLSearchParams(location.search).get('lang');
  return asked === 'bn' || asked === 'en' ? asked : undefined;
}

function forgetAskedLang(): void {
  const address = new URL(location.href);
  if (!address.searchParams.has('lang')) return;
  address.searchParams.delete('lang');
  history.replaceState(history.state, '', address);
}

/** What is saved on this device, as this tab reads it. */
function load(): Prefs {
  // a first visit speaks the device's language (public/theme.js set it before first paint)
  const fallback: Prefs = { lang: document.documentElement.lang === 'bn' ? 'bn' : 'en', theme: 'light', profile: null, water: { until: 0, glasses: 0, past: {} }, fasting: NO_FASTING };
  try {
    const raw = localStorage.getItem(KEY);
    const saved = raw ? withWaterEnd(withPlace({ ...fallback, ...(JSON.parse(raw) as Partial<Prefs>) })) : fallback;
    return { ...saved, lang: askedLang() ?? saved.lang };
  } catch {
    return fallback;
  }
}

const night = window.matchMedia('(prefers-color-scheme: dark)');
let current = load();
apply(current);
night.addEventListener('change', () => apply(current));

function apply(prefs: Prefs): void {
  document.documentElement.dataset.theme = prefs.theme;
  document.documentElement.lang = prefs.lang;
  // the page's ground (--background in tokens.css) for the phone's status bar and an installed app's title bar
  const isDark = prefs.theme === 'dark' || (prefs.theme === 'auto' && night.matches);
  document.querySelector('meta[name="theme-color"]')?.setAttribute('content', isDark ? '#100e0b' : '#fcfbf8');
  document.querySelector('link[rel="manifest"]')?.setAttribute('href', `/app.${prefs.lang}.webmanifest`);
}

export function setPrefs(patch: Partial<Prefs>): void {
  if (patch.lang) forgetAskedLang();
  take({ ...current, ...patch });
  try {
    localStorage.setItem(KEY, JSON.stringify(current));
  } catch {
    // private mode: keep in memory only
  }
}

function take(next: Prefs): void {
  current = next;
  apply(current);
  listeners.forEach((listener) => listener());
}

/** Another tab saved its choices: they are this tab's too, or the next one saved here would undo them. `ready` runs before the words change. */
export function followPrefs(ready: (from: Lang, to: Lang) => Promise<unknown>): void {
  window.addEventListener('storage', ({ key, newValue }) => {
    if (key !== KEY || newValue === null) return;
    const next = load();
    const { lang } = current;
    take({ ...next, lang });
    if (next.lang !== lang) void ready(lang, next.lang).then(() => take({ ...current, lang: load().lang }));
  });
}

/** The preferences now, outside React (the i18n adapter's `translate`). */
export function readPrefs(): Prefs {
  return current;
}

export function usePrefs(): Prefs {
  return useSyncExternalStore(
    (listener) => {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    () => current,
  );
}
