// Pathya's words live in typed dictionaries (src/lang/en.ts, bn.ts: bn is typed as en's shape). Everything reads them by key through
// `translate('nav.plan')`, with values as `translate('dash.helloName', { name })`: the same name and call as in the GitHub Actions checker.
// A missing key is a compile error. `words` is the tree itself, only for a list of words or one that may not be there.
import type { Dictionary } from '@/lang/en';
import { readPrefs, usePrefs } from '@/lib/prefs';
import type { Lang } from '@/lib/types';

// Each language is a chunk of its own. The reader's is asked for in the page's head, beside the first bundle (public/theme.js; the server
// names the files), and is there before the first render (main.tsx); the other comes when the browser is idle or the reader picks it
// (lib/switching). The admin pages' words are chunks of their own in both languages: until `loadAdminWords` has run, `t.admin` is not there, and only the admin
// pages and a staff member's search read it.
const plain = (words: Omit<Dictionary, 'admin'>): Dictionary => words as Dictionary;
const dictionaries: Partial<Record<Lang, Dictionary>> = {};
let isStaffHere = false;

const adminWordsOf = (lang: Lang) => (lang === 'bn' ? import('@/lang/bn.admin') : import('@/lang/en.admin'));

export async function loadLanguage(lang: Lang): Promise<void> {
  const known = dictionaries[lang] ?? plain(lang === 'bn' ? (await import('@/lang/bn')).bn : (await import('@/lang/en')).en);
  dictionaries[lang] = isStaffHere && !known.admin ? { ...known, admin: (await adminWordsOf(lang)).adminWords } : known;
}

/** Brings the admin pages' words, and with them those of any language chosen later. */
export function loadAdminWords(lang: Lang): Promise<void> {
  isStaffHere = true;
  return loadLanguage(lang);
}

/** While one language is on its way the other stands in; a key is its own word if there is neither. */
const NOTHING = {} as Dictionary;
const dictionary = (lang: Lang): Dictionary => dictionaries[lang] ?? dictionaries.en ?? dictionaries.bn ?? NOTHING;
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

/** Every dot key of the dictionary that ends in a string ("kit.dialog.close"). */
type Leaves<Tree, Prefix extends string = ''> = {
  [Key in keyof Tree & string]: Tree[Key] extends string ? `${Prefix}${Key}` : Leaves<Tree[Key], `${Prefix}${Key}.`>;
}[keyof Tree & string];
export type MessageKey = Leaves<Dictionary>;

type Branch = { [key: string]: string | Branch };
/** What a message is filled with: `{name}` by name, `{0}` by place. A number takes the language's digits, a text stays as it is. */
type Value = string | number | undefined;
type Values = Readonly<Record<string, Value>>;
export type Translate = (key: MessageKey, ...values: [Values] | Value[]) => string;

function lookup(tree: Branch, key: string): string {
  let node: string | Branch | undefined = tree;
  for (const part of key.split('.')) {
    if (typeof node !== 'object') return key;
    node = node[part];
  }
  return typeof node === 'string' ? node : key;
}

/** By name, a text stays as it is and a number takes the language's digits; by place, everything takes them. */
function fill(text: string, values: readonly (Values | Value)[], lang: Lang): string {
  const [first] = values;
  const isNamed = typeof first === 'object';
  const known = (isNamed ? first : Object.fromEntries(values.entries())) as Values;
  return text.replace(/\{(\w+)\}/g, (gap, name: string) => {
    if (!Object.hasOwn(known, name)) return gap;
    const value = String(known[name] ?? '');
    return isNamed && typeof known[name] !== 'number' ? value : digits(value, lang);
  });
}

/** One function for each dictionary, so it only changes when the words do, and each key is looked up once. */
const translators = new WeakMap<Dictionary, Translate>();
function translatorOf(lang: Lang): Translate {
  const tree = dictionary(lang);
  const known = translators.get(tree);
  if (known) return known;
  const found = new Map<string, string>();
  const made: Translate = (key, ...values) => {
    let text = found.get(key);
    if (text === undefined) {
      text = lookup(tree as unknown as Branch, key);
      found.set(key, text);
    }
    return values.length > 0 ? fill(text, values, lang) : text;
  };
  translators.set(tree, made);
  return made;
}

/** The words for a component: it draws again when the language changes. */
export function useI18n() {
  const { lang } = usePrefs();
  return { lang, translate: translatorOf(lang), words: dictionary(lang), num: (value: string | number) => digits(String(value), lang) };
}

/** The same outside React, in the language chosen now. */
export const translate: Translate = (key, ...values) => translatorOf(readPrefs().lang)(key, ...values);

/** "12s", "1m 5s", "2h 3m": a duration in the language's words and digits. */
export function duration(totalSeconds: number, lang: Lang): string {
  const whole = Math.max(0, Math.round(totalSeconds));
  if (whole < 60) return translatorOf(lang)('kit.time.s', whole);
  if (whole < 3600) return translatorOf(lang)('kit.time.ms', Math.floor(whole / 60), whole % 60);
  return translatorOf(lang)('kit.time.hm', Math.floor(whole / 3600), Math.floor((whole % 3600) / 60));
}
