// What the dish somebody puts together comes to: the rim is divided by ingredient, and the whole pot stands in one line.
import { colorOf } from '@/components/maker/colors';
import { Serving } from '@/components/maker/Serving';
import { useI18n } from '@/lib/i18n';
import type { DishFigures } from '@/lib/types';

export function DishSum({ figures }: { figures: DishFigures | null }) {
  const { translate, num } = useI18n();
  const portions = (figures?.parts ?? []).map((part, place) => ({ value: part.kcal ?? 0, color: colorOf(place) }));
  return (
    <Serving label={translate('maker.share')} each={figures?.each} portions={portions}>
      {figures && <p className="maker-whole">{translate('maker.whole', { kcal: num(Math.round(figures.total.kcal ?? 0)), grams: num(figures.grams) })}</p>}
    </Serving>
  );
}
