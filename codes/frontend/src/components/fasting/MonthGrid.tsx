// The month: every day with its lunar day beneath it and a mark for its fast. The marks differ in shape as well as colour, the legend
// names them, and each day says all of it to a screen reader. Keyboard as in components/kit/calendar.tsx: arrows move by a day or a week,
// PageUp and PageDown by a month, Home and End to the ends of the week; one Tab stop for the whole grid.
import { useRef, type KeyboardEvent } from 'react';
import { ArrowLeft, ChevronRight, Minus } from '@/components/icons/page';
import { iso, parse } from '@/components/kit/calendar';
import { dayWords } from '@/lib/fasting';
import { markOf, useLunarWords, type Mark } from '@/lib/fastyear';
import { digits, useI18n } from '@/lib/i18n';
import type { CalendarDay, FastCalendar, FastKind, Lang } from '@/lib/types';

const MARKS: Mark[] = ['kept', 'open', 'must', 'closed'];
const shift = (day: string, days: number): string => {
  const date = parse(day);
  return iso(new Date(date.getFullYear(), date.getMonth(), date.getDate() + days));
};

/** The week begins on Saturday in Bangla, on Monday in English. */
const weekStart = (lang: Lang): number => (lang === 'bn' ? 6 : 1);

/** The first cell of the month's grid. */
export function gridStart(month: string, lang: Lang): string {
  return shift(month, -((parse(month).getDay() - weekStart(lang) + 7) % 7));
}

export const monthOf = (day: string): string => `${day.slice(0, 7)}-01`;
export const nextMonth = (month: string, by: number): string => {
  const date = parse(month);
  return iso(new Date(date.getFullYear(), date.getMonth() + by, 1));
};

function Sign({ mark }: { mark: Mark }) {
  return (
    <i className="fast-mark" data-mark={mark} aria-hidden>
      {mark === 'closed' && <Minus size={12} strokeWidth={3} />}
    </i>
  );
}

function Legend() {
  const { translate } = useI18n();
  return (
    <ul className="fast-legend">
      {MARKS.map((mark) => (
        <li key={mark}>
          <Sign mark={mark} /> {translate(`fastYear.marks.${mark}`)}
        </li>
      ))}
    </ul>
  );
}

type CellProps = Readonly<{ item: CalendarDay; mark: Mark | null; names: string; isOutside: boolean; isToday: boolean; isChosen: boolean; isStop: boolean; onPick: () => void }>;

function Cell({ item, mark, names, isOutside, isToday, isChosen, isStop, onPick }: CellProps) {
  const { translate, lang } = useI18n();
  const lunarWords = useLunarWords();
  const label = [dayWords(item.day, lang, 'long'), item.lunar && lunarWords(item.lunar), names, mark && translate(`fastYear.marks.${mark}`)].filter(Boolean).join(', ');
  return (
    <button
      type="button"
      role="gridcell"
      className="fast-cell"
      data-mark={mark ?? undefined}
      data-outside={isOutside || undefined}
      tabIndex={isStop ? 0 : -1}
      aria-selected={isChosen}
      aria-current={isToday ? 'date' : undefined}
      aria-label={label}
      onClick={onPick}
    >
      <b>{digits(String(parse(item.day).getDate()), lang)}</b>
      <small>{item.lunar ? digits(String(item.lunar.day), lang) : ''}</small>
      {mark && <Sign mark={mark} />}
    </button>
  );
}

/** "Rajab, Shaban 1448": the lunar months of the days on screen that belong to this month. */
function useLunarMonths(days: CalendarDay[]): string {
  const { words, num } = useI18n();
  const found = days.flatMap((item) => (item.lunar ? [item.lunar] : []));
  const names = [...new Set(found.map((lunar) => words.fastYear.months[lunar.month - 1] ?? ''))].join(', ');
  const years = [...new Set(found.map((lunar) => num(lunar.year)))].join('–');
  return `${names} ${years}`.trim();
}

type Props = Readonly<{ calendar: FastCalendar; kinds: Map<string, FastKind>; kept: string[]; month: string; chosen: string; isStale: boolean; onPick: (day: string) => void; onMonth: (month: string) => void }>;

export function MonthGrid({ calendar, kinds, kept, month, chosen, isStale, onPick, onMonth }: Props) {
  const { translate, lang } = useI18n();
  const grid = useRef<HTMLDivElement>(null);
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const lunarMonths = useLunarMonths(calendar.days.filter((item) => monthOf(item.day) === month));
  const heads = Array.from({ length: 7 }, (_, index) => new Date(2023, 0, 1 + ((weekStart(lang) + index) % 7)).toLocaleDateString(locale, { weekday: 'short' }));
  // the grid keeps one Tab stop even when the chosen day is in another month
  const stop = [chosen, calendar.today].find((day) => calendar.days.some((item) => item.day === day)) ?? month;
  const go = (day: string) => {
    onPick(day);
    requestAnimationFrame(() => grid.current?.querySelector<HTMLButtonElement>('[tabindex="0"]')?.focus());
  };
  const onKey = (event: KeyboardEvent) => {
    const column = (parse(stop).getDay() - weekStart(lang) + 7) % 7;
    const steps: Record<string, number> = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7, Home: -column, End: 6 - column };
    const by = steps[event.key];
    if (by !== undefined) go(shift(stop, by));
    else if (event.key === 'PageUp' || event.key === 'PageDown') go(nextMonth(monthOf(stop), event.key === 'PageUp' ? -1 : 1));
    else return;
    event.preventDefault();
  };
  const arrow = 'press key grid size-11 place-items-center rounded-full';
  return (
    <section aria-label={translate('fastYear.calendar')} className="fast-month surface">
      <header className="flex items-center justify-between gap-3">
        <div aria-live="polite" className="grid min-w-0 gap-0.5">
          <h2 className="text-title-2">{digits(parse(month).toLocaleDateString(locale, { month: 'long', year: 'numeric' }), lang)}</h2>
          <p className="text-subhead text-muted-foreground">{lunarMonths}</p>
        </div>
        <div className="flex gap-2">
          <button type="button" className={arrow} aria-label={translate('date.prev')} onClick={() => onMonth(nextMonth(month, -1))}><ArrowLeft size={18} /></button>
          <button type="button" className={arrow} aria-label={translate('date.next')} onClick={() => onMonth(nextMonth(month, 1))}><ChevronRight size={18} /></button>
        </div>
      </header>
      <div ref={grid} role="grid" aria-label={translate('fastYear.calendar')} aria-busy={isStale} className="fast-grid" onKeyDown={onKey}>
        <div role="row">{heads.map((head) => <span key={head} role="columnheader">{head}</span>)}</div>
        {Array.from({ length: 6 }, (_, week) => (
          <div role="row" key={week}>
            {calendar.days.slice(week * 7, week * 7 + 7).map((item) => (
              <Cell
                key={item.day}
                item={item}
                mark={markOf(item, kinds, kept)}
                names={item.fasts.map((slug) => kinds.get(slug)?.name).filter(Boolean).join(', ')}
                isOutside={monthOf(item.day) !== month}
                isToday={item.day === calendar.today}
                isChosen={item.day === chosen}
                isStop={item.day === stop}
                onPick={() => onPick(item.day)}
              />
            ))}
          </div>
        ))}
      </div>
      <Legend />
    </section>
  );
}
