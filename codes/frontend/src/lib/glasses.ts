// The glasses of water drunk, counted on this device only. A count lasts until midnight, except while the plan follows a fast: there
// midnight falls in the middle of the hours for drinking, so one count lasts the whole night, until the moment the server names for it
// (`water_ends`: the end of suhoor, or noon without a place). A count keeps its own end, so it also stays right offline.
import { useEffect } from 'react';
import { useMinute } from '@/lib/countdown';
import { daysBetween, todayIn } from '@/lib/fasting';
import { setPrefs, usePrefs } from '@/lib/prefs';
import type { FastDay, Fasting } from '@/lib/types';

export const GOAL = 8;

/** The fast before which the night at `now` lies; undefined on a day of its own. */
function fastAhead(fasting: Fasting | null | undefined, now: number): FastDay | undefined {
  const fast = fasting?.days.find((day) => Date.parse(day.water_ends) > now);
  if (!fast) return undefined;
  const today = todayIn(fasting?.place?.timezone ?? Intl.DateTimeFormat().resolvedOptions().timeZone, now);
  return daysBetween(today, fast.day) <= 1 ? fast : undefined;
}

const midnightAfter = (now: number): number => new Date(now).setHours(24, 0, 0, 0);

/** `fasting`: null = the plan follows no fast, undefined = not known (yet). */
export function useGlasses(fasting: Fasting | null | undefined) {
  const now = useMinute();
  const { until, glasses } = usePrefs().water;
  const count = now < until ? glasses : 0;
  const fast = fastAhead(fasting, now);
  const ends = fast ? Date.parse(fast.water_ends) : midnightAfter(now);
  // a glass poured before the times had arrived was counted up to midnight
  useEffect(() => {
    if (fasting && count > 0 && until !== ends) setPrefs({ water: { until: ends, glasses: count } });
  }, [fasting, count, until, ends]);
  const keep = (next: number) => setPrefs({ water: { until: fasting === undefined && count > 0 ? until : ends, glasses: Math.min(GOAL, next) } });
  // the evening before the first fast is still an ordinary day
  return { count, keep, night: fast !== undefined && fast.number > 1 };
}
