// One day of the fasting calendar: its date and the moon's, how long until the next sehri or iftar, the way of the sun between them, and
// which fasts fall on it. A time says whether it is official or worked out. Without a place there is no time.
import { CircleAlert, Check } from '@/components/icons/page';
import { DayArc } from '@/components/fasting/DayArc';
import { MoonFace } from '@/components/fasting/MoonFace';
import { PlacePick } from '@/components/plan/PlacePick';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { useMinute } from '@/lib/countdown';
import { dayWords, daysBetween, todayIn, useTimeLeft } from '@/lib/fasting';
import { useAhead, useLunarWords, useWorkedOut } from '@/lib/fastyear';
import { digits, useI18n } from '@/lib/i18n';
import type { CalendarDay, DayTimes, FastCalendar, FastKind } from '@/lib/types';

type Props = Readonly<{
  day: CalendarDay;
  calendar: FastCalendar;
  kinds: Map<string, FastKind>;
  place: string;
  isNext: boolean;
  onPlace: (code: string) => void;
  onNext: (() => void) | undefined;
}>;

/** "Iftar in 2 h 14 min" on the day, "In 3 days" before it. */
function useWhen(day: CalendarDay, zone: string | undefined): string {
  const { t, lang } = useI18n();
  const ahead = useAhead(day);
  const timeLeft = useTimeLeft();
  const now = useMinute();
  const today = todayIn(zone, now);
  const away = daysBetween(today, day.day);
  if (ahead && ahead.days <= 1) return t.fastYear.inProgress.replace('{kind}', t.fastTimes.next[ahead.kind]).replace('{time}', timeLeft(ahead.left, 0));
  if (away > 1) return t.fastYear.inDays.replace('{n}', digits(String(away), lang));
  if (away === 1) return t.fastYear.tomorrow;
  if (day.day !== today) return '';
  return day.times ? t.fastYear.over : t.fastYear.today;
}

function Fasts({ day, kinds }: { day: CalendarDay; kinds: Map<string, FastKind> }) {
  const { t } = useI18n();
  const found = day.fasts.map((slug) => kinds.get(slug)).filter((kind): kind is FastKind => kind !== undefined);
  const isClosed = found.some((kind) => kind.stance === 'forbidden');
  if (!day.lunar) return <p className="text-subhead">{t.fastYear.unknown}</p>;
  if (found.length === 0) return <p className="text-subhead">{t.fastYear.noFast}</p>;
  return (
    <div className="grid gap-1.5">
      {isClosed && (
        <p className="flex items-center gap-2 text-callout font-bold">
          <CircleAlert size={18} /> {t.fastYear.notAllowed}
        </p>
      )}
      <ul className="grid gap-1.5">
        {found.map((kind) => (
          <li key={kind.slug} className="flex items-start gap-2 text-subhead">
            {!isClosed && <Check size={17} className="mt-0.5 shrink-0" />}
            <span><strong>{kind.name}:</strong> {kind.reason}</span>
          </li>
        ))}
      </ul>
    </div>
  );
}

function About({ calendar, times }: { calendar: FastCalendar; times: DayTimes }) {
  const { t } = useI18n();
  const worked = useWorkedOut();
  if (times.official) return <p className="fast-day-about">{t.fastYear.official}</p>;
  const { method, place } = calendar;
  if (!method || !place) return null;
  return (
    <div className="fast-day-about grid gap-1.5">
      {times.night && <p className="font-semibold">{t.places.nightUsed[times.night]}</p>}
      <p>{worked(method, place)}</p>
    </div>
  );
}

export function DayPane({ day, calendar, kinds, place, isNext, onPlace, onNext }: Props) {
  const { t, lang } = useI18n();
  const lunarWords = useLunarWords();
  const isClosed = day.fasts.some((slug) => kinds.get(slug)?.stance === 'forbidden');
  // no sehri or iftar on a day without fasting
  const when = useWhen(isClosed ? { ...day, times: null } : day, calendar.place?.timezone);
  return (
    <section aria-labelledby="fast-day-title" data-fruit={isClosed ? 'almond' : 'mango'} className="fast-day juice">
      <header className="fast-day-head">
        <div className="grid min-w-0 gap-1">
          <h2 id="fast-day-title">{dayWords(day.day, lang, 'long')}</h2>
          {day.lunar && (
            <p className="text-subhead">
              {lunarWords(day.lunar)}
              {!day.lunar.confirmed && <span className="fast-day-maybe">{t.fastYear.expected}</span>}
            </p>
          )}
        </div>
        {day.lunar && <MoonFace day={day.lunar.day} className="moon-face" />}
      </header>
      {when && (
        <p className="fast-day-when">
          {isNext && <span>{t.fastYear.nextFast}</span>}
          <strong className="numeral" role="timer">{when}</strong>
        </p>
      )}
      {!isClosed && day.times && <DayArc sehri={day.times.sehri_ends} fajr={day.times.fajr} iftar={day.times.iftar} sehriAt={day.times.sehri_at} iftarAt={day.times.iftar_at} />}
      {!isClosed && !day.times && <p className="max-w-[46ch] text-subhead">{calendar.place ? t.places.noSun : t.fastYear.pickPlace}</p>}
      <Fasts day={day} kinds={kinds} />
      <div className="fast-day-foot">
        <div className="grid gap-1.5">
          <Label htmlFor="fasting-place">{t.fastYear.placeFor}</Label>
          <PlacePick id="fasting-place" value={place} onChange={onPlace} />
        </div>
        {!isClosed && day.times && <About calendar={calendar} times={day.times} />}
      </div>
      {onNext && <Button variant="outline" className="w-fit" onClick={onNext}>{t.fastYear.backToNext}</Button>}
    </section>
  );
}
