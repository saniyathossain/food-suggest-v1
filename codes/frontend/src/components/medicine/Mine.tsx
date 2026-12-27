// "Mine" on the medicines page: the person's own day. Signed out, or with a tier without it, it says what it is for and how to get it.
import { useState } from 'react';
import { UpgradeCard } from '@/components/account/Upgrade';
import { EmptyState } from '@/components/journey/EmptyState';
import { Pill } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { FilterChip } from '@/components/kit/filterchip';
import { Bones } from '@/components/kit/ink';
import { PaneShape } from '@/components/kit/routebones';
import { MedicineDay } from '@/components/medicine/MedicineDay';
import { useMayKeep, usePeople } from '@/components/medicine/people';
import { asked } from '@/lib/address';
import { useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import { navigate } from '@/lib/router';

function Invitation() {
  const { translate } = useI18n();
  const auth = useAuth();
  const here = encodeURIComponent('/medicines?part=mine');
  if (auth.status === 'in') return <UpgradeCard text={translate('tiers.limitedMedicines')} />;
  return (
    <EmptyState icon={Pill} title={translate('library.outTitle')} lead={translate('library.outLead')} primary={{ label: translate('library.signUp'), onClick: () => navigate(`/register?next=${here}`) }} secondary={{ label: translate('auth.signIn'), onClick: () => navigate(`/login?next=${here}`) }} />
  );
}

export function Mine() {
  const { translate } = useI18n();
  const auth = useAuth();
  const mayKeep = useMayKeep();
  const { people, failed } = usePeople();
  const [chosen, setChosen] = useState<number | null>(null);
  if (auth.status === 'out' || (auth.status === 'in' && !mayKeep)) return <Invitation />;
  if (failed && !people) return <ErrorBox />;
  if (!people) return <Bones name="medicines" className="grid gap-5"><PaneShape className="min-h-64" rows={4} /></Bones>;
  const person = people.find((one) => one.id === chosen) ?? people[0];
  if (!person) return <EmptyState icon={Pill} title={translate('library.outTitle')} lead={translate('library.outLead')} primary={{ label: translate('dash.finishButton'), onClick: () => navigate('/welcome') }} />;
  return (
    <div className="grid gap-5">
      {people.length > 1 && (
        <div role="group" aria-label={translate('library.whose')} className="flex flex-wrap gap-2">
          {people.map((one) => <FilterChip key={one.id} on={one.id === person.id} onClick={() => setChosen(one.id)} label={one.name} />)}
        </div>
      )}
      <MedicineDay key={person.id} profile={person.id} preset={asked('medicine')} />
    </div>
  );
}
