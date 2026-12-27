// Admin: the menus of Ramadan's meals. One menu at a time; in each part the dishes stand in order of preference and can be moved up, taken
// out or added to. After every change the server says whether some part could now leave a person with nothing.
import { RowsShape } from '@/components/kit/shapes';
import { useState } from 'react';
import { refusalText, type Admin } from '@/components/admin/useAdmin';
import { useGet } from '@/components/admin/useOps';
import { Utensils } from '@/components/icons';
import { Check, ChevronUp, CircleAlert, Plus, Trash } from '@/components/icons/page';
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
import type { DishKind, MenuAdmin, MenuDishAdmin, MenuDishInput, MenuPart } from '@/lib/types';

const PARTS: MenuPart[] = ['opener', 'drink', 'staple', 'protein', 'side', 'fruit'];
const PATH = '/api/v1/admin/modes/ramadan/menu';
const DISH = '/api/v1/admin/menu-dishes';

type Change = (path: string, method: string, body?: unknown) => Promise<void>;

function Gaps({ menu }: Readonly<{ menu: MenuAdmin }>) {
  const { translate, num } = useI18n();
  const mealName = (slug: string) => menu.slots.find((slot) => slot.slug === slug)?.name ?? slug;
  if (menu.gaps.length === 0) {
    return <p className="flex items-center gap-2 text-subhead"><Check size={17} className="shrink-0 text-recommended-ink" /> {translate('admin.menus.noGaps')}</p>;
  }
  return (
    <div role="alert" className="grid gap-1.5 text-subhead">
      <p className="flex items-center gap-2 font-semibold"><CircleAlert size={18} className="shrink-0 text-avoid-ink" /> {translate('admin.menus.gaps', { n: num(menu.gaps.length) })}</p>
      <ul className="grid list-disc gap-0.5 pl-8">
        {menu.gaps.map((gap) => (
          <li key={`${gap.set}-${gap.slot}-${gap.part}`}>{translate('admin.menus.gap', { n: num(gap.set), meal: mealName(gap.slot), part: translate(`admin.menus.part.${gap.part}`) })}</li>
        ))}
      </ul>
    </div>
  );
}

function Part({ part, dishes, onChange }: Readonly<{ part: MenuPart; dishes: MenuDishAdmin[]; onChange: Change }>) {
  const { translate } = useI18n();
  const remove = async (dish: MenuDishAdmin) => {
    const agreed = await confirmDialog({ title: translate('admin.menus.removeAsk', { name: dish.name }), body: translate('admin.menus.removeBody'), action: translate('admin.menus.takeOut'), tone: 'danger' });
    if (agreed) await onChange(`${DISH}/${dish.id}`, 'DELETE');
  };
  return (
    <div className="menu-edit-part">
      <h4 className="text-footnote font-semibold text-muted-foreground">{translate(`admin.menus.part.${part}`)}</h4>
      <ol>
        {dishes.map((dish, index) => (
          <li key={dish.id} className="menu-edit-dish">
            <span className="min-w-0 flex-1 text-subhead">
              {dish.name}
              {index === 0 && <small className="ml-2 text-footnote text-muted-foreground">{translate('admin.menus.usual')}</small>}
              {!dish.live && <small className="block text-footnote text-limit-ink">{translate('admin.menus.hidden')}</small>}
            </span>
            {index > 0 && <IconButton icon={ChevronUp} label={translate('admin.menus.earlier', { name: dish.name })} onClick={() => void onChange(`${DISH}/${dish.id}`, 'PATCH', { place: index - 1 })} />}
            <IconButton icon={Trash} tone="danger" label={translate('admin.menus.remove', { name: dish.name })} onClick={() => void remove(dish)} />
          </li>
        ))}
      </ol>
    </div>
  );
}

function AddDish({ admin, menu, set, onChange }: Readonly<{ admin: Admin; menu: MenuAdmin; set: number; onChange: Change }>) {
  const { translate } = useI18n();
  const [input, setInput] = useState<Omit<MenuDishInput, 'set'>>({ slot: menu.slots[0]?.slug ?? '', part: 'staple', kind: 'recipe', slug: '' });
  const add = async () => {
    await onChange(PATH, 'POST', { ...input, set });
    setInput((now) => ({ ...now, slug: '' }));
  };
  return (
    <div className="grid gap-4 border-t pt-5">
      <h3 className="text-headline">{translate('admin.menus.add')}</h3>
      <div className="grid items-start gap-4 sm:grid-cols-2 xl:grid-cols-4">
        <div className="grid content-start gap-1.5">
          <Label htmlFor="menu-meal">{translate('admin.menus.meal')}</Label>
          <Select id="menu-meal" aria-label={translate('admin.menus.meal')} value={input.slot} onChange={(event) => setInput({ ...input, slot: event.target.value })}>
            {menu.slots.map((slot) => <option key={slot.slug} value={slot.slug}>{slot.name}</option>)}
          </Select>
        </div>
        <div className="grid content-start gap-1.5">
          <Label htmlFor="menu-part">{translate('admin.menus.partOf')}</Label>
          <Select id="menu-part" aria-label={translate('admin.menus.partOf')} value={input.part} onChange={(event) => setInput({ ...input, part: event.target.value as MenuPart })}>
            {PARTS.map((part) => <option key={part} value={part}>{translate(`admin.menus.part.${part}`)}</option>)}
          </Select>
        </div>
        <div className="grid content-start gap-1.5">
          <Label htmlFor="menu-kind">{translate('admin.kind')}</Label>
          <Select id="menu-kind" aria-label={translate('admin.kind')} value={input.kind} onChange={(event) => setInput({ ...input, kind: event.target.value as DishKind, slug: '' })}>
            <option value="recipe">{translate('admin.menus.kind.recipe')}</option>
            <option value="food">{translate('admin.menus.kind.food')}</option>
          </Select>
        </div>
        <div className="grid content-start gap-1.5">
          <Label htmlFor="menu-dish">{translate('admin.menus.dish')}</Label>
          <RemoteSelect key={input.kind} id="menu-dish" kind={input.kind === 'recipe' ? 'recipes' : 'foods'} token={admin.token} aria-label={translate('admin.menus.dish')} placeholder={translate('admin.menus.pick')} value={input.slug} onChange={(slug) => setInput({ ...input, slug })} />
        </div>
      </div>
      <Button className="w-fit" icon={Plus} disabled={!input.slug} onClick={() => void add()}>{translate('admin.menus.add')}</Button>
    </div>
  );
}

export function FastMenus({ admin }: Readonly<{ admin: Admin }>) {
  const { translate, lang, num } = useI18n();
  const { data, error, reload } = useGet<MenuAdmin>(`${PATH}?lang=${lang}`, admin.token);
  const [set, setSet] = useState(1);
  const change: Change = async (path, method, body) => {
    try {
      await send(path, method, body, admin.token);
      toast(translate('admin.saved'));
    } catch (failure) {
      toast(refusalText(failure), 'bad');
    }
    reload();
  };
  const dishes = (slot: string, part: MenuPart) => data?.dishes.filter((dish) => dish.set === set && dish.slot === slot && dish.part === part) ?? [];
  return (
    <section className="surface grid gap-5 rounded-2xl p-5 sm:p-6">
      <SectionTitle icon={Utensils} title={translate('admin.menus.title')} lead={translate('admin.menus.lead')} accent="saffron" className="mb-0" />
      {error && <ErrorBox message={error} onRetry={reload} />}
      {!data && !error && <RowsShape rows={5} className="min-h-64" />}
      {data && (
        <>
          <Gaps menu={data} />
          <div className="grid max-w-xs gap-1.5">
            <Label htmlFor="menu-set">{translate('admin.menus.menu')}</Label>
            <Select id="menu-set" aria-label={translate('admin.menus.menu')} value={String(set)} onChange={(event) => setSet(Number(event.target.value))}>
              {data.sets.map((number) => <option key={number} value={number}>{translate('admin.menus.menuN', { n: num(number) })}</option>)}
            </Select>
          </div>
          <div className="menu-edit">
            {data.slots.map((slot) => (
              <section key={slot.slug} aria-label={slot.name} className="grid content-start">
                <h3 className="pb-2 text-headline">{slot.name}</h3>
                {PARTS.filter((part) => dishes(slot.slug, part).length > 0).map((part) => <Part key={part} part={part} dishes={dishes(slot.slug, part)} onChange={change} />)}
              </section>
            ))}
          </div>
          <AddDish admin={admin} menu={data} set={set} onChange={change} />
        </>
      )}
    </section>
  );
}
