// The treat day in words, for the plan and for Today.
import { dayWords } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap, Lang, TreatDay, TreatMeal } from '@/lib/types';

/** the server's meals of the treat day; their names are those of the everyday meals */
export const TREAT_MEALS: readonly TreatMeal[] = ['lunch', 'evening', 'dinner'];

export const mealName = (boot: Bootstrap, meal: TreatMeal): string => boot.meal_slots.find((slot) => slot.slug === meal)?.name ?? meal;

/** 0 = Sunday, as the server counts; 4 January 2026 was one. */
export const weekdayName = (weekday: number, lang: Lang): string => new Date(2026, 0, 4 + weekday).toLocaleDateString(lang === 'bn' ? 'bn-BD' : 'en-GB', { weekday: 'long' });

/** What is on the plate: the favourite that leads, or the lighter dish when none can be offered. */
export const plateOf = (treat: TreatDay) => treat.plates[0] ?? treat.lighter[0];

/** "Friday 1 January, Lunch: Kacchi biryani"; null while there is nothing to tell. */
export function useTreatLine(boot: Bootstrap, treat: TreatDay | null | undefined): string | null {
  const { t, lang } = useI18n();
  const plate = treat && plateOf(treat);
  if (!treat?.next || !plate) return null;
  const day = treat.next.is_today ? t.treat.today : dayWords(treat.next.day, lang, 'long');
  return t.treat.line.replace('{day}', day).replace('{meal}', mealName(boot, treat.meal)).replace('{dish}', plate.name);
}
