// The top of My plan: a big greeting with the person's name, this week as round date pills (today in
// main-key) and what the plan says in one line beside a plate divided the same way; then the meals on a day track (5 am to midnight, now marked),
// and eat more / go easy / avoid each with its share of the foods as a meter. Numbers come from the
// plan itself; nothing is invented.
import { Ban, CircleAlert, ThumbsUp } from '@/components/icons/page';
import { DayTrack, Plate } from '@/components/charts';
import { Fact } from '@/components/kit/fact';
import { CountUp } from '@/components/kit/countup';
import { NextFast } from '@/components/plan/NextFast';
import { digits, useI18n } from '@/lib/i18n';
import type { Fasting, Plan } from '@/lib/types';
import { cn } from '@/lib/utils';

function week(today: Date): Date[] {
  const start = new Date(today);
  start.setDate(today.getDate() - 3);
  return Array.from({ length: 7 }, (_, offset) => {
    const day = new Date(start);
    day.setDate(start.getDate() + offset);
    return day;
  });
}

export function DayHeader({ name, data, insight, fasting }: { name: string; data: Plan; insight?: string | undefined; fasting?: Fasting | null | undefined }) {
  const { translate, lang, num } = useI18n();
  const today = new Date();
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const ownSlots = (data.mode?.slots ?? []).filter((slot) => slot.time !== null).map((slot) => ({ name: slot.name, time: slot.time ?? '' }));
  const track = ownSlots.length > 0 ? ownSlots : data.meals.map((meal) => ({ name: meal.name, time: meal.time }));
  const meals = (data.mode?.slots.length ?? 0) > 0 ? (data.mode?.slots.length ?? 0) : data.meals.length;
  const total = data.foods.recommended.length + data.foods.limit.length + data.foods.avoid.length || 1;
  const lists = [
    { label: translate('verdict.recommended'), value: data.foods.recommended.length, icon: ThumbsUp, color: 'var(--recommended)' },
    { label: translate('verdict.limit'), value: data.foods.limit.length, icon: CircleAlert, color: 'var(--limit)' },
    { label: translate('verdict.avoid'), value: data.foods.avoid.length, icon: Ban, color: 'var(--avoid)' },
  ];
  return (
    <section className="surface grid min-w-0 gap-6 rounded-xl p-4 sm:p-7 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.1fr)] lg:items-center">
      <div className="grid min-w-0 gap-4">
        <div className="grid grid-cols-[minmax(0,1fr)_auto] items-center gap-x-6 gap-y-3">
          <div className="grid gap-1.5">
            <p className="text-subhead text-muted-foreground">{today.toLocaleDateString(locale, { weekday: 'long', day: 'numeric', month: 'long' })}</p>
            <p className="text-display leading-none">{translate('dayHeader.hello', { name })}</p>
          </div>
          <Plate portions={lists.map(({ value, color }) => ({ value, color }))} className="size-24 sm:size-36">
            <b className="numeral text-title-2 leading-none sm:text-large-title">{num(total)}</b>
            <small className="text-caption text-muted-foreground">{translate('dayHeader.foods')}</small>
          </Plate>
          {insight && <p className="col-span-2 max-w-[52ch] text-callout text-muted-foreground">{insight}</p>}
        </div>
        <ol className="grid max-w-md grid-cols-7 gap-1 sm:gap-2" aria-label={translate('dayHeader.week')}>
          {week(today).map((day) => {
            const isToday = day.toDateString() === today.toDateString();
            return (
              <li key={day.toISOString()} aria-current={isToday ? 'date' : undefined} className={cn('grid min-w-0 justify-items-center gap-0.5 rounded-full py-2.5', isToday ? 'main-key' : 'bg-muted text-muted-foreground')}>
                <span className="text-callout font-extrabold leading-none sm:text-title-3">{digits(String(day.getDate()), lang)}</span>
                <span className="text-[11px] sm:text-caption">{day.toLocaleDateString(locale, { weekday: 'short' })}</span>
              </li>
            );
          })}
        </ol>
      </div>
      <div className="grid grid-cols-3 gap-2 sm:gap-3">
        <div className="pastel col-span-3 grid gap-3 p-4 sm:p-5" style={{ ['--tile' as string]: 'var(--tint-sky)' }}>
          {fasting ? <NextFast fasting={fasting} /> : (
            <div className="flex items-baseline justify-between gap-3">
              <p className="text-subhead font-semibold">{translate('dayHeader.meals')}</p>
              <div className="text-[32px] font-extrabold leading-none tracking-tight tabular-nums">
                <CountUp value={meals} />
              </div>
            </div>
          )}
          {(!data.mode || data.mode.kind !== 'religious_fast' || ownSlots.length > 0) && <DayTrack meals={track} label={translate('dayHeader.track')} />}
        </div>
        {lists.map((item) => (
          <Fact key={item.label} icon={item.icon} color={item.color} label={item.label} figure={<CountUp value={item.value} />} note={translate('dayHeader.foods')} share={item.value / total} />
        ))}
      </div>
    </section>
  );
}
