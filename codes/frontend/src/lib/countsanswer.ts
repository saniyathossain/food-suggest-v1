// May the counts be passed on to another service? Asked once, only while the server has such a service set up, and never of a browser that asks
// to be left alone (Global Privacy Control). The answer holds for the service it was given for, and is kept on this device; no answer means no.
import { useEffect, useSyncExternalStore } from 'react';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap } from '@/lib/types';

type Said = 'yes' | 'no';
export type CountsAnswer = Said | 'open';

const KEY = 'pathya.counts';
const listeners = new Set<() => void>();
/** The service the server passes counts on to; undefined until it said so, null when there is none. */
let service: string | null | undefined;
/** What was said, and about which service: "yes Google Analytics". */
let kept: string | undefined;

const isLeftAlone = (): boolean => (navigator as { globalPrivacyControl?: boolean }).globalPrivacyControl === true;

function readKept(): string {
  if (kept !== undefined) return kept;
  try {
    kept = localStorage.getItem(KEY) ?? '';
  } catch {
    kept = '';
  }
  return kept;
}

const answerFor = (name: string): CountsAnswer => (['yes', 'no'] as const).find((said) => readKept() === `${said} ${name}`) ?? 'open';

/** Somebody said yes to the very service that is set up now. */
export const mayPassOn = (): boolean => !isLeftAlone() && !!service && answerFor(service) === 'yes';

export function answerCounts(next: Said): void {
  if (!service) return;
  kept = `${next} ${service}`;
  try {
    localStorage.setItem(KEY, kept);
  } catch {
    // private mode: for this visit only
  }
  listeners.forEach((listener) => listener());
}

/** The other service's name and the answer so far; null while there is nothing to ask. */
export function useCountsAnswer(): { service: string; answer: CountsAnswer } | null {
  const { lang } = useI18n();
  const { data: boot } = useResource<Bootstrap>(endpoints.bootstrap(lang));
  const now = useSyncExternalStore((listener) => {
    listeners.add(listener);
    return () => listeners.delete(listener);
  }, readKept);
  const named = boot?.counting.passes_to;
  useEffect(() => {
    if (named !== undefined) service = named;
  }, [named]);
  return named && !isLeftAlone() ? { service: named, answer: now === '' ? 'open' : answerFor(named) } : null;
}
