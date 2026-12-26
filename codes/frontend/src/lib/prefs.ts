// Per-viewer preferences (language, theme, saved profile) in localStorage, shared via an external store.
import { useSyncExternalStore } from 'react';
import type { FastingChoiceInput, Lang, Profile, ThemeMode } from './types';

export interface Prefs { lang: Lang; theme: ThemeMode; profile: Profile | null; water: { day: string; glasses: number }; fasting: FastingChoiceInput }

const KEY = 'pathya.prefs';
const listeners = new Set<() => void>();

function load(): Prefs {
  // a first visit speaks the device's language (public/theme.js set it before first paint)
  const fallback: Prefs = { lang: document.documentElement.lang === 'bn' ? 'bn' : 'en', theme: 'light', profile: null, water: { day: '', glasses: 0 }, fasting: { district: null, madhab: null, fasts: [] } };
  try {
    const raw = localStorage.getItem(KEY);
    return raw ? { ...fallback, ...(JSON.parse(raw) as Partial<Prefs>) } : fallback;
  } catch {
    return fallback;
  }
}

let current = load();
apply(current);

function apply(prefs: Prefs): void {
  document.documentElement.dataset.theme = prefs.theme;
  document.documentElement.lang = prefs.lang;
}

export function setPrefs(patch: Partial<Prefs>): void {
  current = { ...current, ...patch };
  apply(current);
  try {
    localStorage.setItem(KEY, JSON.stringify(current));
  } catch {
    // private mode: keep in memory only
  }
  listeners.forEach((listener) => listener());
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
