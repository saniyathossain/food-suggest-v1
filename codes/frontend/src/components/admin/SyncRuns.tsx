// Super admin: the history of external sync runs as a timeline, newest first. One rail, a node per run (lime = finished, dark = failed,
// pulsing = running), the run beside it: when, by hand or schedule, and chips for how many tries it took and what it saved. Days are
// headings on the rail. Filter by result and source, search the source or the error; "Show more" adds the next page from the server.
import { Fragment, useEffect, useRef, useState } from 'react';
import { SyncPills } from '@/components/admin/SyncPills';
import { useWhen } from '@/components/admin/syncParts';
import { type Admin } from '@/components/admin/useAdmin';
import { CircleAlert, Check, Database, Minus, Pencil, Plus, Repeat } from '@/components/icons/page';
import { Loader, Search } from '@/components/icons';
import { Button } from '@/components/ui/button';
import { Select } from '@/components/ui/select';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { Page, SyncRun, SyncSource, SyncStatus } from '@/lib/types';

const PER_PAGE = 25;
const NODE = { ok: Check, failed: CircleAlert, running: Loader } as const;

function Chip({ icon: Glyph, label, count, tone }: { icon: typeof Check; label: string; count: string; tone?: 'retry' | 'zero' | undefined }) {
  return (
    <span className="sw-chip" data-tone={tone}>
      <span className="sw-chip-icon"><Glyph size={14} /></span>
      {label} <b>×{count}</b>
    </span>
  );
}

function RunItem({ run }: { run: SyncRun }) {
  const { translate, num, lang } = useI18n();
  const Node = NODE[run.status];
  const time = new Date(Number(run.started_at) * 1000).toLocaleTimeString(lang === 'bn' ? 'bn-BD' : 'en-GB', { hour: '2-digit', minute: '2-digit' });
  const retried = run.attempts > 1;
  return (
    <li className="sw-run">
      <span className="sw-node" data-state={run.status}><Node size={18} /></span>
      <article className="sw-run-card" data-state={run.status}>
        <header className="flex flex-wrap items-baseline justify-between gap-x-4 gap-y-1">
          <strong className="min-w-0 truncate text-headline">{run.source_name}</strong>
          <span className="text-footnote text-muted-foreground">{time} · {translate(`admin.syncSources.by.${run.started_by === 'schedule' ? 'schedule' : 'manual'}`)} · {translate(`admin.syncSources.status.${run.status}`)}</span>
        </header>
        <div className="flex flex-wrap gap-2">
          {run.attempts > 0 && <Chip icon={Repeat} label={retried ? translate('admin.syncSources.retried') : translate('admin.syncSources.attempts')} count={num(retried ? run.attempts - 1 : run.attempts)} tone={retried ? 'retry' : undefined} />}
          {run.status === 'ok' && (
            <>
              <Chip icon={Database} label={translate('admin.syncSources.seen')} count={num(run.rows_seen)} />
              <Chip icon={Plus} label={translate('admin.syncSources.created')} count={num(run.rows_created)} tone={run.rows_created === 0 ? 'zero' : undefined} />
              <Chip icon={Pencil} label={translate('admin.syncSources.updated')} count={num(run.rows_updated)} tone={run.rows_updated === 0 ? 'zero' : undefined} />
              <Chip icon={Minus} label={translate('admin.syncSources.skipped')} count={num(run.rows_skipped)} tone={run.rows_skipped === 0 ? 'zero' : undefined} />
            </>
          )}
        </div>
        {run.error && <p className="break-words text-subhead [color:light-dark(#991b1b,#fca5a5)]">{run.error}</p>}
      </article>
    </li>
  );
}

type Props = { admin: Admin; sources: SyncSource[]; refresh: number; status: string; onStatus: (value: string) => void };

export function SyncRuns({ admin, sources, refresh, status, onStatus }: Props) {
  const { translate, num, lang } = useI18n();
  const when = useWhen();
  const [source, setSource] = useState('');
  const [query, setQuery] = useState('');
  const [items, setItems] = useState<SyncRun[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(0);
  const [loading, setLoading] = useState(false);
  const ticket = useRef(0);
  const fetchPage = (next: number) => {
    const mine = ++ticket.current;
    setLoading(true);
    const params = new URLSearchParams({ page: String(next), per_page: String(PER_PAGE), ...(source ? { source } : {}), ...(status ? { status } : {}), ...(query.trim() ? { q: query.trim() } : {}) });
    void send<Page<SyncRun>>(`/api/v1/admin/sync-runs?${params}`, 'GET', undefined, admin.token)
      .then((answer) => {
        if (mine !== ticket.current) return;
        setItems((now) => (next === 0 ? answer.items : [...now, ...answer.items]));
        setTotal(Number(answer.total));
        setPage(next);
      })
      .catch(() => undefined)
      .finally(() => mine === ticket.current && setLoading(false));
  };
  useEffect(() => {
    const timer = window.setTimeout(() => fetchPage(0), 200);
    return () => window.clearTimeout(timer);
  }, [source, status, query, refresh]); // eslint-disable-line react-hooks/exhaustive-deps
  const dayOf = (run: SyncRun) => new Date(Number(run.started_at) * 1000).toDateString();
  const label = (run: SyncRun) => {
    const day = new Date(Number(run.started_at) * 1000);
    const apart = Math.round((new Date(new Date().toDateString()).getTime() - new Date(day.toDateString()).getTime()) / 86_400_000);
    if (apart === 0) return translate('admin.syncSources.today');
    if (apart === 1) return translate('admin.syncSources.yesterday');
    return day.toLocaleDateString(lang === 'bn' ? 'bn-BD' : 'en-GB', { day: 'numeric', month: 'short', year: day.getFullYear() === new Date().getFullYear() ? undefined : 'numeric' });
  };
  const pills = [{ value: '', label: translate('admin.syncSources.all') }, ...(['running', 'ok', 'failed'] as SyncStatus[]).map((value) => ({ value, label: translate(`admin.syncSources.status.${value}`) }))];
  return (
    <div className="grid gap-5">
      <div className="flex flex-wrap items-center gap-3">
        <SyncPills pills={pills} value={status} onChange={onStatus} label={translate('admin.syncSources.statusFilter')} />
        <Select value={source} onChange={(event) => setSource(event.target.value)} aria-label={translate('admin.syncSources.source')} className="h-10 min-w-48 rounded-full">
          <option value="">{translate('admin.syncSources.allSources')}</option>
          {sources.map((item) => <option key={item.slug} value={item.slug}>{item.name}</option>)}
        </Select>
        <label className="field flex h-10 min-w-[12rem] flex-1 items-center gap-2 rounded-full px-4">
          <Search size={16} className="text-muted-foreground" />
          <span className="sr-only">{translate('table.search')}</span>
          <input type="search" value={query} onChange={(event) => setQuery(event.target.value)} placeholder={translate('table.search')} className="min-w-0 flex-1 bg-transparent text-subhead outline-none placeholder:text-faint-foreground" />
        </label>
      </div>
      {items.length === 0 && !loading ? (
        <p className="sw-card text-center text-subhead text-muted-foreground">{translate('admin.syncSources.noRuns')}</p>
      ) : (
        <ol className="sw-timeline" aria-busy={loading} aria-label={translate('admin.syncSources.runsTitle')}>
          {items.map((run, at) => (
            <Fragment key={run.id}>
              {(at === 0 || dayOf(items[at - 1] as SyncRun) !== dayOf(run)) && <li className="sw-day" title={when(Number(run.started_at))}>{label(run)}</li>}
              <RunItem run={run} />
            </Fragment>
          ))}
        </ol>
      )}
      <div className="flex flex-wrap items-center justify-between gap-3 text-footnote text-muted-foreground">
        <p aria-live="polite">{translate('admin.syncSources.shownOf', { n: num(items.length), m: num(total) })}</p>
        {items.length < total && <Button variant="outline" size="sm" state={loading ? 'busy' : 'idle'} onClick={() => fetchPage(page + 1)}>{translate('admin.syncSources.showMore')}</Button>}
      </div>
    </div>
  );
}
