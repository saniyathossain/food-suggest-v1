// "What shall I cook?": the question and the dish that came of it. The question stays in this tab (session storage), so cook mode, a reload and
// the way back show the same dish: the same seed is the same dish for the server.
import { useEffect, useState } from 'react';
import { endpoints, send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { note } from '@/lib/note';
import { readPrefs } from '@/lib/prefs';
import type { Idea, IdeaAnswer, IdeaAsk } from '@/lib/types';

const KEY = 'pathya.idea';
/** So many dishes back are not offered again at once. */
const REMEMBERED = 6;
export const MOST_PEOPLE = 12;
/** Of any list in the question (the server's own bound). */
export const MOST_NAMED = 40;

/** What is saved about the reader is asked for from the start; each of it can be taken away on the page. */
export function freshAsk(): IdeaAsk {
  const { profile } = readPrefs();
  const { allergens = [], budget } = profile?.criteria ?? {};
  return { mood: null, kind: null, minutes: null, servings: 2, conditions: profile?.conditions ?? [], allergens, without: [], have: [], budget: budget === 'low' ? budget : null, seed: null, seen: [] };
}

function load(): IdeaAsk {
  try {
    const saved = JSON.parse(sessionStorage.getItem(KEY) ?? 'null') as Partial<IdeaAsk> | null;
    return saved ? { ...freshAsk(), ...saved } : freshAsk();
  } catch {
    return freshAsk();
  }
}

const newSeed = (): number => crypto.getRandomValues(new Uint32Array(1))[0] ?? 1;

type Answered = { of: string; idea: Idea | null; error: unknown };

export type Cooking = {
  ask: IdeaAsk;
  /** null before the first mood, and when nothing fits */
  idea: Idea | null;
  /** the dish shown is still the one before */
  isWaiting: boolean;
  isNothing: boolean;
  error: unknown;
  change: (patch: Partial<IdeaAsk>) => void;
  /** a new dish, for another mood when one is given */
  roll: (patch?: Partial<IdeaAsk>) => void;
  again: () => void;
};

export function useIdea(): Cooking {
  const { lang } = useI18n();
  const [ask, setAsk] = useState(load);
  const [turn, setTurn] = useState(0);
  const [answered, setAnswered] = useState<Answered>({ of: '', idea: null, error: null });
  const asked = ask.seed === null ? '' : JSON.stringify(ask);
  const of = `${lang}${asked}`;
  useEffect(() => {
    if (!asked) return;
    let live = true;
    send<IdeaAnswer>(endpoints.idea(lang), 'POST', JSON.parse(asked))
      .then(({ idea }) => live && setAnswered({ of, idea, error: null }))
      .catch((error: unknown) => live && setAnswered((now) => ({ of, idea: now.idea, error })));
    return () => {
      live = false;
    };
  }, [lang, asked, of, turn]);
  const keep = (next: IdeaAsk) => {
    try {
      sessionStorage.setItem(KEY, JSON.stringify(next));
    } catch {
      // storage blocked: the dish lives as long as the page
    }
    setAsk(next);
  };
  const idea = asked ? answered.idea : null;
  const isAnswered = answered.of === of;
  return {
    ask,
    idea,
    isWaiting: asked !== '' && !isAnswered,
    isNothing: asked !== '' && isAnswered && !answered.idea && !answered.error,
    error: isAnswered ? answered.error : null,
    change: (patch) => keep({ ...ask, ...patch }),
    roll: (patch = {}) => {
      note({ name: 'idea_made' });
      const seen = idea ? [...ask.seen.filter((slug) => slug !== idea.pattern), idea.pattern].slice(-REMEMBERED) : ask.seen;
      keep({ ...ask, ...patch, seen, seed: newSeed() });
    },
    again: () => setTurn((now) => now + 1),
  };
}
