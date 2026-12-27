// Admin: what "What shall I cook?" puts its dishes together from: the moods and the ways of cooking, each with a switch.
import { DataTable, type Column } from '@/components/admin/DataTable';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Sparkles } from '@/components/icons';
import { ErrorBox } from '@/components/kit/loaderror';
import { SectionTitle } from '@/components/kit/section';
import { RowsShape } from '@/components/kit/shapes';
import { toast } from '@/components/kit/toast';
import { Switch } from '@/components/ui/switch';
import { send } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { KitchenAdmin } from '@/lib/types';

type Mood = KitchenAdmin['moods'][number];
type Pattern = KitchenAdmin['patterns'][number];
type Turn = (path: 'moods' | 'patterns', id: number, active: boolean) => void;

function Moods({ moods, onTurn }: Readonly<{ moods: Mood[]; onTurn: Turn }>) {
  const { translate, num } = useI18n();
  return (
    <ul className="grid gap-x-8 sm:grid-cols-2 xl:grid-cols-3">
      {moods.map((mood) => (
        <li key={mood.id} className="flex min-h-12 items-center justify-between gap-3 border-t py-1.5">
          <label htmlFor={`mood-${mood.id}`} className="min-w-0 text-subhead">
            <span className="font-semibold">{mood.name}</span> <span className="text-muted-foreground">{translate('admin.ideas.ways', { n: num(mood.patterns) })}</span>
          </label>
          <Switch id={`mood-${mood.id}`} checked={mood.active} onCheckedChange={(on) => onTurn('moods', mood.id, on)} />
        </li>
      ))}
    </ul>
  );
}

function Patterns({ patterns, onTurn }: Readonly<{ patterns: Pattern[]; onTurn: Turn }>) {
  const { translate, num } = useI18n();
  const kind = (row: Pattern) => translate(`recipes.kinds.${row.kind}`);
  const columns: Column<Pattern>[] = [
    { key: 'title', label: translate('admin.ideas.way'), sort: (first, second) => first.title.localeCompare(second.title), text: (row) => row.title, cell: (row) => <span className="font-semibold">{row.title}</span> },
    { key: 'kind', label: translate('recipes.mealType'), hideBelow: 'sm', sort: (first, second) => kind(first).localeCompare(kind(second)), text: kind, cell: kind },
    { key: 'minutes', label: translate('recipes.minutes'), align: 'end', hideBelow: 'sm', sort: (first, second) => first.minutes - second.minutes, text: (row) => row.minutes, cell: (row) => num(row.minutes) },
    { key: 'dishes', label: translate('admin.ideas.dishes'), align: 'end', hideBelow: 'sm', sort: (first, second) => first.dishes - second.dishes, text: (row) => row.dishes, cell: (row) => num(row.dishes) },
    { key: 'active', label: translate('admin.ideas.isOn'), align: 'end', sort: (first, second) => Number(first.active) - Number(second.active), text: (row) => (row.active ? 'on' : 'off'), cell: (row) => <Switch aria-label={row.title} checked={row.active} onCheckedChange={(on) => onTurn('patterns', row.id, on)} /> },
  ];
  return (
    <DataTable
      label={translate('admin.ideas.patterns')}
      rows={patterns}
      columns={columns}
      rowKey={(row) => String(row.id)}
      searchText={(row) => `${row.title} ${kind(row)}`.toLowerCase()}
      exportName="ways-of-cooking"
      empty={<p className="text-center text-subhead text-muted-foreground">{translate('table.noRows')}</p>}
    />
  );
}

export function DishIdeas({ admin }: Readonly<{ admin: Admin }>) {
  const { translate, lang } = useI18n();
  const { data, error, reload } = useGet<KitchenAdmin>(`/api/v1/admin/kitchen?lang=${lang}`, admin.token);
  const onTurn: Turn = (path, id, active) => {
    send(`/api/v1/admin/kitchen/${path}/${id}`, 'PATCH', { active }, admin.token)
      .then(() => {
        toast(translate('admin.saved'));
        reload();
      })
      .catch((failure: unknown) => toast(refusalText(failure), 'bad'));
  };
  return (
    <section className="surface grid gap-6 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Sparkles} title={translate('idea.title')} lead={translate('admin.ideas.lead')} accent="mango" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!error && !data && <RowsShape rows={6} className="min-h-80" />}
      {data && (
        <>
          <Moods moods={data.moods} onTurn={onTurn} />
          <Patterns patterns={data.patterns} onTurn={onTurn} />
        </>
      )}
    </section>
  );
}
