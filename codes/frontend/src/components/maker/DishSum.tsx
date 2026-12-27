// What the dish comes to: a plate whose rim is divided by ingredient, the calories of one serving rolling in its middle, protein,
// carbohydrate and fat beside it, and the whole pot in one line.
import { Plate } from '@/components/charts/Plate';
import { colorOf } from '@/components/maker/colors';
import { Rolling } from '@/components/kit/rolling';
import { useI18n } from '@/lib/i18n';
import type { DishFigures } from '@/lib/types';

const tenth = (value: number | null) => Math.round((value ?? 0) * 10) / 10;

export function DishSum({ figures }: { figures: DishFigures | null }) {
  const { translate, num } = useI18n();
  const each = figures?.each;
  const macros = [
    { key: 'protein', label: translate('food.protein'), grams: each?.protein_g ?? null },
    { key: 'carbs', label: translate('food.carbs'), grams: each?.carb_g ?? null },
    { key: 'fat', label: translate('food.fat'), grams: each?.fat_g ?? null },
  ];
  return (
    <section aria-label={translate('maker.share')} className="surface maker-sum">
      <Plate portions={(figures?.parts ?? []).map((part, place) => ({ value: part.kcal ?? 0, color: colorOf(place) }))} className="maker-plate">
        <b><Rolling text={num(Math.round(each?.kcal ?? 0))} /></b>
        <small>{translate('food.kcal')}</small>
      </Plate>
      <div className="grid min-w-0 content-center gap-3">
        <p className="sr-only" aria-live="polite">{num(Math.round(each?.kcal ?? 0))} {translate('food.kcal')} {translate('maker.each')}</p>
        <p aria-hidden className="text-headline">{translate('maker.each')}</p>
        <dl className="grid gap-1.5">
          {macros.map((macro) => (
            <div key={macro.key} className="flex items-baseline justify-between gap-4 text-subhead">
              <dt className="text-muted-foreground">{macro.label}</dt>
              <dd className="font-semibold tabular-nums"><Rolling text={num(tenth(macro.grams))} /> {translate('maker.gram')}</dd>
            </div>
          ))}
        </dl>
      </div>
      {figures && <p className="maker-whole">{translate('maker.whole', { kcal: num(Math.round(figures.total.kcal ?? 0)), grams: num(figures.grams) })}</p>}
    </section>
  );
}
