// Fasting all year: the next fast (or a chosen day) with its sehri and iftar, the month with its lunar days, the sunnah fasts to keep, the
// days without fasting, and the school of law. Open to everybody. Nothing is counted or scored, and the page gives no rulings: what a
// school says is shown only after a scholar has read it.
import { Heading } from '@/components/kit/heading';
import { CardsShape } from '@/components/kit/shapes';
import { useMemo, useState } from 'react';
import { ClosedList, KeepList } from '@/components/fasting/FastList';
import { DayPane } from '@/components/fasting/DayPane';
import { gridStart, MonthGrid, monthOf } from '@/components/fasting/MonthGrid';
import { TimeRules } from '@/components/fasting/TimeRules';
import { Moon, UserRound, Book } from '@/components/icons';
import { Stethoscope, Ban } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageHead } from '@/components/kit/pagehead';
import { Reasons } from '@/components/plan/DoctorFirst';
import { todayIn } from '@/lib/fasting';
import { useFastCalendar, useFastingChoice } from '@/lib/fastyear';
import { useI18n } from '@/lib/i18n';
import type { FastingReason, FastKind, Madhab } from '@/lib/types';

const MADHABS: Madhab[] = ['hanafi', 'shafii', 'maliki', 'hanbali'];

const sooner = (left: FastKind, right: FastKind): number => (left.next_day ?? '9').localeCompare(right.next_day ?? '9');

function DoctorNote({ reasons }: { reasons: FastingReason[] }) {
  const { translate } = useI18n();
  return (
    <section aria-labelledby="fasting-doctor" className="surface grid gap-4 rounded-xl p-5 sm:p-6">
      <div className="flex items-start gap-3.5">
        <span className="tile size-10 shrink-0 rounded-xl [--tone:var(--coral)]" aria-hidden><Stethoscope size={20} /></span>
        <div className="grid gap-1">
          <Heading icon={Stethoscope} as="h2" id="fasting-doctor">{translate('fastYear.doctorTitle')}</Heading>
          <p className="max-w-[68ch] text-subhead text-muted-foreground">{translate('fastYear.doctorGeneral')}</p>
        </div>
      </div>
      {reasons.length > 0 && <Reasons items={reasons} />}
    </section>
  );
}

function Schools({ value, hasNote, onChange }: { value: Madhab | null; hasNote: boolean; onChange: (madhab: Madhab | null) => void }) {
  const { translate } = useI18n();
  return (
    <section aria-labelledby="fasting-madhab" className="grid gap-3">
      <Heading icon={Book} as="h2" id="fasting-madhab" className="text-title-2">{translate('fastYear.madhab')}</Heading>
      <p className="max-w-[62ch] text-subhead text-muted-foreground">{translate('fastYear.madhabLead')}</p>
      <div role="group" aria-labelledby="fasting-madhab" className="flex flex-wrap gap-2">
        {MADHABS.map((madhab) => (
          <button key={madhab} type="button" aria-pressed={value === madhab} onClick={() => onChange(value === madhab ? null : madhab)} className="chip press">{translate(`fastYear.madhabs.${madhab}`)}</button>
        ))}
      </div>
      {value && !hasNote && <p role="status" className="text-subhead">{translate('fastYear.madhabNone')}</p>}
    </section>
  );
}

export default function Fasting() {
  const { translate, lang } = useI18n();
  const { choice, change, doctorFirst, people, person, setPerson } = useFastingChoice();
  const [month, setMonth] = useState(() => monthOf(todayIn()));
  const [chosen, setChosen] = useState<string | null>(null);
  const { data, error, isStale } = useFastCalendar(choice, gridStart(month, lang));
  const kinds = useMemo(() => new Map((data?.fasts ?? []).map((kind) => [kind.slug, kind])), [data]);
  const sunnah = (data?.fasts ?? []).filter((kind: FastKind) => kind.stance === 'sunnah').sort(sooner);
  const closed = (data?.fasts ?? []).filter((kind: FastKind) => kind.stance === 'forbidden').sort(sooner);
  const pick = (day: string) => {
    setChosen(day);
    setMonth(monthOf(day));
  };
  const turnTo = (to: string) => {
    setChosen(null);
    setMonth(to);
  };
  // before anybody picks a day, the next fast stands there; a picked day waits for its month to arrive
  const next = data?.next ?? null;
  const day = data && (data.days.find((item) => item.day === chosen) ?? next ?? data.days.find((item) => item.day === data.today) ?? data.days[0]);
  const showNext = next && day && day.day !== next.day ? () => pick(next.day) : undefined;
  return (
    <main className="page grid grid-cols-[minmax(0,1fr)] gap-8 lg:gap-10">
      <PageHead icon={Moon} title={translate('fastYear.title')} lead={translate('fastYear.lead')} color="var(--aubergine)" />
      {people.length > 1 && (
        <div role="group" aria-label={translate('fastYear.person')} className="flex flex-wrap gap-2">
          {people.map((row) => (
            <button key={row.id} type="button" aria-pressed={row.id === person?.id} onClick={() => setPerson(row.id)} className="chip press"><UserRound size={15} /> {row.name}</button>
          ))}
        </div>
      )}
      {error && !data && <ErrorBox />}
      {!data && !error && <CardsShape count={2} lines={260} card="min-h-[34rem]" className="fast-top" />}
      {data && choice && day && (
        <>
          <div className="fast-top">
            <DayPane day={day} calendar={data} kinds={kinds} place={choice.place ?? ''} isNext={day.day === next?.day} onPlace={(code) => void change({ place: code || null, method: null })} onNext={showNext} />
            <MonthGrid calendar={data} kinds={kinds} kept={choice.fasts} month={month} chosen={day.day} isStale={isStale} onPick={pick} onMonth={turnTo} />
          </div>
          <DoctorNote reasons={doctorFirst} />
          <div className="grid grid-cols-[minmax(0,1fr)] gap-10 lg:grid-cols-[minmax(0,1.6fr)_minmax(0,1fr)] lg:gap-12">
            <section aria-labelledby="fasting-keep" className="grid content-start gap-4">
              <div className="grid gap-1">
                <Heading icon={Moon} as="h2" id="fasting-keep" className="text-title-2">{translate('fastYear.keep')}</Heading>
                <p className="max-w-[62ch] text-subhead text-muted-foreground">{translate('fastYear.keepLead')}</p>
              </div>
              <KeepList kinds={sunnah} kept={choice.fasts} onKeep={(fasts) => void change({ fasts })} />
            </section>
            <div className="grid content-start gap-10">
              <TimeRules calendar={data} choice={choice} onChange={(patch) => void change(patch)} />
              <Schools value={choice.madhab} hasNote={sunnah.some((kind) => kind.note !== null)} onChange={(madhab) => void change({ madhab })} />
              <section aria-labelledby="fasting-closed" className="grid gap-4">
                <Heading icon={Ban} as="h2" id="fasting-closed" className="text-title-2">{translate('fastYear.closedTitle')}</Heading>
                <ClosedList kinds={closed} />
              </section>
            </div>
          </div>
        </>
      )}
    </main>
  );
}
