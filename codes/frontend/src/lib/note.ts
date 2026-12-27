// "This happened", said in closed words from anywhere in the app (codes/backend/src/app/enums/app.rs). No name, no address, no value can be
// said here. The counter itself (lib/counting.ts) comes after the first screen; what is said before that waits.
import type { AppEventKind, AppGrade, AppScreen } from '@/lib/types';

type Page = 'screen';
type Speed = 'speed_paint' | 'speed_reply' | 'speed_shift';
export type Happening =
  | { name: Exclude<AppEventKind, Page | Speed> }
  | { name: Page; screen: AppScreen }
  | { name: Speed; screen: AppScreen; grade: AppGrade };

const MOST_WAITING = 40;
const waiting: Happening[] = [];
let counter: ((happening: Happening) => void) | null = null;

export function note(happening: Happening): void {
  if (counter) counter(happening);
  else if (waiting.length < MOST_WAITING) waiting.push(happening);
}

/** The counter takes over, with what was said before it came. */
export function noteTo(next: (happening: Happening) => void): void {
  counter = next;
  waiting.splice(0).forEach(next);
}
