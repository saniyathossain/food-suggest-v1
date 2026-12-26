// Sehri and iftar of the whole fast in one place: a week around today, or every day, and the same on paper. Beside the times always
// stands where they are from: the publisher and the day its table was loaded, or the method they were worked out by. A day without a
// time shows a dash and says whom to ask.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { createPortal } from 'react-dom';
import { ArrowRight, CalendarClock, Printer } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { SourceLink } from '@/components/mode/SourceLink';
import { PlacePick } from '@/components/plan/PlacePick';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { dayWords, shortTime } from '@/lib/fasting';
import { useWorkedOut } from '@/lib/fastyear';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { usePrint } from '@/lib/paper';
import type { FastDay, Fasting } from '@/lib/types';
import { cn } from '@/lib/utils';

const WEEK = 7;

/** Seven days from today (or the first, or the last seven). */
function weekAround(fasting: Fasting): FastDay[] {
  const start = Math.max(0, Math.min((fasting.today ?? 1) - 1, fasting.days.length - WEEK));
  return fasting.days.slice(start, start + WEEK);
}

function TimeTable({ days, today }: { days: FastDay[]; today: number | null }) {
  const { translate, lang, num } = useI18n();
  return (
    <table className="data-table w-full overflow-hidden rounded-lg [&_tr>:first-child]:w-12 text-start text-subhead max-sm:text-footnote [&_td]:whitespace-nowrap max-sm:[&_td]:!px-2 max-sm:[&_th]:!px-2 [&_td:nth-child(n+3)]:text-end [&_th:nth-child(n+3)]:text-end [&_th]:text-start">
      <thead>
        <tr>
          <th scope="col"><span className="sr-only">{translate('fastTimes.number')}</span></th>
          <th scope="col">{translate('fastTimes.date')}</th>
          <th scope="col">{translate('fastTimes.next.sehri')}</th>
          <th scope="col">{translate('fastTimes.fajr')}</th>
          <th scope="col">{translate('fastTimes.next.iftar')}</th>
        </tr>
      </thead>
      <tbody>
        {days.map((item) => (
          <tr key={item.day} aria-current={item.number === today ? 'date' : undefined} className={cn(item.number === today && 'bg-primary-soft font-semibold')}>
            <td>{num(item.number)}</td>
            <td>{dayWords(item.day, lang)}</td>
            <td className="font-semibold">{shortTime(item.sehri_ends, lang)}</td>
            <td>{shortTime(item.fajr, lang)}</td>
            <td className="font-semibold">{shortTime(item.iftar, lang)}</td>
          </tr>
        ))}
      </tbody>
    </table>
  );
}

function useNotes(fasting: Fasting): string[] {
  const { translate, lang } = useI18n();
  const starts = (fasting.confirmed ? translate('fasting.starts') : translate('fasting.expected')).replace('{day}', dayWords(fasting.first_day, lang, 'long'));
  const worked = useWorkedOut();
  const lacks = fasting.place !== null && fasting.days.some((item) => item.iftar === null);
  const { method, place } = fasting;
  return [starts, method && place ? worked(method, place) : '', lacks ? (method ? translate('places.noSun') : translate('fastTimes.missing')) : ''].filter(Boolean);
}

function useCredit(fasting: Fasting): string {
  const { translate, lang } = useI18n();
  return fasting.times_on ? translate('fastTimes.loaded', { day: dayWords(fasting.times_on, lang) }) : '';
}

function PaperTable({ fasting, place }: { fasting: Fasting; place: string }) {
  const { translate } = useI18n();
  const notes = useNotes(fasting);
  const credit = useCredit(fasting);
  return createPortal(
    <section className="paper-list" aria-hidden>
      <h1>{translate('fastTimes.title')}: {place}</h1>
      <p>{notes.join(' ')}</p>
      <TimeTable days={fasting.days} today={null} />
      {fasting.source && <p>{fasting.source.title}, {fasting.source.publisher}. {credit}</p>}
    </section>,
    document.body,
  );
}

type Props = { fasting: Fasting | null | undefined; failed: boolean; place: string; saving: boolean; onPlace: (code: string) => void };

export function FastTimes({ fasting, failed, place, saving, onPlace }: Props) {
  const { translate } = useI18n();
  if (fasting === null) return null;
  return (
    <section>
      <SectionTitle icon={CalendarClock} id="plan-times" title={translate('fastTimes.title')} lead={translate('fastTimes.lead')} accent="aubergine">
        <a href="/fasting" onClick={onLink} className="no-print press key inline-flex h-11 items-center gap-2 rounded-full px-5 text-subhead font-semibold">{translate('fastYear.whole')} <ArrowRight size={17} /></a>
      </SectionTitle>
      <div className="surface grid grid-cols-[minmax(0,1fr)] gap-6 rounded-xl p-5 sm:p-6 lg:grid-cols-[17rem_minmax(0,1fr)] lg:gap-8">
        <div className="grid content-start gap-4">
          <div className="grid gap-1.5">
            <Label htmlFor="plan-place">{translate('places.label')}</Label>
            <PlacePick id="plan-place" value={place} onChange={onPlace} disabled={saving} />
          </div>
          {fasting && <About fasting={fasting} />}
        </div>
        {failed && <ErrorBox />}
        {!failed && !fasting && <RowsShape rows={6} className="min-h-80" />}
        {fasting && (fasting.place ? <Month fasting={fasting} place={fasting.place.name} /> : <p className="max-w-[48ch] self-center text-callout text-muted-foreground">{translate('fastTimes.pickLead')}</p>)}
      </div>
    </section>
  );
}

function About({ fasting }: { fasting: Fasting }) {
  const notes = useNotes(fasting);
  const credit = useCredit(fasting);
  return (
    <div className="grid gap-2 text-subhead text-muted-foreground">
      {notes.map((note) => <p key={note}>{note}</p>)}
      <div className="grid gap-0.5">
        <SourceLink source={fasting.source} />
        <span className="text-caption">{credit}</span>
      </div>
    </div>
  );
}

function Month({ fasting, place }: { fasting: Fasting; place: string }) {
  const { translate } = useI18n();
  const [whole, setWhole] = useState(false);
  const { printing, print } = usePrint();
  return (
    <div className="grid min-w-0 content-start gap-4">
      <TimeTable days={whole ? fasting.days : weekAround(fasting)} today={fasting.today} />
      <div className="no-print flex flex-wrap gap-2">
        <Button variant="outline" aria-expanded={whole} onClick={() => setWhole(!whole)}>{whole ? translate('fastTimes.week') : translate('fastTimes.whole')}</Button>
        <Button variant="ghost" icon={Printer} onClick={print}>{translate('fastTimes.print')}</Button>
      </div>
      {printing && <PaperTable fasting={fasting} place={place} />}
    </div>
  );
}
