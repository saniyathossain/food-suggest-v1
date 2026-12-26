// The strip of figures above the sync page (the reference's vitals): how many sources there are and how many are on, when the last run was
// and how it ended, how many sources failed their last run (a press shows exactly those), and how many run on a schedule. All of it is read
// from the sources the page already loaded.
import { StatusBadge } from '@/components/admin/syncParts';
import { useI18n } from '@/lib/i18n';
import type { SyncSource } from '@/lib/types';

/** "12 min ago", "3 h ago", "2 days ago" in the reader's language. */
export function useAgo(): (seconds: number | null | undefined) => string {
  const { lang, translate } = useI18n();
  return (seconds) => {
    if (!seconds) return '—';
    const apart = Math.round(Number(seconds) - Date.now() / 1000);
    const format = new Intl.RelativeTimeFormat(lang === 'bn' ? 'bn-BD' : 'en-GB', { numeric: 'auto', style: 'short' });
    const minutes = Math.round(apart / 60);
    if (Math.abs(minutes) < 1) return translate('admin.syncSources.justNow');
    if (Math.abs(minutes) < 60) return format.format(minutes, 'minute');
    const hours = Math.round(minutes / 60);
    return Math.abs(hours) < 48 ? format.format(hours, 'hour') : format.format(Math.round(hours / 24), 'day');
  };
}

type Props = { sources: SyncSource[]; onFailing: () => void };

export function SyncVitals({ sources, onFailing }: Props) {
  const { translate, num } = useI18n();
  const ago = useAgo();
  const last = sources.reduce<SyncSource | null>((found, item) => ((item.last_run_at ?? 0) > (found?.last_run_at ?? 0) ? item : found), null);
  const failing = sources.filter((item) => item.last_status === 'failed').length;
  const scheduled = sources.filter((item) => item.active && item.schedule_hours !== null).length;
  const active = sources.filter((item) => item.active).length;
  return (
    <dl className="sw-vitals" aria-label={translate('admin.syncSources.title')}>
      <div className="sw-vital">
        <dt>{translate('admin.syncSources.vitals.sources')}</dt>
        <dd>{num(sources.length)}<small>{translate('admin.syncSources.vitals.active', { n: num(active) })}</small></dd>
      </div>
      <div className="sw-vital">
        <dt>{translate('admin.syncSources.vitals.lastRun')}</dt>
        <dd className="!text-[1.5rem]">{last?.last_run_at ? ago(last.last_run_at) : translate('admin.syncSources.never')}{last && <small className="!text-[0.875rem]"><StatusBadge status={last.last_status} /></small>}</dd>
      </div>
      <div className="sw-vital">
        <dt>{translate('admin.syncSources.vitals.failing')}</dt>
        <dd>
          {failing > 0 ? (
            <button type="button" className="sw-vital-press press [color:light-dark(#b91c1c,#fca5a5)]" onClick={onFailing} aria-label={`${translate('admin.syncSources.vitals.failing')}: ${num(failing)}. ${translate('admin.syncSources.vitals.filterFailing')}`}>{num(failing)}</button>
          ) : (
            translate('admin.syncSources.vitals.none')
          )}
        </dd>
      </div>
      <div className="sw-vital">
        <dt>{translate('admin.syncSources.vitals.scheduled')}</dt>
        <dd>{num(scheduled)}</dd>
      </div>
    </dl>
  );
}
