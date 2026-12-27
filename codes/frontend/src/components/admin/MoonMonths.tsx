// Admin: the real first day of a lunar month once its moon is seen. The server moves the expected months beside it and Ramadan's season,
// and refuses a day that would break a confirmed month.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Moon } from '@/components/icons';
import { DatePicker } from '@/components/kit/datepicker';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { Label } from '@/components/ui/label';
import { Segmented } from '@/components/ui/segmented';
import { Select } from '@/components/ui/select';
import { send } from '@/lib/api';
import { dayWords, todayIn } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import type { HijriMonth, SeasonStatus } from '@/lib/types';

const PATH = '/api/v1/admin/fasting/months';
const STATUSES: SeasonStatus[] = ['expected', 'confirmed'];

function MonthForm({ admin, month, onSaved }: { admin: Admin; month: HijriMonth; onSaved: () => void }) {
  const { translate } = useI18n();
  const [firstDay, setFirstDay] = useState(month.first_day);
  const [status, setStatus] = useState<SeasonStatus>(month.status);
  const [busy, setBusy] = useState(false);
  const save = async () => {
    setBusy(true);
    try {
      await send(`${PATH}/${month.id}`, 'PATCH', { first_day: firstDay, status }, admin.token);
      toast(translate('admin.saved'));
      onSaved();
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    } finally {
      setBusy(false);
    }
  };
  return (
    <>
      <div className="grid gap-1.5">
        <Label htmlFor="moon-first-day">{translate('admin.fastYear.firstDay')}</Label>
        <DatePicker id="moon-first-day" label={translate('admin.fastYear.firstDay')} value={firstDay} onChange={setFirstDay} />
      </div>
      <Segmented label={translate('admin.modeStatus')} value={status} onChange={setStatus} options={STATUSES.map((value) => ({ value, label: translate(`admin.fasts.status.${value}`) }))} />
      <Button className="w-fit" state={busy ? 'busy' : 'idle'} disabled={firstDay === month.first_day && status === month.status} onClick={() => void save()}>{translate('admin.save')}</Button>
    </>
  );
}

export function MoonMonths({ admin, onSaved }: { admin: Admin; onSaved: () => void }) {
  const { translate, words, lang, num } = useI18n();
  const { data, error, reload } = useGet<HijriMonth[]>(PATH, admin.token);
  const [moon, setMoon] = useState('BD');
  const [chosen, setChosen] = useState('');
  const today = todayIn();
  // the month whose moon is looked for next stands there first
  const months = data?.filter((row) => row.country === moon) ?? [];
  const month = months.find((row) => String(row.id) === chosen) ?? months.find((row) => row.first_day >= today) ?? months[0];
  const nameOf = (row: HijriMonth) => `${words.fastYear.months[row.month - 1] ?? ''} ${num(row.year)}`;
  return (
    <section className="surface grid gap-5 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Moon} title={translate('admin.fastYear.moonTitle')} lead={translate('admin.fastYear.moonLead')} accent="aubergine" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!data && !error && <RowsShape rows={1} className="min-h-20" />}
      <Segmented className="w-fit" label={translate('admin.times.moon')} value={moon} onChange={setMoon} options={[{ value: 'BD', label: translate('admin.times.moons.BD') }, { value: 'SA', label: translate('admin.times.moons.SA') }]} />
      {data && month && (
        <div className="grid items-end gap-4 lg:grid-cols-[minmax(0,20rem)_minmax(0,16rem)_auto_auto] lg:justify-start">
          <div className="grid gap-1.5">
            <Label htmlFor="moon-month">{translate('admin.fastYear.month')}</Label>
            <Select id="moon-month" aria-label={translate('admin.fastYear.month')} value={String(month.id)} onChange={(event) => setChosen(event.target.value)} as="menu" searchable>
              {months.map((row) => (
                <option key={row.id} value={String(row.id)}>{`${nameOf(row)}: ${dayWords(row.first_day, lang)}, ${translate(`admin.fasts.status.${row.status}`)}`}</option>
              ))}
            </Select>
          </div>
          <MonthForm
            key={`${month.id}-${month.first_day}-${month.status}`}
            admin={admin}
            month={month}
            onSaved={() => {
              setChosen(String(month.id));
              reload();
              onSaved();
            }}
          />
        </div>
      )}
    </section>
  );
}
