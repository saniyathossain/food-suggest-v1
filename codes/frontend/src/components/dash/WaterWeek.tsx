// Seven glasses, one a day, as full as was drunk: the counts this device has kept. A day without a count is an empty glass, not a zero.
import type { CSSProperties } from 'react';
import { GlassWater } from '@/components/icons/page';
import { GOAL, useGlasses } from '@/lib/glasses';
import { shift } from '@/components/planner/portion';
import { useI18n } from '@/lib/i18n';
import type { Fasting } from '@/lib/types';
import { Pane } from './Pane';

const WEEK = 7;

export function WaterWeek({ fasting, className }: { fasting: Fasting | null | undefined; className?: string }) {
  const { translate, num, lang } = useI18n();
  const { count, past, day } = useGlasses(fasting);
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const days = Array.from({ length: WEEK }, (_, index) => shift(day, index + 1 - WEEK)).map((date) => ({ date, glasses: date === day ? count : past[date] }));
  const counted = days.filter((item) => item.glasses !== undefined && item.glasses > 0);
  const sum = counted.reduce((total, item) => total + (item.glasses ?? 0), 0);
  const write = (date: string, weekday: 'short' | 'long') => new Date(`${date}T12:00:00`).toLocaleDateString(locale, { weekday });
  return (
    <Pane icon={GlassWater} id="water-week-title" fruit="water" title={translate('dash.waterWeek')} lead={counted.length > 0 ? translate('dash.waterSum', { n: num(sum), days: num(counted.length) }) : translate('dash.waterNone')} className={className}>
      <ol className="water-week">
        {days.map(({ date, glasses }, index) => (
          <li key={date} style={{ '--turn': index } as CSSProperties} aria-current={date === day ? 'date' : undefined}>
            <b aria-hidden>{glasses ? num(glasses) : ''}</b>
            <span aria-hidden className="water-glass"><i style={{ scale: `1 ${Math.min(1, (glasses ?? 0) / GOAL)}` }} /></span>
            <span aria-hidden>{write(date, 'short')}</span>
            <span className="sr-only">{`${write(date, 'long')}: ${glasses === undefined ? translate('dash.notCounted') : translate('dash.glasses', { n: num(glasses) })}`}</span>
          </li>
        ))}
      </ol>
    </Pane>
  );
}
