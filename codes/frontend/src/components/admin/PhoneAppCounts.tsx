// Admin: what the phone app counted in the last 30 days. Sums only: no person, no device.
import { DataTable, type Column } from '@/components/admin/DataTable';
import { ChartLine } from '@/components/icons/page';
import { SectionTitle } from '@/components/kit/section';
import { useI18n } from '@/lib/i18n';
import type { AppCount, AppEventKind, AppScreen } from '@/lib/types';

export function PhoneAppCounts({ counts, isOn }: { counts: AppCount[]; isOn: boolean }) {
  const { translate, num } = useI18n();
  const what = (row: AppCount) => translate(`admin.phoneApp.events.${row.name as AppEventKind}`);
  const where = (row: AppCount) => (row.screen ? translate(`admin.phoneApp.screens.${row.screen as AppScreen}`) : '');
  const columns: Column<AppCount>[] = [
    { key: 'what', label: translate('admin.phoneApp.what'), sort: (first, second) => what(first).localeCompare(what(second)), text: what, cell: what },
    { key: 'where', label: translate('admin.phoneApp.screen'), sort: (first, second) => where(first).localeCompare(where(second)), text: where, cell: where },
    { key: 'hits', label: translate('admin.phoneApp.hits'), align: 'end', sort: (first, second) => Number(first.hits) - Number(second.hits), text: (row) => Number(row.hits), cell: (row) => num(Number(row.hits)) },
  ];
  return (
    <section className="surface grid gap-4 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={ChartLine} title={translate('admin.phoneApp.counts')} lead={translate('admin.phoneApp.countsLead')} accent="aubergine" className="mb-0" />
      <DataTable
        label={translate('admin.phoneApp.counts')}
        rows={counts}
        columns={columns}
        rowKey={(row) => `${row.name}/${row.screen}`}
        searchText={(row) => `${what(row)} ${where(row)}`.toLowerCase()}
        initialSort={{ key: 'hits', dir: 'desc' }}
        exportName="phone-app-counts"
        empty={<p className="text-center text-subhead text-muted-foreground">{isOn ? translate('admin.phoneApp.noneYet') : translate('admin.phoneApp.countingOff')}</p>}
      />
    </section>
  );
}
