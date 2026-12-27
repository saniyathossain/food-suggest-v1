// Admin: what the website and the phone app counted in the last 30 days. Sums only: no person, no device.
import { useState } from 'react';
import { DataTable, type Column } from '@/components/admin/DataTable';
import { MiniBars, type Bar } from '@/components/admin/MiniBars';
import { ChartLine } from '@/components/icons/page';
import { FilterChip } from '@/components/kit/filterchip';
import { SectionTitle } from '@/components/kit/section';
import { dayWords } from '@/lib/fasting';
import { dayKey } from '@/lib/habits';
import { useI18n } from '@/lib/i18n';
import type { AppCount, AppDay, AppEventKind, AppGrade, AppPlatform, AppScreen } from '@/lib/types';

const PLATFORMS: AppPlatform[] = ['web', 'ios', 'android'];
const DAYS = 30;

function useNames() {
  const { translate } = useI18n();
  return {
    what: (row: AppCount) => translate(`admin.phoneApp.events.${row.name as AppEventKind}`),
    where: (row: AppCount) => (row.screen ? translate(`admin.phoneApp.screens.${row.screen as AppScreen}`) : ''),
    grade: (row: AppCount) => (row.grade ? translate(`admin.phoneApp.grades.${row.grade as AppGrade}`) : ''),
    platform: (row: AppCount) => translate(`admin.phoneApp.platforms.${row.platform as AppPlatform}`),
  };
}

/** Every one of the last days, also those on which nothing was counted. */
const lastDays = (): string[] => Array.from({ length: DAYS }, (_, back) => dayKey(new Date(Date.now() - (DAYS - 1 - back) * 86_400_000)));

function Days({ days }: Readonly<{ days: AppDay[] }>) {
  const { translate, num, lang } = useI18n();
  const byDay = new Map(days.map((day) => [day.day, PLATFORMS.reduce((sum, platform) => sum + Number(day[platform]), 0)]));
  const bars: Bar[] = lastDays().map((key) => ({ key, value: byDay.get(key) ?? 0, words: `${dayWords(key, lang)}: ${num(byDay.get(key) ?? 0)}` }));
  const sumOf = (platform: AppPlatform) => days.reduce((sum, day) => sum + Number(day[platform]), 0);
  return (
    <div className="grid gap-3">
      <h3 className="text-headline">{translate('admin.phoneApp.perDay')}</h3>
      <MiniBars label={translate('admin.phoneApp.perDay')} points={bars} />
      <dl className="flex flex-wrap gap-x-6 gap-y-1 text-subhead">
        {PLATFORMS.map((platform) => (
          <div key={platform} className="flex items-baseline gap-2">
            <dt className="text-muted-foreground">{translate(`admin.phoneApp.platforms.${platform}`)}</dt>
            <dd className="font-semibold tabular-nums">{num(sumOf(platform))}</dd>
          </div>
        ))}
      </dl>
    </div>
  );
}

export function PhoneAppCounts({ counts, days, isOn }: Readonly<{ counts: AppCount[]; days: AppDay[]; isOn: boolean }>) {
  const { translate, num } = useI18n();
  const { what, where, grade, platform } = useNames();
  const [only, setOnly] = useState<AppPlatform | null>(null);
  const words = (key: string, label: string, read: (row: AppCount) => string, hideBelow?: 'sm' | 'md'): Column<AppCount> => ({ key, label, sort: (first, second) => read(first).localeCompare(read(second)), text: read, cell: read, ...(hideBelow ? { hideBelow } : {}) });
  const columns: Column<AppCount>[] = [
    words('what', translate('admin.phoneApp.what'), what),
    words('where', translate('admin.phoneApp.screen'), where),
    words('grade', translate('admin.phoneApp.grade'), grade, 'sm'),
    words('platform', translate('admin.phoneApp.platform'), platform, 'sm'),
    { key: 'hits', label: translate('admin.phoneApp.hits'), align: 'end', sort: (first, second) => Number(first.hits) - Number(second.hits), text: (row) => Number(row.hits), cell: (row) => num(Number(row.hits)) },
  ];
  return (
    <section className="surface grid gap-5 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={ChartLine} title={translate('admin.phoneApp.counts')} lead={translate('admin.phoneApp.countsLead')} accent="aubergine" className="mb-0" />
      {days.length > 0 && <Days days={days} />}
      <DataTable
        label={translate('admin.phoneApp.counts')}
        rows={only ? counts.filter((row) => row.platform === only) : counts}
        columns={columns}
        rowKey={(row) => `${row.name}/${row.screen}/${row.grade}/${row.platform}`}
        searchText={(row) => `${what(row)} ${where(row)} ${grade(row)}`.toLowerCase()}
        filters={<div className="flex flex-wrap gap-2">{PLATFORMS.map((one) => <FilterChip key={one} on={only === one} onClick={() => setOnly(only === one ? null : one)} label={translate(`admin.phoneApp.platforms.${one}`)} count={counts.filter((row) => row.platform === one).length} />)}</div>}
        initialSort={{ key: 'hits', dir: 'desc' }}
        exportName="counts"
        empty={<p className="text-center text-subhead text-muted-foreground">{isOn ? translate('admin.phoneApp.noneYet') : translate('admin.phoneApp.countingOff')}</p>}
      />
    </section>
  );
}
