// The last days of the meal log as the charts read them: one column a day, null where nothing was written.
import { shift, today } from '@/components/planner/portion';
import { useResource } from '@/lib/api';
import type { DaySummary, MealRange, MeterKey } from '@/lib/types';

export const DAYS = 14;

export function useDays(profile: number | undefined): { range: MealRange | undefined; failed: boolean } {
  const to = today();
  const { data: range, error } = useResource<MealRange>(profile === undefined ? null : `/api/v1/me/profiles/${profile}/meals/range?from=${shift(to, 1 - DAYS)}&to=${to}`);
  return { range, failed: error !== undefined };
}

const FIELD = { kcal: 'kcal', sugar: 'sugar_g', sat_fat: 'sat_fat_g', sodium: 'sodium_mg', protein: 'protein_g', fibre: 'fibre_g', iron: 'iron_mg', calcium: 'calcium_mg', potassium: 'potassium_mg' } as const satisfies Record<MeterKey, keyof DaySummary['totals']>;

export const amountOf = (day: DaySummary, key: MeterKey): number => day.totals[FIELD[key]] ?? 0;

/** Every day from `from` to `to`, with what was written on it. */
export function columnsOf(range: MealRange): { date: string; day: DaySummary | undefined }[] {
  const written = new Map(range.days.map((day) => [day.date, day]));
  return Array.from({ length: DAYS }, (_, index) => shift(range.to, index + 1 - DAYS)).map((date) => ({ date, day: written.get(date) }));
}
