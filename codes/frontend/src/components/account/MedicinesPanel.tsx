// The account's medicines tab: the same day, list and form as on the medicines page.
import { UpgradeCard } from '@/components/account/Upgrade';
import { MedicineDay } from '@/components/medicine/MedicineDay';
import { feature } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import type { Me, Person } from '@/lib/types';

export function MedicinesPanel({ me, person, preset, onChanged }: { me: Me; person: Person; preset?: string; onChanged: () => void }) {
  const { translate } = useI18n();
  if (feature(me, 'medicines') === 0) return <UpgradeCard text={translate('tiers.limitedMedicines')} />;
  return <MedicineDay key={person.id} profile={person.id} preset={preset} onChanged={onChanged} />;
}
