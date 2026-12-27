// Admin: the settings the phone app reads when it starts, and what it and the website counted in the last 30 days. The app can only be made stricter here:
// no setting names a server or opens its debug tools.
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { PassingOn } from '@/components/admin/PassingOn';
import { PhoneAppCounts } from '@/components/admin/PhoneAppCounts';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Smartphone } from '@/components/icons/page';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { RowsShape } from '@/components/kit/shapes';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Segmented } from '@/components/ui/segmented';
import { Switch } from '@/components/ui/switch';
import { ApiError, send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { AppAdmin, AppSettings } from '@/lib/types';

const PATH = '/api/v1/admin/app';
type Wrong = Record<string, string>;

function Line({ name, label, value, wrong, onChange, number }: { name: string; label: string; value: string | number; wrong: Wrong; onChange: (value: string) => void; number?: boolean }) {
  const id = `app-${name}`;
  const why = wrong[name];
  return (
    <div className="grid content-start gap-1.5">
      <Label htmlFor={id}>{label}</Label>
      <Input id={id} type={number ? 'number' : 'text'} inputMode={number ? 'numeric' : undefined} value={value} aria-invalid={Boolean(why)} aria-describedby={why ? `${id}-why` : undefined} onChange={(event) => onChange(event.target.value)} />
      {why && <p id={`${id}-why`} role="alert" className="text-footnote text-avoid-ink">{why}</p>}
    </div>
  );
}

function Turn({ name, label, checked, onChange }: { name: string; label: string; checked: boolean; onChange: (on: boolean) => void }) {
  return (
    <div className="flex min-h-11 items-center justify-between gap-4 sm:max-w-md">
      <Label htmlFor={`app-${name}`}>{label}</Label>
      <Switch id={`app-${name}`} checked={checked} onCheckedChange={onChange} />
    </div>
  );
}

function Part({ title, lead, children }: { title: string; lead: string; children: ReactNode }) {
  return (
    <div className="grid gap-4 border-t pt-6 first:border-t-0 first:pt-0 lg:grid-cols-[minmax(0,15rem)_minmax(0,1fr)] lg:gap-8">
      <div>
        <h3 className="text-headline">{title}</h3>
        <p className="mt-1 text-footnote text-muted-foreground">{lead}</p>
      </div>
      <div className="grid gap-4">{children}</div>
    </div>
  );
}

type FormPart = { draft: AppSettings; wrong: Wrong; change: (part: Partial<AppSettings>) => void };

function Reach({ draft, wrong, change }: FormPart) {
  const { translate } = useI18n();
  const link = (key: keyof AppSettings['links']) => (value: string) => change({ links: { ...draft.links, [key]: value.trim() || null } });
  return (
    <>
      <Part title={translate('admin.phoneApp.versions')} lead={translate('admin.phoneApp.versionsLead')}>
        <div className="grid gap-4 sm:grid-cols-2">
          <Line name="min_version" label={translate('admin.phoneApp.minVersion')} value={draft.min_version} wrong={wrong} onChange={(value) => change({ min_version: value.trim() })} />
          <Line name="latest_version" label={translate('admin.phoneApp.latestVersion')} value={draft.latest_version} wrong={wrong} onChange={(value) => change({ latest_version: value.trim() })} />
        </div>
      </Part>
      <Part title={translate('admin.phoneApp.links')} lead={translate('admin.phoneApp.linksLead')}>
        {(['app_store', 'play_store', 'privacy'] as const).map((key) => <Line key={key} name={key} label={translate(`admin.phoneApp.${key}`)} value={draft.links[key] ?? ''} wrong={wrong} onChange={link(key)} />)}
      </Part>
      <Part title={translate('admin.phoneApp.notice')} lead={translate('admin.phoneApp.noticeLead')}>
        <Line name="notice_en" label={translate('admin.phoneApp.noticeEn')} value={draft.notice_en} wrong={wrong} onChange={(value) => change({ notice_en: value })} />
        <Line name="notice_bn" label={translate('admin.phoneApp.noticeBn')} value={draft.notice_bn} wrong={wrong} onChange={(value) => change({ notice_bn: value })} />
      </Part>
    </>
  );
}

function Behaviour({ draft, wrong, change }: FormPart) {
  const { translate } = useI18n();
  const { features, counting, security } = draft;
  const whole = (value: string) => Math.trunc(Number(value)) || 0;
  return (
    <>
      <Part title={translate('admin.phoneApp.features')} lead={translate('admin.phoneApp.featuresLead')}>
        <div>
          {(['fasting_reminders', 'graphs', 'treat_day'] as const).map((key) => <Turn key={key} name={key} label={translate(`admin.phoneApp.${key}`)} checked={features[key]} onChange={(on) => change({ features: { ...features, [key]: on } })} />)}
        </div>
        <div className="sm:max-w-60">
          <Line number name="request_timeout_ms" label={translate('admin.phoneApp.timeout')} value={draft.request_timeout_ms} wrong={wrong} onChange={(value) => change({ request_timeout_ms: whole(value) })} />
        </div>
      </Part>
      <Part title={translate('admin.phoneApp.security')} lead={translate('admin.phoneApp.securityLead')}>
        <div className="sm:max-w-60">
          <Line number name="lock_after_minutes" label={translate('admin.phoneApp.lockAfter')} value={security.lock_after_minutes} wrong={wrong} onChange={(value) => change({ security: { ...security, lock_after_minutes: whole(value) } })} />
        </div>
        <div className="grid gap-1.5">
          <p className="text-[13px] font-medium leading-none">{translate('admin.phoneApp.rooted')}</p>
          <Segmented className="w-fit max-w-full" label={translate('admin.phoneApp.rooted')} value={security.rooted} onChange={(rooted) => change({ security: { ...security, rooted } })} options={(['nothing', 'warn', 'no_personal_data'] as const).map((value) => ({ value, label: translate(`admin.phoneApp.rootedIs.${value}`) }))} />
        </div>
      </Part>
      <Part title={translate('admin.phoneApp.counting')} lead={translate('admin.phoneApp.countingLead')}>
        <div>
          <Turn name="counting" label={translate('admin.phoneApp.countingOn')} checked={counting.is_on} onChange={(is_on) => change({ counting: { ...counting, is_on } })} />
          <Turn name="screens" label={translate('admin.phoneApp.countScreens')} checked={counting.screens} onChange={(screens) => change({ counting: { ...counting, screens } })} />
        </div>
        <div className="grid items-end gap-4 sm:grid-cols-3">
          {(['batch', 'every_seconds', 'keep'] as const).map((key) => <Line key={key} number name={key} label={translate(`admin.phoneApp.${key}`)} value={counting[key]} wrong={wrong} onChange={(value) => change({ counting: { ...counting, [key]: whole(value) } })} />)}
        </div>
      </Part>
    </>
  );
}

function SettingsForm({ admin, settings, onSaved }: { admin: Admin; settings: AppSettings; onSaved: () => void }) {
  const { translate } = useI18n();
  const [draft, setDraft] = useState(settings);
  const [wrong, setWrong] = useState<Wrong>({});
  const [busy, setBusy] = useState(false);
  const form = useRef<HTMLFormElement>(null);
  useEffect(() => {
    form.current?.querySelector<HTMLInputElement>('[aria-invalid="true"]')?.focus();
  }, [wrong]);
  const change = (part: Partial<AppSettings>) => setDraft((held) => ({ ...held, ...part }));
  const save = async () => {
    setBusy(true);
    setWrong({});
    try {
      await send(PATH, 'PUT', draft, admin.token);
      toast(translate('admin.saved'));
      onSaved();
    } catch (failure) {
      // a wrong value is told beside its field, and the page goes to the first of them
      if (failure instanceof ApiError && Object.keys(failure.fields).length > 0) setWrong(failure.fields);
      else toast(refusalText(failure), 'bad');
    } finally {
      setBusy(false);
    }
  };
  return (
    <form ref={form} className="grid gap-6" noValidate onSubmit={(event) => { event.preventDefault(); void save(); }}>
      <Reach draft={draft} wrong={wrong} change={change} />
      <Behaviour draft={draft} wrong={wrong} change={change} />
      <Button type="submit" className="w-fit" state={busy ? 'busy' : 'idle'} disabled={JSON.stringify(draft) === JSON.stringify(settings)}>{translate('admin.save')}</Button>
    </form>
  );
}

export function PhoneApp({ admin }: { admin: Admin }) {
  const { translate } = useI18n();
  const { data, error, reload } = useGet<AppAdmin>(PATH, admin.token);
  return (
    <>
      <section className="surface grid gap-6 rounded-2xl p-5 sm:p-6">
        <SectionTitle icon={Smartphone} title={translate('admin.phoneApp.title')} lead={translate('admin.phoneApp.lead')} accent="aubergine" className="mb-0" />
        {error && <ErrorBox message={error} onRetry={reload} />}
        {!error && !data && <RowsShape rows={6} className="min-h-80" />}
        {data && <SettingsForm key={JSON.stringify(data.settings)} admin={admin} settings={data.settings} onSaved={reload} />}
      </section>
      {data && <PhoneAppCounts counts={data.counts} days={data.days} isOn={data.settings.counting.is_on} />}
      {data && <PassingOn admin={admin} state={data.passing_on} />}
    </>
  );
}
