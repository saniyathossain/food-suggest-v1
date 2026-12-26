// Admin: the favourites of the treat day in the order they are offered, the conditions nobody has judged each of them for, and a form for
// another one. The rules themselves are written on each condition's page.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Cake, Check, ChevronUp, CircleAlert, Pause, Play, Plus, Trash } from '@/components/icons/page';
import { FilterChip } from '@/components/kit/filterchip';
import { ErrorBox } from '@/components/kit/loaderror';
import { RemoteSelect } from '@/components/kit/remoteselect';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { Button } from '@/components/ui/button';
import { IconButton } from '@/components/ui/icon-button';
import { Select } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { send } from '@/lib/api';
import { confirmDialog } from '@/lib/confirm';
import { useI18n } from '@/lib/i18n';
import type { Allergen, TreatAdmin, TreatDishInput } from '@/lib/types';

const PATH = '/api/v1/admin/treats';
const EMPTY: TreatDishInput = { food: '', judged_as: null, is_main: true, allergens: [], beside: null, swap: '' };

type Change = (path: string, method: string, body?: unknown) => Promise<boolean>;

function State({ data }: Readonly<{ data: TreatAdmin }>) {
  const { translate, num } = useI18n();
  const isWhole = data.missing === 0;
  return (
    <div className="grid gap-1.5 text-subhead">
      <p className="flex items-center gap-2">
        {isWhole ? <Check size={17} className="shrink-0 text-recommended-ink" /> : <CircleAlert size={17} className="shrink-0 text-limit-ink" />}
        {isWhole ? translate('admin.treats.noMissing') : translate('admin.treats.missing', { n: num(data.missing), total: num(data.pairs) })}
      </p>
      {data.gaps.length > 0 && <p role="alert" className="flex items-center gap-2 font-semibold"><CircleAlert size={17} className="shrink-0 text-avoid-ink" /> {translate('admin.treats.gaps')} {data.gaps.join('; ')}</p>}
    </div>
  );
}

function Rows({ data, onChange }: Readonly<{ data: TreatAdmin; onChange: Change }>) {
  const { translate } = useI18n();
  const remove = async (id: number, name: string) => {
    const agreed = await confirmDialog({ title: translate('admin.treats.removeAsk', { name }), body: translate('admin.menus.removeBody'), action: translate('admin.menus.takeOut'), tone: 'danger' });
    if (agreed) await onChange(`${PATH}/${id}`, 'DELETE');
  };
  return (
    <ol className="grid">
      {data.dishes.map((dish, index) => (
        <li key={dish.id} className="flex items-start gap-2 border-t py-3">
          <div className="grid min-w-0 flex-1 gap-0.5 text-footnote text-muted-foreground">
            <p className="text-subhead font-semibold text-foreground">
              {dish.name}
              {!dish.active && <span className="ml-2 text-footnote font-medium text-limit-ink">{translate('admin.treats.hidden')}</span>}
            </p>
            <p>{[translate('admin.treats.swap', { name: dish.swap }), dish.judged_as && translate('admin.treats.judged', { name: dish.judged_as })].filter(Boolean).join(' · ')}</p>
            {dish.missing.length > 0 && <p>{translate('admin.treats.unjudged', { list: dish.missing.join(', ') })}</p>}
          </div>
          {index > 0 && <IconButton icon={ChevronUp} label={translate('admin.menus.earlier', { name: dish.name })} onClick={() => void onChange(`${PATH}/${dish.id}`, 'PATCH', { place: index - 1 })} />}
          <IconButton icon={dish.active ? Pause : Play} label={(dish.active ? translate('admin.treats.hide') : translate('admin.treats.show')).replace('{name}', dish.name)} onClick={() => void onChange(`${PATH}/${dish.id}`, 'PATCH', { active: !dish.active })} />
          <IconButton icon={Trash} tone="danger" label={translate('admin.menus.remove', { name: dish.name })} onClick={() => void remove(dish.id, dish.name)} />
        </li>
      ))}
    </ol>
  );
}

function AddTreat({ admin, onChange }: Readonly<{ admin: Admin; onChange: Change }>) {
  const { translate, words } = useI18n();
  const [input, setInput] = useState<TreatDishInput>(EMPTY);
  const patch = (next: Partial<TreatDishInput>) => setInput((now) => ({ ...now, ...next }));
  const flip = (allergen: Allergen) => patch({ allergens: input.allergens.includes(allergen) ? input.allergens.filter((item) => item !== allergen) : [...input.allergens, allergen] });
  const add = async () => {
    if (await onChange(PATH, 'POST', input)) setInput(EMPTY);
  };
  const picks = [
    { id: 'treat-food', label: translate('admin.treats.food'), optional: false, kind: 'foods' as const, value: input.food, set: (slug: string) => patch({ food: slug }) },
    { id: 'treat-swap', label: translate('admin.treats.lighter'), optional: false, kind: 'recipes' as const, value: input.swap, set: (slug: string) => patch({ swap: slug }) },
    { id: 'treat-judged', label: translate('admin.treats.judgedAs'), optional: true, kind: 'foods' as const, value: input.judged_as ?? '', set: (slug: string) => patch({ judged_as: slug || null }) },
    { id: 'treat-beside', label: translate('admin.treats.beside'), optional: true, kind: 'recipes' as const, value: input.beside ?? '', set: (slug: string) => patch({ beside: slug || null }) },
  ];
  return (
    <div className="grid gap-4 border-t pt-5">
      <h3 className="text-headline">{translate('admin.treats.add')}</h3>
      <div className="grid items-start gap-4 sm:grid-cols-2 xl:grid-cols-4">
        {picks.map((pick) => (
          <div key={pick.id} className="grid content-start gap-1.5">
            <Label htmlFor={pick.id}>{pick.label}</Label>
            <RemoteSelect id={pick.id} kind={pick.kind} token={admin.token} aria-label={pick.label} placeholder={pick.kind === 'foods' ? translate('admin.treats.pickFood') : translate('admin.treats.pickRecipe')} value={pick.value} emptyLabel={pick.optional ? translate('admin.treats.none') : undefined} onChange={pick.set} />
          </div>
        ))}
      </div>
      <div className="grid gap-1.5">
        <Label htmlFor="treat-when">{translate('admin.treats.when')}</Label>
        <Select id="treat-when" aria-label={translate('admin.treats.when')} value={input.is_main ? 'main' : 'snack'} onChange={(event) => patch({ is_main: event.target.value === 'main' })}>
          <option value="main">{translate('admin.treats.main')}</option>
          <option value="snack">{translate('admin.treats.snack')}</option>
        </Select>
      </div>
      <div role="group" aria-label={translate('admin.treats.allergens')} className="grid gap-1.5">
        <span className="text-subhead font-medium">{translate('admin.treats.allergens')}</span>
        <div className="flex flex-wrap gap-2">
          {(Object.keys(words.account.allergen) as Allergen[]).map((allergen) => <FilterChip key={allergen} on={input.allergens.includes(allergen)} onClick={() => flip(allergen)} label={translate(`account.allergen.${allergen}`)} />)}
        </div>
      </div>
      <Button className="w-fit" icon={Plus} disabled={!input.food || !input.swap} onClick={() => void add()}>{translate('admin.treats.add')}</Button>
    </div>
  );
}

export function TreatDishes({ admin }: Readonly<{ admin: Admin }>) {
  const { translate, lang } = useI18n();
  const { data, error, reload } = useGet<TreatAdmin>(`${PATH}?lang=${lang}`, admin.token);
  const change: Change = async (path, method, body) => {
    try {
      await send(path, method, body, admin.token);
      toast(translate('admin.saved'));
      return true;
    } catch (failure) {
      toast(refusalText(failure), 'bad');
      return false;
    } finally {
      reload();
    }
  };
  return (
    <section className="surface grid gap-5 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Cake} title={translate('admin.treats.title')} lead={translate('admin.treats.lead')} accent="mango" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!data && !error && <RowsShape rows={5} className="min-h-64" />}
      {data && (
        <>
          <State data={data} />
          <Rows data={data} onChange={change} />
          <AddTreat admin={admin} onChange={change} />
        </>
      )}
    </section>
  );
}
