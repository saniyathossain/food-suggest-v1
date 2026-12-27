// One person's medicines: the day, what to watch, each medicine with its label advice, those that were stopped, and the form for one more.
// On the medicines page and in the account's tab.
import { Eye, Info, ListRows, Pill } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { Heading } from '@/components/kit/heading';
import { Bones } from '@/components/kit/ink';
import { ErrorBox } from '@/components/kit/loaderror';
import { PaneShape } from '@/components/kit/routebones';
import { AddMedicine } from '@/components/medicine/AddMedicine';
import { DayBand, Taken } from '@/components/medicine/DayBand';
import { Findings } from '@/components/medicine/Findings';
import { useMyMedicines } from '@/components/medicine/people';
import { today } from '@/components/planner/portion';
import { Button } from '@/components/ui/button';
import { notice, confirmDialog } from '@/lib/confirm';
import { endpoints, refresh, send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import { onLink } from '@/lib/router';
import type { PersonMedicine } from '@/lib/types';

function Row({ item, onStop, onRemove }: Readonly<{ item: PersonMedicine; onStop: () => void; onRemove: () => void }>) {
  const { translate } = useI18n();
  const about = [item.generic?.name !== item.name && item.generic?.name, item.generic?.group, item.company].filter(Boolean).join(' · ');
  return (
    <li>
      <p className="med-note-head">
        <strong>{item.generic ? <a href={`/medicines/${item.generic.slug}`} onClick={onLink}>{item.name}</a> : item.name}</strong>
        {item.stopped_on && <span className="text-footnote text-muted-foreground">{translate('meds.stoppedOn')} {item.stopped_on}</span>}
      </p>
      {about && <p className="!text-footnote">{about}</p>}
      {!item.stopped_on && item.generic?.how_to_take && <p>{item.generic.how_to_take}</p>}
      <p className="-ms-3 flex flex-wrap">
        {!item.stopped_on && <Button variant="ghost" size="sm" onClick={onStop}>{translate('meds.stop')}</Button>}
        <Button variant="ghost" size="sm" onClick={onRemove}>{translate('meds.remove')}</Button>
      </p>
    </li>
  );
}

type Props = Readonly<{ profile: number; preset?: string | undefined; onChanged?: (() => void) | undefined }>;

export function MedicineDay({ profile, preset, onChanged }: Props) {
  const { translate, lang } = useI18n();
  const { data, previous, error } = useMyMedicines(profile);
  const mine = data ?? previous;
  const changed = () => {
    void refresh(endpoints.myMedicines(profile, lang)).catch(() => undefined);
    onChanged?.();
  };
  const patch = async (id: number, stoppedOn: string | null) => {
    try {
      await send(`/api/v1/me/profiles/${profile}/medicines/${id}`, 'PATCH', { stopped_on: stoppedOn });
      changed();
    } catch (failure) {
      await notice({ title: whyRefused(failure, translate) });
    }
  };
  const remove = async ({ id, name }: PersonMedicine) => {
    if (await confirmDialog({ title: translate('library.removeAsk', { name }), body: translate('library.removeBody'), action: translate('meds.remove'), tone: 'danger' })) await patch(id, null);
  };
  if (error && !mine) return <ErrorBox />;
  if (!mine) return <Bones name="medicines" className="grid gap-5"><PaneShape className="min-h-64" rows={4} /><PaneShape className="" rows={5} /></Bones>;
  const seen = new Map([...mine.day.flatMap((slot) => slot.medicines), ...mine.no_time].map((item) => [item.id, item]));
  const row = (item: PersonMedicine) => <Row key={item.id} item={item} onStop={() => void patch(item.id, today())} onRemove={() => void remove(item)} />;
  const hasFindings = mine.checks.drugs.length > 0 || mine.checks.foods.length > 0;
  return (
    <div className="grid gap-5">
      {mine.taking === 0 ? <EmptyState icon={Pill} title={translate('library.emptyMine')} lead={translate('library.emptyMineLead')} /> : (
        <section className="surface grid gap-4 rounded-xl p-5 sm:p-6">
          <div className="flex items-baseline justify-between gap-3">
            <Heading icon={Pill} as="h2">{translate('library.mineTitle')}</Heading>
            <span className="text-footnote text-muted-foreground">{translate('library.taking', { n: mine.taking })}</span>
          </div>
          <DayBand day={mine.day} />
          {mine.no_time.length > 0 && <div className="grid gap-1.5"><h3 className="text-subhead text-muted-foreground">{translate('library.noTime')}</h3><ul className="flex flex-wrap gap-x-6">{mine.no_time.map((item) => <Taken key={item.id} item={item} />)}</ul></div>}
        </section>
      )}
      {mine.taking > 0 && (
        <section className="surface grid gap-4 rounded-xl p-5 sm:p-6">
          <Heading icon={Eye} as="h2">{translate('library.watch')}</Heading>
          <p className="flex max-w-[70ch] items-start gap-2 text-subhead text-muted-foreground"><Info size={17} className="mt-0.5 shrink-0" /> {translate(hasFindings ? 'meds.checksLead' : 'library.checkNoneLead')}</p>
          <Findings drugs={mine.checks.drugs} foods={mine.checks.foods} />
        </section>
      )}
      <div className="grid items-start gap-5 lg:grid-cols-2">
        <AddMedicine profile={profile} taken={[...seen.values()].flatMap((item) => item.generic?.slug ?? [])} preset={preset} onAdded={changed} />
        {(seen.size > 0 || mine.stopped.length > 0) && (
          <section className="surface grid gap-4 rounded-xl p-5 sm:p-6">
            {seen.size > 0 && <><Heading icon={ListRows} as="h2">{translate('meds.title')}</Heading><ul className="med-notes">{[...seen.values()].map(row)}</ul></>}
            {mine.stopped.length > 0 && <><h3 className="text-subhead font-semibold text-muted-foreground">{translate('library.stopped')}</h3><ul className="med-notes">{mine.stopped.map(row)}</ul></>}
          </section>
        )}
      </div>
    </div>
  );
}
