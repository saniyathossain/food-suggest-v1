// Before a fast: this person should see a doctor first. The server decides who and why (reviewed notes, or "ask your doctor" where
// no note is reviewed yet); this only shows it. It never says whether somebody may fast. The reader can put it away when they will
// not fast; in the fasting mode itself it always stands. "Take this list along" prints conditions and medicines and nothing else.
import { createPortal } from 'react-dom';
import { ArrowRight, Printer, Stethoscope } from '@/components/icons/page';
import { SourceLink } from '@/components/mode/SourceLink';
import { Button } from '@/components/ui/button';
import { digits, useI18n } from '@/lib/i18n';
import { usePrint } from '@/lib/paper';
import { usePersisted } from '@/lib/persisted';
import { onLink } from '@/lib/router';
import type { FastingNotice, FastingReason, PersonalPlan } from '@/lib/types';

/** The first fast as a day in words, and how far off it is. */
function useWhen(notice: FastingNotice) {
  const { translate, lang, num } = useI18n();
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const day = digits(new Date(`${notice.first_day}T00:00:00`).toLocaleDateString(locale, { day: 'numeric', month: 'long' }), lang);
  const starts = (notice.confirmed ? translate('fasting.starts') : translate('fasting.expected')).replace('{day}', day);
  return `${starts} ${translate('fasting.left', { n: num(notice.days_left) })}`;
}

/** Put away on this device for this person and this year. */
function usePutAway(plan: PersonalPlan) {
  const [away, setAway] = usePersisted(`fasting-notice:${plan.profile_id}:${plan.fasting?.hijri_year ?? ''}`, false);
  const isFasting = plan.plan.mode?.slug === plan.fasting?.mode;
  return { hidden: away && !isFasting, canHide: !isFasting, hide: () => setAway(true) };
}

export function Medal() {
  return (
    <span className="grid tile size-10 shrink-0 place-items-center rounded-xl [--tone:var(--coral)]" aria-hidden>
      <Stethoscope size={20} />
    </span>
  );
}

/** Only on paper: the list for the doctor, outside the page so that nothing else is printed with it. */
function DoctorList({ notice, name }: { notice: FastingNotice; name: string }) {
  const { translate } = useI18n();
  const when = useWhen(notice);
  const groups = [
    { title: translate('nav.conditions'), items: notice.conditions },
    { title: translate('fasting.medicines'), items: notice.medicines },
  ];
  return createPortal(
    <section className="paper-list" aria-hidden>
      <h1>{translate('fasting.listTitle', { name })}</h1>
      <p>{when}</p>
      {groups.map((group) => (
        <div key={group.title}>
          <h2>{group.title}</h2>
          {group.items.length > 0 ? (
            <ul>
              {group.items.map((item) => (
                <li key={item}>{item}</li>
              ))}
            </ul>
          ) : (
            <p>{translate('fasting.none')}</p>
          )}
        </div>
      ))}
    </section>,
    document.body,
  );
}

/** Each reason with what is known about it; those without a reviewed note share one line. */
export function Reasons({ items }: { items: FastingReason[] }) {
  const noted = items.filter((reason) => reason.noted);
  const unsure = items.filter((reason) => !reason.noted);
  return (
    <ul className="grid gap-x-8 gap-y-4 md:grid-cols-2">
      {noted.map((reason) => (
        <li key={reason.title} className="grid content-start gap-1">
          <strong className="text-subhead">{reason.title}</strong>
          <p className="text-subhead text-muted-foreground">{reason.reason}</p>
          <SourceLink source={reason.source} />
        </li>
      ))}
      {unsure.length > 0 && (
        <li className="grid content-start gap-1">
          <strong className="text-subhead">{unsure.map((reason) => reason.title).join(', ')}</strong>
          <p className="text-subhead text-muted-foreground">{unsure[0]?.reason}</p>
        </li>
      )}
    </ul>
  );
}

/** On the plan: every reason with its source, and the list to take along. */
export function DoctorFirst({ plan, name }: { plan: PersonalPlan; name: string }) {
  const { translate } = useI18n();
  if (!plan.fasting) return null;
  return <Notice key={plan.profile_id} plan={plan} notice={plan.fasting} name={name || translate('fasting.you')} />;
}

function Notice({ plan, notice, name }: { plan: PersonalPlan; notice: FastingNotice; name: string }) {
  const { translate } = useI18n();
  const when = useWhen(notice);
  const { hidden, canHide, hide } = usePutAway(plan);
  const { printing, print } = usePrint();
  if (hidden) return null;
  return (
    <section aria-labelledby="doctor-first-title" className="surface no-print grid gap-5 rounded-xl p-5 sm:p-6">
      <header className="flex items-start gap-3.5">
        <Medal />
        <div className="grid gap-1">
          <h2 id="doctor-first-title" className="text-title-3">{translate('fasting.title')}</h2>
          <p className="max-w-[68ch] text-subhead text-muted-foreground">{when} {translate('fasting.lead')}</p>
        </div>
      </header>
      <Reasons items={notice.reasons} />
      <div className="flex flex-wrap items-center gap-2">
        <Button icon={Printer} onClick={print}>{translate('fasting.print')}</Button>
        {canHide && <Button variant="ghost" onClick={hide}>{translate('fasting.hide')}</Button>}
      </div>
      {printing && <DoctorList notice={notice} name={name} />}
    </section>
  );
}

/** On Today: one line of why, and the way to the plan where the whole notice stands. */
export function DoctorFirstBrief({ plan }: { plan: PersonalPlan }) {
  if (!plan.fasting) return null;
  return <Brief plan={plan} notice={plan.fasting} />;
}

function Brief({ plan, notice }: { plan: PersonalPlan; notice: FastingNotice }) {
  const { translate } = useI18n();
  const when = useWhen(notice);
  const { hidden, canHide, hide } = usePutAway(plan);
  if (hidden) return null;
  return (
    <section aria-labelledby="doctor-first-title" className="surface flex flex-wrap items-center gap-x-5 gap-y-4 rounded-xl p-5">
      <div className="flex min-w-0 flex-1 basis-80 items-start gap-3.5">
        <Medal />
        <div className="grid min-w-0 gap-0.5">
          <h2 id="doctor-first-title" className="text-callout font-bold">{translate('fasting.title')}</h2>
          <p className="text-subhead text-muted-foreground">{when} {translate('fasting.because', { list: notice.reasons.map((reason) => reason.title).join(', ') })}</p>
        </div>
      </div>
      <div className="flex flex-wrap items-center gap-2">
        <a href="/plan" onClick={onLink} className="press key inline-flex h-11 items-center gap-2 rounded-full px-5 text-subhead font-bold">
          {translate('fasting.open')} <ArrowRight size={17} />
        </a>
        {canHide && <Button variant="ghost" onClick={hide}>{translate('fasting.hide')}</Button>}
      </div>
    </section>
  );
}
