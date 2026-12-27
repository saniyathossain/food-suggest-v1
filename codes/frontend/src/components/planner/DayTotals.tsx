// The day at a glance: calories eaten against the day's reference (a ring), protein / carbs / fat as three small bars
// and the other meters. The reference is a typical adult's, not advice.
import { Donut } from '@/components/charts';
import { MeterRows } from '@/components/planner/MeterRows';
import { useI18n } from '@/lib/i18n';
import type { DayLog } from '@/lib/types';
import { cn } from '@/lib/utils';

const round = (value: number) => Math.round(value * 10) / 10;

export function DayTotals({ day }: { day: DayLog }) {
  const { translate, num } = useI18n();
  const kcal = day.meters.find((meter) => meter.key === 'kcal');
  const left = kcal ? Math.round(kcal.target - kcal.amount) : null;
  const macros = [
    { key: 'protein', label: translate('food.protein'), value: day.totals.protein_g ?? 0, color: 'var(--river)' },
    { key: 'carbs', label: translate('food.carbs'), value: day.totals.carb_g ?? 0, color: 'var(--saffron)' },
    { key: 'fat', label: translate('food.fat'), value: day.totals.fat_g ?? 0, color: 'var(--coral)' },
  ];
  return (
    <section aria-label={translate('planner.today')} className="surface grid gap-6 rounded-xl p-5 sm:p-7 lg:grid-cols-[minmax(0,27rem)_1fr]">
      <div className="grid content-center justify-items-start gap-3">
        <Donut
          data={macros}
          total={num(Math.round(day.totals.kcal ?? 0))}
          center={translate('food.kcal')}
          format={(value) => `${num(round(value))} ${translate('maker.gram')}`}
          ariaLabel={translate('planner.today')}
        />
        {left !== null && (
          <p className={cn('text-subhead font-semibold', left < 0 ? 'text-limit-ink' : 'text-recommended-ink')}>
            {left < 0 ? translate('planner.over', { n: num(-left) }) : translate('planner.left', { n: num(left) })}
          </p>
        )}
      </div>
      <div className="grid content-center gap-5">
        <MeterRows meters={day.meters} className="sm:grid-cols-2" />
        <p className="text-caption text-muted-foreground">{day.note}</p>
      </div>
    </section>
  );
}
