// How fast the first page felt, by the three measures Google goes by (web.dev/vitals): when its main part stood there, how long a press waited
// for its answer, and how much the page jumped. Only the grade leaves the page, never the number.
import { note } from '@/lib/note';
import type { AppGrade, AppScreen } from '@/lib/types';

type Measure = 'speed_paint' | 'speed_reply' | 'speed_shift';
type Shift = PerformanceEntry & { value: number; hadRecentInput: boolean };
type Press = PerformanceEntry & { interactionId?: number };

/** Up to the first is good, up to the second is fair. */
const LIMITS: Record<Measure, [good: number, fair: number]> = { speed_paint: [2500, 4000], speed_reply: [200, 500], speed_shift: [0.1, 0.25] };
const SHORTEST_PRESS_MS = 40;
/** Jumps this close together are one. */
const PAUSE_MS = 1000;
const LONGEST_RUN_MS = 5000;

const graded = (measure: Measure, value: number): AppGrade => (value <= LIMITS[measure][0] ? 'good' : value <= LIMITS[measure][1] ? 'fair' : 'poor');

function watch(type: string, each: (entry: PerformanceEntry) => void, more: object = {}): PerformanceObserver | undefined {
  if (!PerformanceObserver.supportedEntryTypes?.includes(type)) return undefined;
  const observer = new PerformanceObserver((list) => list.getEntries().forEach(each));
  observer.observe({ type, buffered: true, ...more } as PerformanceObserverInit);
  return observer;
}

/** The worst run of jumps, as they come in. */
function shifts(): (entry: PerformanceEntry) => number {
  let worst = 0;
  let run = { sum: 0, from: 0, last: 0 };
  return (entry) => {
    const { value, hadRecentInput, startTime } = entry as Shift;
    if (hadRecentInput) return worst;
    const goesOn = run.sum > 0 && startTime - run.last < PAUSE_MS && startTime - run.from < LONGEST_RUN_MS;
    run = goesOn ? { ...run, sum: run.sum + value, last: startTime } : { sum: value, from: startTime, last: startTime };
    worst = Math.max(worst, run.sum);
    return worst;
  };
}

/** Watches the page that was opened first and notes its grades once, when it is put away. */
export function watchSpeed(screen: AppScreen): void {
  // opened behind another tab: its times say nothing about the page
  if (document.visibilityState === 'hidden') return;
  const seen: Partial<Record<Measure, number>> = {};
  const paint = watch('largest-contentful-paint', (entry) => (seen.speed_paint = entry.startTime));
  const jumped = shifts();
  const shift = watch('layout-shift', (entry) => (seen.speed_shift = jumped(entry)));
  if (shift) seen.speed_shift = 0;
  const press = watch('event', (entry) => {
    if ((entry as Press).interactionId) seen.speed_reply = Math.max(seen.speed_reply ?? 0, entry.duration);
  }, { durationThreshold: SHORTEST_PRESS_MS });
  const tell = () => {
    if (document.visibilityState !== 'hidden') return;
    document.removeEventListener('visibilitychange', tell);
    [paint, shift, press].forEach((observer) => observer?.disconnect());
    for (const [measure, value] of Object.entries(seen) as [Measure, number][]) note({ name: measure, screen, grade: graded(measure, value) });
  };
  document.addEventListener('visibilitychange', tell);
}
