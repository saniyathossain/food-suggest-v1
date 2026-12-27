// Admin: the fasting season. The real first day once the moon is seen (the times are kept by date, so they follow by themselves),
// the days that still lack times, and the official table as CSV: checked first, and saved whole or not at all.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { FastKinds } from '@/components/admin/FastKinds';
import { MoonMonths } from '@/components/admin/MoonMonths';
import { Issues } from '@/components/admin/RulesIO';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { CalendarClock, Upload } from '@/components/icons/page';
import { DatePicker } from '@/components/kit/datepicker';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { SourceLink } from '@/components/mode/SourceLink';
import { Button } from '@/components/ui/button';
import { Textarea } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { Segmented } from '@/components/ui/segmented';
import { send } from '@/lib/api';
import { dayWords } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import type { FastSeasonAdmin, FastTimesImportResult, SeasonStatus } from '@/lib/types';

function SeasonForm({ admin, season, onSaved }: { admin: Admin; season: FastSeasonAdmin; onSaved: () => void }) {
  const { translate, lang, num } = useI18n();
  const [firstDay, setFirstDay] = useState(season.first_day);
  const [status, setStatus] = useState<SeasonStatus>(season.status);
  const [busy, setBusy] = useState(false);
  const changed = firstDay !== season.first_day || status !== season.status;
  const save = async () => {
    setBusy(true);
    try {
      await send(`/api/v1/admin/fasting/seasons/${season.id}`, 'PATCH', { first_day: firstDay, status }, admin.token);
      toast(translate('admin.saved'));
      onSaved();
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    } finally {
      setBusy(false);
    }
  };
  return (
    <div className="grid gap-4">
      <p className="flex flex-wrap items-baseline gap-x-3 text-subhead">
        <strong>{lang === 'bn' ? season.mode_bn : season.mode_en} {num(season.hijri_year)}, {season.country === 'BD' ? translate('admin.times.moons.BD') : translate('admin.times.moons.SA')}</strong>
        <span className="text-muted-foreground">{dayWords(season.first_day, lang)} – {dayWords(season.last_day, lang)}</span>
        <SourceLink source={season.source} />
      </p>
      <p className={season.missing_days.length > 0 ? 'text-subhead text-limit-ink' : 'text-subhead text-muted-foreground'}>
        {season.missing_days.length > 0
          ? translate('admin.fasts.missing', { days: season.missing_days.map((day) => dayWords(day, lang)).join('; ') })
          : season.districts === 0 ? translate('admin.times.workedOut') : translate('admin.fasts.complete', { n: num(season.districts) })}
      </p>
      <div className="grid items-end gap-4 sm:grid-cols-[minmax(0,18rem)_auto_auto] sm:justify-start">
        <div className="grid gap-1.5">
          <Label htmlFor={`first-day-${season.id}`}>{translate('admin.fasts.firstDay')}</Label>
          <DatePicker id={`first-day-${season.id}`} label={translate('admin.fasts.firstDay')} value={firstDay} onChange={setFirstDay} />
        </div>
        <Segmented label={translate('admin.modeStatus')} value={status} onChange={(value) => setStatus(value as SeasonStatus)} options={(['expected', 'confirmed'] as SeasonStatus[]).map((value) => ({ value, label: translate(`admin.fasts.status.${value}`) }))} />
        <Button className="w-fit" state={busy ? 'busy' : 'idle'} disabled={!changed} onClick={() => void save()}>{translate('admin.save')}</Button>
      </div>
    </div>
  );
}

function TimesImport({ admin, onSaved }: { admin: Admin; onSaved: () => void }) {
  const { translate, num } = useI18n();
  const [data, setData] = useState('');
  const [dry, setDry] = useState(true);
  const [busy, setBusy] = useState(false);
  const [report, setReport] = useState<FastTimesImportResult | null>(null);
  const run = async () => {
    setBusy(true);
    setReport(null);
    try {
      const result = await send<FastTimesImportResult>('/api/v1/admin/fasting/times/import', 'POST', { data, dry_run: dry }, admin.token);
      setReport(result);
      if (result.saved) {
        toast(translate('admin.saved'));
        onSaved();
      }
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    } finally {
      setBusy(false);
    }
  };
  const verdict = report && (report.saved ? translate('admin.fasts.savedAll') : report.problems > 0 ? translate('admin.fasts.refused', { n: num(report.problems) }) : translate('admin.fasts.canSave'));
  return (
    <section className="surface grid gap-4 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Upload} title={translate('admin.fasts.importTitle')} lead={translate('admin.fasts.importLead')} accent="mango" className="mb-0" />
      <div className="grid gap-1.5">
        <Label htmlFor="fast-times-data">{translate('admin.ops.paste')}</Label>
        <Textarea id="fast-times-data" rows={6} value={data} onChange={(event) => setData(event.target.value)} placeholder="district,day,sehri_ends,fajr,iftar" className="font-mono text-footnote" />
      </div>
      <label className="flex items-center gap-2 text-subhead">
        <input type="checkbox" checked={dry} onChange={(event) => setDry(event.target.checked)} /> {translate('admin.ops.dryRun')}
      </label>
      <Button className="w-fit" state={busy ? 'busy' : 'idle'} disabled={!data.trim()} onClick={() => void run()}>{translate('admin.ops.runImport')}</Button>
      {report && (
        <div role="status" className="grid gap-2 text-subhead">
          <p className="font-semibold">{verdict}</p>
          <p>{translate('admin.fasts.report', { rows: num(report.rows), districts: num(report.districts), days: num(report.days), added: num(report.added), changed: num(report.changed) })}</p>
          <Issues items={report.rejected} />
        </div>
      )}
    </section>
  );
}

export function FastSeasons({ admin }: { admin: Admin }) {
  const { translate } = useI18n();
  const { data, error, reload } = useGet<FastSeasonAdmin[]>('/api/v1/admin/fasting', admin.token);
  return (
    <>
      <section className="surface grid gap-5 rounded-2xl p-5 sm:p-6">
        <SectionTitle icon={CalendarClock} title={translate('admin.fasts.title')} lead={translate('admin.fasts.lead')} accent="aubergine" className="mb-0" />
        {error && <ErrorBox message={error} onRetry={reload} />}
        {!data && !error && <RowsShape rows={2} className="min-h-28" />}
        {data?.map((season) => <SeasonForm key={`${season.id}-${season.first_day}-${season.status}`} admin={admin} season={season} onSaved={reload} />)}
      </section>
      <MoonMonths admin={admin} onSaved={reload} />
      <TimesImport admin={admin} onSaved={reload} />
      <FastKinds admin={admin} />
    </>
  );
}
