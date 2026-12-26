// Super admin: external sync sources. One panel in its own small world (styles/sync.css): a pill tab bar (Sources, Runs, Platforms) with the
// lime "Add source" beside it, the vitals strip, then the tab's content. Sources is the data table with filter pills, Runs is the timeline,
// Platforms lists the presets. The add / edit dialog (SyncForm) is shared by "Add source", a row's edit and a platform's "Use this platform".
import { useEffect, useState } from 'react';
import { SyncPlatforms } from '@/components/admin/SyncPlatforms';
import { SyncForm } from '@/components/admin/SyncForm';
import { SyncRuns } from '@/components/admin/SyncRuns';
import { SyncSourcesTable } from '@/components/admin/SyncSourcesTable';
import { SyncTabs } from '@/components/admin/SyncTabs';
import { SyncVitals } from '@/components/admin/SyncVitals';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { toast } from '@/components/kit/toast';
import { Clock, Globe, Plus, Repeat } from '@/components/icons/page';
import { Button } from '@/components/ui/button';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { usePersisted } from '@/lib/persisted';
import type { SyncPlatform, SyncSetup, SyncSource } from '@/lib/types';

type Tab = 'sources' | 'runs' | 'platforms';
type Editing = { source: SyncSource | 'new'; preset: SyncPlatform | null };

export function SyncSources({ admin }: { admin: Admin }) {
  const { translate } = useI18n();
  const [setup, setSetup] = useState<SyncSetup | null>(null);
  const [tab, setTab] = usePersisted<Tab>('pathya.admin.sync.tab', 'sources');
  const [editing, setEditing] = useState<Editing | null>(null);
  const [result, setResult] = useState('');
  const [runStatus, setRunStatus] = useState('');
  const [refresh, setRefresh] = useState(0);
  const load = () => void send<SyncSetup>('/api/v1/admin/sync-sources', 'GET', undefined, admin.token).then(setSetup).catch((error: unknown) => toast(refusalText(error), 'bad'));
  useEffect(load, []); // eslint-disable-line react-hooks/exhaustive-deps
  const sources = setup?.sources ?? [];
  const platforms = setup?.platforms ?? [];
  const touch = () => { load(); setRefresh((now) => now + 1); };
  const current: Tab = tab === 'runs' || tab === 'platforms' ? tab : 'sources';
  return (
    <div className="sw-scope sw-panel grid gap-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <SyncTabs
          idPrefix="sync"
          label={translate('admin.syncSources.tabsLabel')}
          value={current}
          onChange={(key) => setTab(key as Tab)}
          tabs={[
            { key: 'sources', label: translate('admin.syncSources.tabs.sources'), count: sources.length, icon: <Repeat size={16} /> },
            { key: 'runs', label: translate('admin.syncSources.tabs.runs'), icon: <Clock size={16} /> },
            { key: 'platforms', label: translate('admin.syncSources.tabs.platforms'), count: platforms.length, icon: <Globe size={16} /> },
          ]}
        />
        <Button className="sw-lime" icon={Plus} onClick={() => setEditing({ source: 'new', preset: null })}>{translate('admin.syncSources.add')}</Button>
      </div>
      {setup && !setup.vault_ready && <p role="alert" className="sw-card text-footnote font-semibold [color:light-dark(#991b1b,#fca5a5)]">{translate('admin.syncSources.vaultMissing')}</p>}
      <SyncVitals sources={sources} onFailing={() => { setResult('failed'); setTab('sources'); }} />
      <div role="tabpanel" id={`sync-panel-${current}`} aria-labelledby={`sync-tab-${current}`}>
        {current === 'sources' && <SyncSourcesTable admin={admin} sources={sources} platforms={platforms} result={result} onResult={setResult} onEdit={(source) => setEditing({ source, preset: null })} onChanged={touch} />}
        {current === 'runs' && <SyncRuns admin={admin} sources={sources} refresh={refresh} status={runStatus} onStatus={setRunStatus} />}
        {current === 'platforms' && <SyncPlatforms platforms={platforms} onUse={(preset) => setEditing({ source: 'new', preset })} />}
      </div>
      {editing && <SyncForm key={`${editing.source === 'new' ? 'new' : editing.source.slug}-${editing.preset?.slug ?? ''}`} admin={admin} source={editing.source} preset={editing.preset} platforms={platforms} vaultReady={setup?.vault_ready ?? false} onClose={() => setEditing(null)} onSaved={touch} />}
    </div>
  );
}
