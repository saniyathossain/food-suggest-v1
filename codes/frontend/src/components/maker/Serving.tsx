// One serving at a glance: a plate with its calories in the middle and a divided rim, protein, carbohydrate and fat beside it, and a line
// about the whole at the foot.
import type { ReactNode } from 'react';
import { Plate, type Portion } from '@/components/charts/Plate';
import { Rolling } from '@/components/kit/rolling';
import { useI18n } from '@/lib/i18n';
import type { Nutrients } from '@/lib/types';

const tenth = (value: number | null) => Math.round((value ?? 0) * 10) / 10;

export const MACROS = [
  { key: 'protein_g', word: 'food.protein', perGram: 4, color: 'var(--river)' },
  { key: 'carb_g', word: 'food.carbs', perGram: 4, color: 'var(--saffron)' },
  { key: 'fat_g', word: 'food.fat', perGram: 9, color: 'var(--coral)' },
] as const;

type Props = Readonly<{
  label: string;
  each: Nutrients | undefined;
  portions: Portion[];
  /** the figures are estimates, and the rim is divided by what the calories come from */
  isAbout?: boolean;
  children?: ReactNode;
}>;

export function Serving({ label, each, portions, isAbout = false, children }: Props) {
  const { translate, num } = useI18n();
  const kcal = num(Math.round(each?.kcal ?? 0));
  return (
    <section aria-label={label} className="surface maker-sum">
      <Plate portions={portions} className="maker-plate">
        {isAbout && <small>{translate('eat.about')}</small>}
        <b><Rolling text={kcal} /></b>
        <small>{translate('food.kcal')}</small>
      </Plate>
      <div className="grid min-w-0 content-center gap-3">
        <p className="sr-only" aria-live="polite">{isAbout && translate('eat.about')} {kcal} {translate('food.kcal')} {translate('maker.each')}</p>
        <p aria-hidden className="text-headline">{translate('maker.each')}</p>
        <dl className="grid gap-1.5">
          {MACROS.map(({ key, word, color }) => (
            <div key={key} className="flex items-baseline justify-between gap-4 text-subhead">
              <dt className="flex items-center gap-2 text-muted-foreground">{isAbout && <i aria-hidden className="dot" style={{ background: color }} />}{translate(word)}</dt>
              <dd className="font-semibold tabular-nums"><Rolling text={num(isAbout ? Math.round(each?.[key] ?? 0) : tenth(each?.[key] ?? null))} /> {translate('maker.gram')}</dd>
            </div>
          ))}
        </dl>
      </div>
      {children}
    </section>
  );
}
