// The meals of a day in their order, and the one somebody most likely means at an hour.
import type { Translate } from '@/lib/i18n';
import type { MealTime } from '@/lib/types';

export const MEALS: readonly MealTime[] = ['sehri', 'breakfast', 'lunch', 'snack', 'iftar', 'dinner'];

export function mealOfHour(hour: number): MealTime {
  if (hour >= 4 && hour < 11) return 'breakfast';
  if (hour >= 11 && hour < 16) return 'lunch';
  if (hour >= 16 && hour < 19) return 'snack';
  return 'dinner';
}

/** Servings on one plate; more is added a second time. */
export const SHARES = [0.5, 1, 1.5, 2] as const;
const SHARE_WORDS: Record<string, 'half' | 'one' | 'oneAndHalf'> = { 0.5: 'half', 1: 'one', 1.5: 'oneAndHalf' };

/** "One and a half servings", or the number for a share that has no word of its own. */
export function shareInWords(eaten: number, translate: Translate): string {
  const word = SHARE_WORDS[eaten];
  return word ? translate(`eat.shares.${word}`) : translate('eat.servings', { n: eaten });
}
