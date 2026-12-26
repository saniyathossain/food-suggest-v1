// The district a person fasts in: 64 of them in alphabetical order, with the search box. "Not chosen" stays a choice.
import { Select } from '@/components/ui/select';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { District } from '@/lib/types';

export function DistrictPick({ id, value, onChange, disabled }: { id: string; value: string; onChange: (code: string) => void; disabled?: boolean }) {
  const { t, lang } = useI18n();
  const { data } = useResource<District[]>(endpoints.districts(lang));
  const rows = [...(data ?? [])].sort((left, right) => left.name.localeCompare(right.name, lang));
  return (
    <Select id={id} aria-label={t.fastTimes.district} value={value} onChange={(event) => onChange(event.target.value)} disabled={disabled || !data} as="menu" searchable>
      <option value="">{t.fastTimes.notChosen}</option>
      {rows.map((row) => (
        <option key={row.code} value={row.code}>{row.name}</option>
      ))}
    </Select>
  );
}
