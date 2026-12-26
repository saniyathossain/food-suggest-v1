// Pathya's words live in typed dictionaries (src/lang/en.ts, bn.ts: bn is typed as en's shape). Pages read the tree (`t.nav.plan`);
// components ported from Shell Console call `t('kit.dialog.close', …args)` with a dot key, as they do there. Both read the same
// dictionaries: the adapter below is the bridge, typed so a missing key is a compile error.
import { useCallback } from 'react';
import { en, type Dictionary } from '@/lang/en';
import { readPrefs, usePrefs } from '@/lib/prefs';
import type { Lang } from '@/lib/types';

// English ships in the first bundle; Bangla is its own chunk, fetched before the first render when it is the saved language
// (main.tsx) and before the switch when the reader picks it (lib/switching). Until it is here, English stands in.
// The admin pages' words are chunks of their own in both languages: until `loadAdminWords` has run, `t.admin` is not there, and only the admin
// pages and a staff member's search read it.
const plain = (words: Omit<Dictionary, 'admin'>): Dictionary => words as Dictionary;
const dictionaries: Partial<Record<Lang, Dictionary>> = { en: plain(en) };
let isStaffHere = false;

const adminWordsOf = (lang: Lang) => (lang === 'bn' ? import('@/lang/bn.admin') : import('@/lang/en.admin'));

export async function loadLanguage(lang: Lang): Promise<void> {
  const known = dictionaries[lang] ?? plain((await import('@/lang/bn')).bn);
  dictionaries[lang] = isStaffHere && !known.admin ? { ...known, admin: (await adminWordsOf(lang)).adminWords } : known;
}

/** Brings the admin pages' words, and with them those of any language chosen later. */
export function loadAdminWords(lang: Lang): Promise<void> {
  isStaffHere = true;
  return loadLanguage(lang);
}

const dictionary = (lang: Lang): Dictionary => dictionaries[lang] ?? plain(en);
const BN_DIGITS = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

export function digits(value: string, lang: Lang): string {
  return lang === 'bn' ? value.replace(/\d/g, (digit) => BN_DIGITS[Number(digit)] ?? digit) : value;
}

/** The part of the day a Bangla speaker names before the hour: রাত ১০:০০, never "১০:০০ অপরাহ্ণ". */
function banglaPart(hour: number): string {
  if (hour < 4 || hour >= 20) return 'রাত';
  if (hour < 6) return 'ভোর';
  if (hour < 12) return 'সকাল';
  if (hour < 15) return 'দুপুর';
  return hour < 18 ? 'বিকেল' : 'সন্ধ্যা';
}

/** "13:30" -> "1:30 pm" / "দুপুর ১:৩০", locale-aware digits. */
export function clock(time: string, lang: Lang): string {
  const [hourText, minute = '00'] = time.split(':');
  const hour = Number(hourText);
  const twelve = hour % 12 === 0 ? 12 : hour % 12;
  if (lang === 'bn') return digits(`${banglaPart(hour)} ${twelve}:${minute}`, lang);
  return `${twelve}:${minute} ${hour < 12 ? 'am' : 'pm'}`;
}

export function useI18n() {
  const { lang } = usePrefs();
  return { lang, t: dictionary(lang), num: (value: string | number) => digits(String(value), lang) };
}

/** Every dot key of the dictionary that ends in a string ("kit.dialog.close"). */
type Leaves<Tree, Prefix extends string = ''> = {
  [Key in keyof Tree & string]: Tree[Key] extends string ? `${Prefix}${Key}` : Leaves<Tree[Key], `${Prefix}${Key}.`>;
}[keyof Tree & string];
export type MessageKey = Leaves<Dictionary>;

type Branch = { [key: string]: string | Branch };

function lookup(tree: Branch, key: string): string {
  let node: string | Branch | undefined = tree;
  for (const part of key.split('.')) {
    if (typeof node !== 'object') return key;
    node = node[part];
  }
  return typeof node === 'string' ? node : key;
}

/** A value in a message: numbers take the language's digits, missing ones are left out. */
function show(value: unknown, lang: Lang): string {
  if (value === undefined || value === null) return '';
  return digits(String(value), lang);
}

/** The message for a dot key in a language; arguments fill {0}, {1}… in order. */
export function message(lang: Lang, key: MessageKey, ...args: unknown[]): string {
  return lookup(dictionary(lang) as unknown as Branch, key).replace(/\{(\d+)\}/g, (_, index: string) => show(args[Number(index)], lang));
}

/** Shell Console's `t(key, …args)`, in the language chosen now (for code outside React or in a component that re-renders anyway). */
export function t(key: MessageKey, ...args: unknown[]): string {
  return message(readPrefs().lang, key, ...args);
}

/** `t` as a hook: the component re-renders when the language changes. */
export function useT(): (key: MessageKey, ...args: unknown[]) => string {
  const { lang } = usePrefs();
  return useCallback((key: MessageKey, ...args: unknown[]) => message(lang, key, ...args), [lang]);
}

/** "12s", "1m 5s", "2h 3m": a duration in the language's words and digits. */
export function duration(totalSeconds: number, lang: Lang): string {
  const whole = Math.max(0, Math.round(totalSeconds));
  if (whole < 60) return message(lang, 'kit.time.s', whole);
  if (whole < 3600) return message(lang, 'kit.time.ms', Math.floor(whole / 60), whole % 60);
  return message(lang, 'kit.time.hm', Math.floor(whole / 3600), Math.floor((whole % 3600) / 60));
}
