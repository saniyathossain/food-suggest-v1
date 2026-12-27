// Under the sum: what could not be counted, one serving against a day, and how the dish suits each condition.
import { ChartLine, Info, Stethoscope } from '@/components/icons/page';
import { Heading } from '@/components/kit/heading';
import { MeterRows } from '@/components/planner/MeterRows';
import { FitChips } from '@/components/recipe/FitChips';
import { useI18n } from '@/lib/i18n';
import type { DishFigures } from '@/lib/types';
import { cn } from '@/lib/utils';

export function DishFacts({ figures, wide = false }: Readonly<{ figures: DishFigures; wide?: boolean }>) {
  const { translate } = useI18n();
  const missing = [
    figures.uncounted.length > 0 && translate('maker.uncounted', { names: figures.uncounted.join(', ') }),
    figures.gone.length > 0 && translate('maker.gone', { names: figures.gone.join(', ') }),
  ].filter((line) => line !== false);
  return (
    <div className={cn('grid content-start items-start gap-5', wide && 'lg:grid-cols-2')}>
      {missing.map((line) => (
        <p key={line} role="status" className="flex gap-2.5 rounded-xl bg-warning-soft p-4 text-subhead text-limit-ink">
          <Info size={18} className="mt-0.5 shrink-0" /> {line}
        </p>
      ))}
      <section className="surface grid gap-4 rounded-xl p-5">
        <Heading icon={ChartLine} as="h2">{translate('maker.day')}</Heading>
        <MeterRows meters={figures.meters} />
        <p className="text-caption text-muted-foreground">{figures.note}</p>
      </section>
      {figures.fit.length > 0 && (
        <section className="surface grid gap-3 rounded-xl p-5">
          <div>
            <Heading icon={Stethoscope} as="h2">{translate('maker.fit')}</Heading>
            <p className="mt-1 text-footnote text-muted-foreground">{translate('maker.fitLead')}</p>
          </div>
          <FitChips fit={figures.fit} withWhy />
        </section>
      )}
    </div>
  );
}
