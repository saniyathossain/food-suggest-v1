// Admin: what a spoon, a cup and a piece of a food weigh. Each is a draft until a dietitian has checked it; only checked ones are offered in
// the recipe maker, and a weight that is changed is a draft again.
import { useState } from 'react';
import { DataTable, type Column } from '@/components/admin/DataTable';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Ruler } from '@/components/icons/page';
import { FilterChip } from '@/components/kit/filterchip';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { RowsShape } from '@/components/kit/shapes';
import { toast } from '@/components/kit/toast';
import { Input } from '@/components/ui/input';
import { Switch } from '@/components/ui/switch';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { MeasurePatch, MeasureRow } from '@/lib/types';

const SHOWN = ['all', 'draft', 'checked'] as const;
type Shown = (typeof SHOWN)[number];
const MOST_GRAMS = 2000;

const isShown: Record<Shown, (row: MeasureRow) => boolean> = {
  all: () => true,
  draft: (row) => row.checked_on === null,
  checked: (row) => row.checked_on !== null,
};

type Save = (id: number, patch: MeasurePatch) => void;

function Grams({ row, onSave }: Readonly<{ row: MeasureRow; onSave: Save }>) {
  const { translate } = useI18n();
  const [text, setText] = useState(String(row.grams));
  const grams = Number(text);
  const isRight = Number.isInteger(grams) && grams >= 1 && grams <= MOST_GRAMS;
  const settle = () => {
    if (!isRight) return setText(String(row.grams));
    if (grams !== row.grams) onSave(row.id, { grams });
  };
  return (
    <Input
      inputMode="numeric"
      value={text}
      aria-label={translate('admin.measures.gramsOf', { food: row.food, measure: translate(`maker.measures.${row.measure}`, { n: 1 }) })}
      aria-invalid={!isRight || undefined}
      onChange={(event) => setText(event.target.value)}
      onBlur={settle}
      onKeyDown={(event) => event.key === 'Enter' && event.currentTarget.blur()}
      className="ms-auto h-10 w-20 text-end tabular-nums"
    />
  );
}

function Table({ rows, onSave }: Readonly<{ rows: MeasureRow[]; onSave: Save }>) {
  const { translate } = useI18n();
  const [shown, setShown] = useState<Shown>('all');
  const measure = (row: MeasureRow) => translate(`maker.measures.${row.measure}`, { n: 1 });
  const columns: Column<MeasureRow>[] = [
    { key: 'food', label: translate('admin.measures.food'), sort: (first, second) => first.food.localeCompare(second.food), text: (row) => row.food, cell: (row) => <span className="grid"><span className="font-semibold">{row.food}</span><span className="text-footnote text-muted-foreground">{row.form}</span></span> },
    { key: 'measure', label: translate('admin.measures.measure'), sort: (first, second) => measure(first).localeCompare(measure(second)), text: measure, cell: measure },
    { key: 'grams', label: translate('admin.measures.grams'), align: 'end', sort: (first, second) => first.grams - second.grams, text: (row) => row.grams, cell: (row) => <Grams key={row.grams} row={row} onSave={onSave} /> },
    { key: 'checked', label: translate('admin.measures.checked'), align: 'end', sort: (first, second) => (first.checked_on ?? '').localeCompare(second.checked_on ?? ''), text: (row) => row.checked_on ?? '', cell: (row) => <Switch aria-label={`${translate('admin.measures.checked')}: ${row.food}, ${measure(row)}`} checked={row.checked_on !== null} onCheckedChange={(checked) => onSave(row.id, { checked })} /> },
  ];
  return (
    <DataTable
      label={translate('admin.measures.title')}
      rows={rows.filter(isShown[shown])}
      columns={columns}
      rowKey={(row) => String(row.id)}
      searchText={(row) => `${row.food} ${row.form} ${measure(row)}`.toLowerCase()}
      exportName="spoons-cups-pieces"
      filters={
        <div className="flex flex-wrap gap-2">
          {SHOWN.map((item) => <FilterChip key={item} on={shown === item} onClick={() => setShown(item)} label={translate(`admin.measures.shown.${item}`)} count={rows.filter(isShown[item]).length} />)}
        </div>
      }
      empty={<p className="text-center text-subhead text-muted-foreground">{translate('table.noRows')}</p>}
    />
  );
}

export function Measures({ admin }: Readonly<{ admin: Admin }>) {
  const { translate, lang } = useI18n();
  const { data, error, reload } = useGet<MeasureRow[]>(`/api/v1/admin/kitchen/measures?lang=${lang}`, admin.token);
  const onSave: Save = (id, patch) => {
    send(`/api/v1/admin/kitchen/measures/${id}`, 'PATCH', patch, admin.token)
      .then(() => toast(translate('admin.saved')))
      .catch((failure: unknown) => toast(refusalText(failure), 'bad'))
      .finally(reload);
  };
  return (
    <section className="surface grid gap-6 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Ruler} title={translate('admin.measures.title')} lead={translate('admin.measures.lead')} accent="mango" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!error && !data && <RowsShape rows={6} className="min-h-80" />}
      {data && <Table rows={data} onSave={onSave} />}
    </section>
  );
}
