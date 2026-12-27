// What was eaten in the last two weeks, from the meal log: one figure at a time as a soft line against the reference, and under it, in the same
// columns, the days on which a limit was passed. The server says what the limits are and which were passed.
import { ChartShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { Trend } from '@/components/charts/Trend';
import { ArrowRight, Plus, ChartLine } from '@/components/icons/page';
import { buttonClass } from '@/components/ui/button-styles';
import { Segmented } from '@/components/ui/segmented';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { MealRange, MeterKey, Reference } from '@/lib/types';
import { amountOf, columnsOf, useDays } from '@/lib/week';
import { Pane } from './Pane';

const SHOWN = ['kcal', 'sugar', 'sodium', 'fibre'] as const satisfies MeterKey[];
const HUE: Record<(typeof SHOWN)[number], string> = { kcal: 'var(--chart-1)', sugar: 'var(--tone-rose)', sodium: 'var(--chart-4)', fibre: 'var(--tone-leaf)' };
const CHART = 208;

type Column = ReturnType<typeof columnsOf>[number];

function useDayNames(columns: Column[]) {
  const { lang } = useI18n();
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const write = (date: string, how: Intl.DateTimeFormatOptions) => new Date(`${date}T12:00:00`).toLocaleDateString(locale, how);
  return {
    names: columns.map(({ date }) => write(date, { weekday: 'long', day: 'numeric', month: 'long' })),
    ticks: columns.map(({ date }, index) => ((columns.length - 1 - index) % 3 === 0 ? write(date, { day: 'numeric', month: 'short' }) : '')),
  };
}

/** A dot for each day: small when the day stayed under the limit, a large one when it passed, none when nothing was written. */
function LimitDots({ columns, names, limits }: { columns: Column[]; names: string[]; limits: Reference[] }) {
  const { translate, words, num } = useI18n();
  return (
    <div className="limit-dots">
      <p>{translate('dash.limitDots')}</p>
      <ul>
        {limits.map(({ key }) => {
          const passed = columns.filter(({ day }) => day?.over.includes(key)).length;
          return (
            <li key={key}>
              <span>{words.dash.short[key as keyof typeof words.dash.short] ?? translate(`planner.meters.${key}`)}</span>
              <span aria-hidden className="limit-dots-days">
                {columns.map(({ date, day }, index) => <i key={date} title={day && names[index]} data-day={!day ? 'none' : day.over.includes(key) ? 'over' : 'under'} />)}
              </span>
              <span className="sr-only">{translate('dash.daysOver', { n: num(passed) })}</span>
            </li>
          );
        })}
      </ul>
    </div>
  );
}

function Nothing() {
  const { translate } = useI18n();
  return (
    <div className="dash-nothing">
      <p>{translate('dash.noMeals')}</p>
      <a href="/planner" onClick={onLink} className={buttonClass('outline')}>{translate('dash.writeMeal')} <Plus /></a>
    </div>
  );
}

function Days({ range }: { range: MealRange }) {
  const { translate, words, num } = useI18n();
  const [key, setKey] = useState<(typeof SHOWN)[number]>('kcal');
  const columns = columnsOf(range);
  const { names, ticks } = useDayNames(columns);
  const reference = range.references.find((item) => item.key === key);
  if (!reference) return null;
  // today is not over yet, so it does not count towards the average
  const whole = range.days.filter((day) => day.date !== range.to);
  const counted = whole.length > 0 ? whole : range.days;
  const mean = counted.reduce((sum, day) => sum + amountOf(day, key), 0) / counted.length;
  const reached = counted.filter((day) => (reference.kind === 'limit' ? day.over.includes(key) : amountOf(day, key) >= reference.target)).length;
  const round = (value: number) => (value >= 100 ? Math.round(value) : Math.round(value * 10) / 10);
  const format = (value: number) => num(round(value).toLocaleString('en-US'));
  const unit = words.dash.units[reference.unit as keyof typeof words.dash.units] ?? reference.unit;
  return (
    <>
      <div className="week-top">
        <p className="week-figure">
          <strong className="numeral">{format(mean)}</strong>
          <span>{translate('dash.meanDay', { unit })}</span>
          <small>{translate(reference.kind === 'limit' ? 'dash.passedOf' : 'dash.reachedOf', { n: num(reached), all: num(counted.length) })}</small>
        </p>
        <Segmented size="sm" label={translate('dash.show')} value={key} onChange={setKey} options={SHOWN.map((item) => ({ value: item, label: translate(`dash.short.${item}`) }))} />
      </div>
      <Trend
        isScaled
        height={CHART}
        lines={[{ key, label: translate(`planner.meters.${key}`), color: HUE[key], values: columns.map(({ day }) => (day ? amountOf(day, key) : null)) }]}
        names={names}
        ticks={ticks}
        format={format}
        label={`${translate(`planner.meters.${key}`)}, ${translate('dash.weekTitle')}`}
        limit={{ value: reference.target, label: `${reference.kind === 'limit' ? translate('dash.limit') : translate('dash.aim')} ${format(reference.target)}` }}
      />
      <LimitDots columns={columns} names={names} limits={range.references.filter((item) => item.kind === 'limit')} />
      <p className="dash-small">{translate('food.referenceNote')}</p>
    </>
  );
}

export function Week({ profile, className }: { profile: number | undefined; className?: string }) {
  const { translate } = useI18n();
  const { range, failed } = useDays(profile);
  return (
    <Pane
      icon={ChartLine}
      id="week-title"
      title={translate('dash.weekTitle')}
      className={className}
      aside={<a href="/planner" onClick={onLink} className="dash-more">{translate('nav.meals')} <ArrowRight size={16} /></a>}
    >
      {!range && !failed && <ChartShape figure className="min-h-[24rem] flex-1" />}
      {failed && <p className="dash-nothing">{translate('dash.failed')}</p>}
      {range && (range.days.length > 0 ? <Days range={range} /> : <Nothing />)}
    </Pane>
  );
}
