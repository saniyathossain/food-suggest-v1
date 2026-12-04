// The sources tab: a data table of sources (search, sort, per page, CSV) with filter pills for the kind and for the last result, a run
// button and an on/off switch on each row, and edit / delete (delete asks first).
import { useState } from 'react';
import { DataTable, type Column } from '@/components/admin/DataTable';
import { SyncPills } from '@/components/admin/SyncPills';
import { StatusBadge } from '@/components/admin/syncParts';
import { useAgo } from '@/components/admin/SyncVitals';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { toast } from '@/components/kit/toast';
import { Pencil, Play, Trash } from '@/components/icons/page';
import { Button } from '@/components/ui/button';
import { IconButton } from '@/components/ui/icon-button';
import { Switch } from '@/components/ui/switch';
import { send } from '@/lib/api';
import { confirmDialog } from '@/lib/confirm';
import { useI18n } from '@/lib/i18n';
import type { SyncKind, SyncPlatform, SyncRun, SyncSource } from '@/lib/types';

const hostOf = (url: string): string => {
  try {
    return new URL(url).host;
  } catch {
    return url;
  }
};
const KINDS: SyncKind[] = ['medicines', 'foods', 'conditions', 'allergies', 'custom'];

type Props = { admin: Admin; sources: SyncSource[]; platforms: SyncPlatform[]; result: string; onResult: (value: string) => void; onEdit: (source: SyncSource) => void; onChanged: () => void };

export function SyncSourcesTable({ admin, sources, platforms, result, onResult, onEdit, onChanged }: Props) {
  const { t, num } = useI18n();
  const copy = t.admin.syncSources;
  const ago = useAgo();
  const [kind, setKind] = useState('');
  const [running, setRunning] = useState<string | null>(null);
  const matches = (item: SyncSource, wantedKind: string, wantedResult: string) => (!wantedKind || item.kind === wantedKind) && (!wantedResult || (wantedResult === 'never' ? item.last_status === null : item.last_status === wantedResult));
  const rows = sources.filter((item) => matches(item, kind, result));
  const run = async (item: SyncSource) => {
    setRunning(item.slug);
    try {
      const done = await send<SyncRun>(`/api/v1/admin/sync-sources/${item.slug}/run`, 'POST', undefined, admin.token);
      toast(copy.ran.replace('{status}', copy.status[done.status]).replace('{n}', num(done.attempts)), done.status === 'ok' ? 'ok' : 'bad');
    } catch (error) {
      toast(refusalText(error), 'bad');
    }
    setRunning(null);
    onChanged();
  };
  const toggle = async (item: SyncSource, active: boolean) => {
    try {
      await send(`/api/v1/admin/sync-sources/${item.slug}`, 'PATCH', { active }, admin.token);
      onChanged();
    } catch (error) {
      toast(refusalText(error), 'bad');
    }
  };
  const remove = async (item: SyncSource) => {
    if (!(await confirmDialog({ title: copy.deleteTitle, body: copy.deleteBody.replace('{name}', item.name), tone: 'danger' }))) return;
    try {
      await send(`/api/v1/admin/sync-sources/${item.slug}`, 'DELETE', undefined, admin.token);
      toast(t.admin.saved);
      onChanged();
    } catch (error) {
      toast(refusalText(error), 'bad');
    }
  };
  const platformName = (item: SyncSource) => platforms.find((entry) => entry.slug === item.platform)?.name ?? '';
  const columns: Column<SyncSource>[] = [
    { key: 'name', label: copy.name, sort: (first, second) => first.name.localeCompare(second.name), text: (item) => item.name, cell: (item) => <span className="grid min-w-[9rem] max-w-[16rem]"><strong className="truncate">{item.name}</strong><span className="truncate text-caption text-muted-foreground" title={item.base_url}>{platformName(item) || hostOf(item.base_url)}</span></span> },
    { key: 'kind', label: copy.filterKind, hideBelow: 'sm', sort: (first, second) => first.kind.localeCompare(second.kind), text: (item) => item.kind, cell: (item) => <span className="rounded-full bg-muted px-2.5 py-0.5 text-caption font-semibold">{copy.kinds[item.kind]}</span> },
    { key: 'schedule', label: copy.schedule, hideBelow: 'md', sort: (first, second) => (first.schedule_hours ?? 1e9) - (second.schedule_hours ?? 1e9), text: (item) => (item.schedule_hours ? String(item.schedule_hours) : ''), cell: (item) => <span className="text-footnote">{item.schedule_hours ? copy.scheduleOf.replace('{n}', num(item.schedule_hours)) : copy.manual}</span> },
    { key: 'last', label: copy.lastRun, sort: (first, second) => Number(first.last_run_at ?? 0) - Number(second.last_run_at ?? 0), text: (item) => `${item.last_status ?? ''} ${item.last_run_at ?? ''}`, cell: (item) => <span className="grid gap-1"><StatusBadge status={item.last_status} /><span className="whitespace-nowrap text-caption text-muted-foreground">{ago(item.last_run_at)}</span></span> },
    { key: 'active', label: copy.active, align: 'end', sort: (first, second) => Number(first.active) - Number(second.active), text: (item) => (item.active ? 'on' : 'off'), cell: (item) => <Switch checked={item.active} onCheckedChange={(on) => void toggle(item, on)} aria-label={`${item.name}: ${copy.active}`} /> },
    {
      key: 'actions',
      label: '',
      align: 'end',
      cell: (item) => (
        <span className="inline-flex items-center gap-1">
          <Button variant="outline" size="sm" icon={Play} state={running === item.slug ? 'busy' : 'idle'} disabled={running !== null || !item.can_save || item.needs_test} title={item.needs_test ? copy.needsTest.replace('{method}', item.method.toUpperCase()) : undefined} onClick={() => void run(item)}>{running === item.slug ? copy.running : copy.run}</Button>
          <IconButton icon={Pencil} label={copy.edit} onClick={() => onEdit(item)} />
          <IconButton icon={Trash} label={t.admin.delete} tone="danger" onClick={() => void remove(item)} />
        </span>
      ),
    },
  ];
  const kindPills = [{ value: '', label: copy.all, count: sources.filter((item) => matches(item, '', result)).length }, ...KINDS.map((value) => ({ value, label: copy.kinds[value], count: sources.filter((item) => matches(item, value, result)).length }))];
  const resultPills = [{ value: '', label: copy.all }, ...(['ok', 'failed', 'running'] as const).map((value) => ({ value, label: copy.status[value], count: sources.filter((item) => matches(item, kind, value)).length })), { value: 'never', label: copy.never, count: sources.filter((item) => matches(item, kind, 'never')).length }];
  return (
    <div className="sw-card">
      <DataTable
        label={copy.title}
        rows={rows}
        columns={columns}
        rowKey={(item) => item.slug}
        searchText={(item) => `${item.name} ${item.slug} ${item.base_url} ${platformName(item)}`.toLowerCase()}
        initialSort={{ key: 'name', dir: 'asc' }}
        exportName="sync-sources"
        empty={<p className="text-center text-subhead text-muted-foreground">{copy.noSources}</p>}
        filters={
          <div className="grid gap-2">
            <SyncPills pills={kindPills} value={kind} onChange={setKind} label={copy.kindFilter} />
            <SyncPills pills={resultPills} value={result} onChange={onResult} label={copy.statusFilter} />
          </div>
        }
      />
    </div>
  );
}
