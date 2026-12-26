// In the day header while the plan follows a fast: the next sehri or iftar, how long until it, and for which place. Without a
// place it asks for one and shows no time.
import { DayArc } from '@/components/fasting/DayArc';
import { MapPin } from '@/components/icons/page';
import { dayWords, useNextFast, useTimeLeft } from '@/lib/fasting';
import { clock, useI18n } from '@/lib/i18n';
import type { Fasting } from '@/lib/types';

const showTimes = () => document.getElementById('plan-times')?.scrollIntoView({ behavior: 'smooth', block: 'start' });

export function NextFast({ fasting }: { fasting: Fasting }) {
  const { t, lang, num } = useI18n();
  const next = useNextFast(fasting);
  const timeLeft = useTimeLeft();
  if (!fasting.place) {
    return (
      <div className="grid justify-items-start gap-3">
        <p className="text-subhead font-semibold">{t.fastTimes.title}</p>
        <p className="max-w-[44ch] text-subhead">{t.fastTimes.pickLead}</p>
        <button type="button" onClick={showTimes} className="press main-key inline-flex h-11 items-center gap-2 rounded-full px-5 text-subhead font-bold">
          <MapPin size={17} /> {t.fastTimes.pick}
        </button>
      </div>
    );
  }
  if (!next) return <p className="text-subhead">{t.fastTimes.noNext}</p>;
  const { event, left, days } = next;
  const day = fasting.days.find((item) => item.day === event.day);
  return (
    <div className="@container">
      <div className="grid items-end gap-4 @lg:grid-cols-[minmax(0,1fr)_minmax(0,20rem)]">
        <div className="grid gap-1">
          <p className="text-subhead font-semibold">
            {t.fastTimes.next[event.kind]} <span className="font-bold tabular-nums">{clock(event.time, lang)}</span>
          </p>
          <p role="timer" className="text-[32px] font-extrabold leading-tight tracking-tight tabular-nums">
            {t.fastTimes.left.replace('{time}', timeLeft(left, days))}
          </p>
          <p className="text-footnote">
            {fasting.place.name} · {dayWords(event.day, lang)} · {t.fastTimes.fast.replace('{n}', num(event.number))}
          </p>
        </div>
        {day?.sehri_ends && day.iftar && day.sehri_at && day.iftar_at && <DayArc sehri={day.sehri_ends} fajr={day.fajr} iftar={day.iftar} sehriAt={day.sehri_at} iftarAt={day.iftar_at} />}
      </div>
    </div>
  );
}
