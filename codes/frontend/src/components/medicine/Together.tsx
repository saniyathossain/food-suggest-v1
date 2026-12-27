// "Do these go together?": pick two or more medicines and see what is recorded between them and with food. Open to everybody; what is
// picked stands in the address, not on the server. It never says "safe": nothing recorded is not the same.
import { useState } from 'react';
import { Info, Pill, X } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { Findings } from '@/components/medicine/Findings';
import { LinkMap } from '@/components/medicine/LinkMap';
import { MedicineSign } from '@/components/medicine/MedicineCard';
import { PickMedicine } from '@/components/medicine/PickMedicine';
import { useMyGenerics } from '@/components/medicine/people';
import { Button } from '@/components/ui/button';
import { IconButton } from '@/components/ui/icon-button';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { askedList, setAsked } from '@/lib/address';
import type { MedicineCheck } from '@/lib/types';

const MOST = 10;

function Answer({ check }: Readonly<{ check: MedicineCheck }>) {
  const { translate } = useI18n();
  const { drugs, foods } = check.report;
  const count = drugs.length;
  return (
    <section aria-live="polite" className="surface grid gap-5 rounded-xl p-5 sm:p-6">
      <div className="med-answer">
        {check.medicines.length > 1 && <LinkMap medicines={check.medicines} drugs={drugs} />}
        <div className="grid content-center gap-2">
          <h2 className="text-title-2">{check.medicines.length < 2 ? translate('library.checkOne') : count > 0 ? translate('library.checkFound', { n: count }) : translate('library.checkNone')}</h2>
          <p className="flex items-start gap-2 text-subhead text-muted-foreground"><Info size={17} className="mt-0.5 shrink-0" /> {translate(count > 0 || check.medicines.length < 2 ? 'meds.checksLead' : 'library.checkNoneLead')}</p>
        </div>
      </div>
      <Findings drugs={drugs} foods={foods} />
    </section>
  );
}

export function Together() {
  const { translate, lang } = useI18n();
  const [picked, setPicked] = useState(() => askedList('with').slice(0, MOST));
  const mine = useMyGenerics();
  const answer = useResource<MedicineCheck>(picked.length > 0 ? endpoints.medicineCheck(picked, lang) : null);
  const check = picked.length > 0 ? answer.data ?? answer.previous : undefined;
  const choose = (next: string[]) => {
    const some = [...new Set(next)].slice(0, MOST);
    setAsked('with', some.join(','));
    setPicked(some);
  };
  const known = new Map(check?.medicines.map((item) => [item.slug, item]));
  return (
    <div className="grid gap-5">
      <section className="surface grid gap-4 rounded-xl p-5 sm:p-6">
        <div className="grid gap-1">
          <h2 className="text-title-3">{translate('library.checkTitle')}</h2>
          <p className="text-subhead text-muted-foreground">{translate('library.checkLead')}</p>
        </div>
        {picked.length > 0 && (
          <ul className="flex flex-wrap gap-2.5">
            {picked.map((slug) => {
              const item = known.get(slug);
              const name = item?.name ?? slug;
              return (
                <li key={slug} className="med-pick">
                  <MedicineSign group={item?.group_slug ?? slug} image={item?.image ?? null} />
                  <span className="grid min-w-0"><strong className="truncate">{name}</strong><small className="truncate">{item?.group}</small></span>
                  <IconButton icon={X} size="md" label={translate('library.take', { name })} onClick={() => choose(picked.filter((one) => one !== slug))} />
                </li>
              );
            })}
          </ul>
        )}
        {picked.length < MOST ? <PickMedicine taken={new Set(picked)} onPick={(item) => choose([...picked, item.slug])} /> : <p className="text-subhead text-muted-foreground">{translate('library.checkMost')}</p>}
        <div className="flex flex-wrap gap-2">
          {mine.some((slug) => !picked.includes(slug)) && <Button variant="outline" icon={Pill} onClick={() => choose([...picked, ...mine])}>{translate('library.checkMine')}</Button>}
          {picked.length > 0 && <Button variant="outline" onClick={() => choose([])}>{translate('library.checkClear')}</Button>}
        </div>
      </section>
      {answer.error && !check && <ErrorBox />}
      {check && <Answer check={check} />}
    </div>
  );
}
