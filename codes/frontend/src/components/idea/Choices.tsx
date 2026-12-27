// What a dish has to keep to: meal, time, conditions, allergens and cost in the Filters menu every list has, and under a fold the foods that
// are at home and those that stay out.
import { useState } from 'react';
import { ChevronDown, KindIcon, Utensils } from '@/components/icons';
import { Ban, Clock, Stethoscope, Wallet, X } from '@/components/icons/page';
import { AskedPill } from '@/components/kit/filterbar';
import { FilterMenu, type FilterField } from '@/components/kit/filtermenu';
import { AddPart } from '@/components/maker/AddPart';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { MOST_NAMED } from '@/lib/idea';
import type { Allergen, Bootstrap, FoodSearch, IdeaAsk, RecipeKind } from '@/lib/types';

const TIMES = [15, 30, 45, 60];

type Change = (patch: Partial<IdeaAsk>) => void;

function useFields(ask: IdeaAsk, boot: Bootstrap, kinds: RecipeKind[], change: Change): FilterField[] {
  const { translate, num, words } = useI18n();
  const allergens = Object.keys(words.account.allergen) as Allergen[];
  return [
    { key: 'kind', label: translate('idea.kind'), icon: Utensils, single: true, picked: ask.kind ? [ask.kind] : [], onSet: ([kind]) => change({ kind: (kind as RecipeKind | undefined) ?? null }), options: kinds.map((kind) => ({ value: kind, label: translate(`recipes.kinds.${kind}`), icon: <KindIcon kind={kind} size={17} /> })) },
    { key: 'time', label: translate('idea.time'), icon: Clock, single: true, picked: ask.minutes ? [String(ask.minutes)] : [], onSet: ([minutes]) => change({ minutes: minutes ? Number(minutes) : null }), options: TIMES.map((minutes) => ({ value: String(minutes), label: translate('list.under', { n: num(minutes) }) })) },
    { key: 'conditions', label: translate('idea.conditions'), icon: Stethoscope, picked: ask.conditions, onSet: (conditions) => change({ conditions }), options: boot.conditions.map(({ slug, name }) => ({ value: slug, label: name })) },
    { key: 'allergens', label: translate('idea.allergens'), icon: Ban, picked: ask.allergens, onSet: (values) => change({ allergens: values as Allergen[] }), options: allergens.map((allergen) => ({ value: allergen, label: translate(`account.allergen.${allergen}`) })) },
    { key: 'budget', label: translate('idea.budget'), icon: Wallet, single: true, picked: ask.budget ? [ask.budget] : [], onSet: ([budget]) => change({ budget: budget ? 'low' : null }), options: [{ value: 'low', label: translate('idea.cheap') }] },
  ];
}

type FoodsProps = Readonly<{ title: string; lead?: string; add: string; hint: string; foods: FoodSearch[]; chosen: string[]; taken: Set<string>; onSet: (slugs: string[]) => void }>;

function Foods({ title, lead, add, hint, foods, chosen, taken, onSet }: FoodsProps) {
  const { translate } = useI18n();
  const nameOf = (slug: string) => foods.find((food) => food.slug === slug)?.name ?? slug;
  return (
    <div className="grid content-start gap-2.5">
      <div>
        <h3 className="text-subhead font-semibold">{title}</h3>
        {lead && <p className="text-footnote text-muted-foreground">{lead}</p>}
      </div>
      {chosen.length > 0 && (
        <ul className="flex flex-wrap gap-1.5">
          {chosen.map((slug) => (
            <li key={slug}>
              <button type="button" aria-label={translate('idea.takeAway', { food: nameOf(slug) })} onClick={() => onSet(chosen.filter((item) => item !== slug))} className="chip chip-on press cursor-pointer">{nameOf(slug)} <X size={14} /></button>
            </li>
          ))}
        </ul>
      )}
      {chosen.length < MOST_NAMED && <AddPart foods={foods} taken={taken} label={add} hint={hint} onAdd={(food) => onSet([...chosen, food.slug])} />}
    </div>
  );
}

function Pantry({ ask, change }: Readonly<{ ask: IdeaAsk; change: Change }>) {
  const { translate, lang } = useI18n();
  const { data: foods = [] } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const taken = new Set([...ask.have, ...ask.without]);
  return (
    <div id="idea-foods" className="grid gap-6 pt-1 md:grid-cols-2">
      <Foods title={translate('idea.pantry')} lead={translate('idea.pantryLead')} add={translate('idea.pantryAdd')} hint={translate('idea.pantryHint')} foods={foods} chosen={ask.have} taken={taken} onSet={(have) => change({ have })} />
      <Foods title={translate('idea.not')} add={translate('idea.notAdd')} hint={translate('idea.notHint')} foods={foods} chosen={ask.without} taken={taken} onSet={(without) => change({ without })} />
    </div>
  );
}

export function Choices({ ask, boot, kinds, change }: Readonly<{ ask: IdeaAsk; boot: Bootstrap; kinds: RecipeKind[]; change: Change }>) {
  const { translate, num } = useI18n();
  const [opened, setOpened] = useState<string | null>(null);
  const named = ask.have.length + ask.without.length;
  const [isOpen, setIsOpen] = useState(named > 0);
  const fields = useFields(ask, boot, kinds, change);
  const asked = fields.filter((field) => field.picked.length > 0);
  return (
    <div className="grid gap-3">
      <div className="flex flex-wrap items-center gap-2">
        <FilterMenu fields={fields} opened={opened} onOpen={setOpened} count={translate('idea.kept')} />
        <button type="button" aria-expanded={isOpen} aria-controls="idea-foods" onClick={() => setIsOpen(!isOpen)} className="tool-btn cursor-pointer">
          <span>{translate('idea.foods')}</span>
          {named > 0 && <b className="sum">{num(named)}</b>}
          <ChevronDown size={14} className="caret" />
        </button>
      </div>
      {asked.length > 0 && (
        <ul className="asked-pills" aria-label={translate('idea.choices')}>
          {asked.map((field) => <AskedPill key={field.key} field={field} onOpen={() => setOpened(field.key)} />)}
        </ul>
      )}
      {isOpen && <Pantry ask={ask} change={change} />}
    </div>
  );
}
