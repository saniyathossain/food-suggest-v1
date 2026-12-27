// What was eaten against a day's amounts (sugar, salt, fibre, iron…), the energy left out: quiet rows that turn amber when a limit is passed.
import { useI18n } from '@/lib/i18n';
import type { Meter } from '@/lib/types';
import { cn } from '@/lib/utils';

/** what the server measures in (services/meals.rs) */
type Unit = 'kcal' | 'g' | 'mg';

const round = (value: number) => Math.round(value * 10) / 10;

export function MeterRows({ meters, className }: Readonly<{ meters: Meter[]; className?: string | undefined }>) {
  const { translate, num } = useI18n();
  return (
    <ul className={cn('grid gap-x-8 gap-y-2.5', className)}>
      {meters.filter((meter) => meter.key !== 'kcal').map((meter) => (
        <li key={meter.key} className="grid gap-1">
          <div className="flex items-baseline justify-between text-footnote">
            <span className="text-muted-foreground">{translate(`planner.meters.${meter.key}`)}</span>
            <span className={cn('tabular-nums', meter.over && 'font-semibold text-limit-ink')}>
              {num(round(meter.amount))} / {num(round(meter.target))} {translate(`dash.units.${meter.unit as Unit}`)}
            </span>
          </div>
          <span className="h-1.5 overflow-hidden rounded-full bg-muted">
            <span className={cn('meter-fill block h-full origin-left rounded-full', meter.over ? 'bg-limit' : meter.kind === 'goal' ? 'bg-[var(--river)]' : 'bg-[var(--brand)]')} style={{ transform: `scaleX(${Math.min(1, meter.share)})` }} />
          </span>
        </li>
      ))}
    </ul>
  );
}
