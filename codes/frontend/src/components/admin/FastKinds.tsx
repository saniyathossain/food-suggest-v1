// Admin: the kinds of fast the calendar knows, with search, filters and an editor (components/admin/FastKindEdit.tsx).
import { useState } from 'react';
import { FastKindEdit } from '@/components/admin/FastKindEdit';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { ListChecks, Pencil, Plus } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Segmented } from '@/components/ui/segmented';
import { Switch } from '@/components/ui/switch';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { FastKindAdmin, FastStance } from '@/lib/types';

const PATH = '/api/v1/admin/fast-days';
const STANCES: FastStance[] = ['sunnah', 'forbidden', 'obligatory'];
const EMPTY: FastKindAdmin = { slug: '', kind: 'weekly', weekday: 1, month: null, first: null, last: null, pick: null, stance: 'sunnah', name: { en: '', bn: '' }, reason: { en: '', bn: '' }, source_key: null, active: false, sort: 200, source: null, notes: [] };

/** "Monday", "13–15, every month", "9 Dhul Hijjah". */
export function useFalls(): (row: FastKindAdmin) => string {
  const { t, lang, num } = useI18n();
  return (row) => {
    if (row.kind === 'weekly') return new Date(2023, 0, 1 + (row.weekday ?? 0)).toLocaleDateString(lang === 'bn' ? 'bn-BD' : 'en-GB', { weekday: 'long' });
    const days = row.first === row.last ? num(row.first ?? 0) : `${num(row.first ?? 0)}–${num(row.last ?? 0)}`;
    return row.month === null ? `${days}, ${t.admin.fastYear.everyMonth}` : `${days} ${t.fastYear.months[row.month - 1] ?? ''}`;
  };
}

export function FastKinds({ admin }: { admin: Admin }) {
  const { t, lang, num } = useI18n();
  const words = t.admin.fastYear;
  const { data, error, reload } = useGet<FastKindAdmin[]>(PATH, admin.token);
  const [query, setQuery] = useState('');
  const [stance, setStance] = useState<'all' | FastStance>('all');
  const [editing, setEditing] = useState<FastKindAdmin | null>(null);
  const falls = useFalls();
  const wanted = query.trim().toLowerCase();
  const found = (data ?? []).filter((row) => `${row.slug} ${row.name.en} ${row.name.bn}`.toLowerCase().includes(wanted));
  const shown = found.filter((row) => stance === 'all' || row.stance === stance);
  const turn = async (row: FastKindAdmin, active: boolean) => {
    try {
      await send(`${PATH}/${row.slug}`, 'PUT', { ...row, active }, admin.token);
      toast(t.admin.saved);
    } catch (failure) {
      toast(refusalText(failure));
    }
    reload();
  };
  return (
    <section className="surface grid gap-4 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={ListChecks} title={words.kindsTitle} lead={words.kindsLead} accent="leaf" className="mb-0">
        <Button variant="outline" icon={Plus} onClick={() => setEditing(EMPTY)}>{words.add}</Button>
      </SectionTitle>
      {error && <ErrorBox message={error} onRetry={reload} />}
      <div className="flex flex-wrap gap-3">
        <Input type="search" aria-label={words.search} placeholder={words.search} value={query} onChange={(event) => setQuery(event.target.value)} className="max-w-xs" />
        <Segmented
          label={words.kindsTitle}
          value={stance}
          onChange={setStance}
          options={[{ value: 'all' as const, label: `${t.admin.all} ${num(found.length)}` }, ...STANCES.map((value) => ({ value, label: `${words.stance[value]} ${num(found.filter((row) => row.stance === value).length)}` }))]}
        />
      </div>
      <div className="relative overflow-x-auto">
        <table className="data-table w-full min-w-[620px] text-left text-subhead">
          <thead>
            <tr>
              <th scope="col">{words.name}</th>
              <th scope="col">{words.falls}</th>
              <th scope="col">{t.admin.kind}</th>
              <th scope="col">{words.isShown}</th>
              <th scope="col"><span className="sr-only">{words.editTitle}</span></th>
            </tr>
          </thead>
          <tbody>
            {shown.map((row) => (
              <tr key={row.slug}>
                <td><strong>{row.name[lang]}</strong></td>
                <td>{falls(row)}</td>
                <td>{words.stance[row.stance]}</td>
                <td><Switch checked={row.active} onCheckedChange={(on) => void turn(row, on)} aria-label={`${row.name[lang]}: ${words.isShown}`} /></td>
                <td className="text-end"><Button variant="ghost" icon={Pencil} aria-label={`${words.editTitle}: ${row.name[lang]}`} onClick={() => setEditing(row)} /></td>
              </tr>
            ))}
            {data && shown.length === 0 && <tr><td colSpan={5} className="text-center text-muted-foreground">{words.none}</td></tr>}
          </tbody>
        </table>
      </div>
      {editing && <FastKindEdit key={editing.slug} admin={admin} row={editing} path={PATH} onClose={() => setEditing(null)} onSaved={reload} />}
    </section>
  );
}
