// Make a recipe: ingredients from the catalogue with their weights, and what they come to for one serving. The server counts
// (POST /recipes/figures); the dish itself is kept in the account, or in this browser for somebody who is not signed in (lib/dishes.ts).
import { useEffect } from 'react';
import { CookingPot, ListChecks, Pencil, Plus, Trash } from '@/components/icons/page';
import { Crumbs } from '@/components/journey/Crumbs';
import { EatKey } from '@/components/eat/EatKey';
import { Counter } from '@/components/kit/counter';
import { Heading } from '@/components/kit/heading';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageHead } from '@/components/kit/pagehead';
import { toast } from '@/components/kit/toast';
import { AddPart } from '@/components/maker/AddPart';
import { colorOf } from '@/components/maker/colors';
import { DishFacts } from '@/components/maker/DishFacts';
import { DishShelf } from '@/components/maker/DishShelf';
import { DishSum } from '@/components/maker/DishSum';
import { PartRow } from '@/components/maker/PartRow';
import { useFigures } from '@/components/maker/useFigures';
import { Disclaimer } from '@/components/Sources';
import { Button } from '@/components/ui/button';
import { endpoints, useResource } from '@/lib/api';
import { confirmDialog } from '@/lib/confirm';
import { MOST_PARTS, MOST_SERVINGS, startGrams, useDishes, type Dish, type Part } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import type { DishFigures, FoodSearch } from '@/lib/types';

type Change = (next: Partial<Dish>) => void;

function Naming({ dish, change }: { dish: Dish; change: Change }) {
  const { translate } = useI18n();
  return (
    <div className="flex flex-wrap items-end gap-4">
      <label className="grid min-w-0 flex-1 basis-56 gap-1.5 text-subhead font-semibold">
        {translate('maker.name')}
        <input value={dish.name} maxLength={80} placeholder={translate('maker.namePlaceholder')} onChange={(event) => change({ name: event.target.value })} className="field h-11 rounded-full px-4 text-callout font-normal" />
      </label>
      <div className="grid gap-1.5">
        <span aria-hidden className="text-subhead font-semibold">{translate('maker.servings')}</span>
        <Counter value={dish.servings} min={1} max={MOST_SERVINGS} label={translate('maker.servings')} onChange={(servings) => change({ servings })} />
      </div>
    </div>
  );
}

function Parts({ dish, change, figures }: { dish: Dish; change: Change; figures: DishFigures | null }) {
  const { translate, num, lang } = useI18n();
  const { data: foods = [] } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const known = new Map(foods.map((food) => [food.slug, food]));
  const replace = (at: number, next: Part) => change({ parts: dish.parts.map((part, place) => (place === at ? next : part)) });
  const isFull = dish.parts.length >= MOST_PARTS;
  return (
    <div className="grid gap-4">
      <div className="flex items-baseline justify-between gap-3">
        <Heading icon={ListChecks} as="h2">{translate('maker.ingredients')}</Heading>
        {dish.parts.length > 0 && <p className="text-footnote text-muted-foreground tabular-nums">{translate('maker.count', { n: num(dish.parts.length), m: num(MOST_PARTS) })}</p>}
      </div>
      {isFull ? (
        <p className="text-subhead text-muted-foreground">{translate('maker.full', { n: num(MOST_PARTS) })}</p>
      ) : (
        <AddPart foods={foods} taken={new Set(dish.parts.map((part) => part.food))} onAdd={(food) => change({ parts: [...dish.parts, { food: food.slug, form: null, grams: startGrams(food.category) }] })} />
      )}
      {dish.parts.length === 0 && (
        <div className="grid justify-items-center gap-1.5 px-4 py-10 text-center">
          <CookingPot size={34} className="mb-1.5 text-muted-foreground" />
          <p className="text-headline">{translate('maker.empty')}</p>
          <p className="max-w-[40ch] text-subhead text-muted-foreground">{translate('maker.emptyLead')}</p>
        </div>
      )}
      <ul className="grid">
        {dish.parts.map((part, place) => (
          <PartRow
            key={part.food}
            part={part}
            food={known.get(part.food)}
            counted={figures?.parts.find((item) => item.food === part.food)}
            color={colorOf(place)}
            onChange={(next) => replace(place, next)}
            onRemove={() => change({ parts: dish.parts.filter((item) => item !== part) })}
          />
        ))}
      </ul>
    </div>
  );
}

export default function RecipeMaker() {
  const { translate } = useI18n();
  const kitchen = useDishes();
  const { dish, shelf, change, remove, startNew, isSignedIn, isHereOnly } = kitchen;
  const isInAccount = isSignedIn && (dish.owedTo !== undefined || !isHereOnly(dish.id));
  const { figures, failed, again } = useFigures(dish);
  const kcal = figures?.each.kcal == null ? null : Math.round(figures.each.kcal);
  useEffect(() => {
    if (figures && kcal !== dish.kcal) change({ kcal });
  });
  const onFresh = () => {
    startNew();
    window.scrollTo({ top: 0, behavior: 'smooth' });
  };
  const onDelete = async () => {
    const name = dish.name.trim() || translate('maker.unnamed');
    const agreed = await confirmDialog({ title: translate('maker.deleteAsk', { name }), body: translate('maker.deleteBody'), action: translate('maker.delete'), tone: 'danger' });
    if (agreed) await remove(dish.id).catch((error: unknown) => toast(whyRefused(error, translate), 'bad'));
  };
  return (
    <main className="page grid grid-cols-[minmax(0,1fr)] gap-6">
      <div>
        <Crumbs trail={[{ href: '/recipes', label: translate('nav.recipes') }]} here={translate('maker.title')} />
        <PageHead icon={CookingPot} title={translate('maker.title')} lead={translate('maker.lead')} color="var(--mango)" />
      </div>
      {shelf.some((item) => item.id !== dish.id || (isSignedIn && !isInAccount)) && <DishShelf {...kitchen} />}
      <div className="maker">
        <section className="surface maker-pot">
          <Naming dish={dish} change={change} />
          <Parts dish={dish} change={change} figures={figures} />
          {dish.parts.length > 0 && (
            <label className="grid gap-2">
              <Heading icon={Pencil} as="h2">{translate('maker.method')}</Heading>
              <textarea value={dish.method} rows={4} maxLength={2000} placeholder={translate('maker.methodPlaceholder')} onChange={(event) => change({ method: event.target.value })} className="field rounded-xl p-4 text-callout" />
            </label>
          )}
          {shelf.includes(dish) && (
            <div className="grid gap-3">
              <div className="flex flex-wrap gap-2">
                {dish.parts.length > 0 && <EatKey title={dish.name.trim() || translate('maker.unnamed')} eaten={{ name: dish.name.trim() || translate('maker.unnamed'), dish: { servings: dish.servings, parts: dish.parts } }} />}
                <Button variant="outline" icon={Plus} onClick={onFresh}>{translate('maker.fresh')}</Button>
                <Button variant="outline" icon={Trash} onClick={onDelete}>{translate('maker.delete')}</Button>
              </div>
              <p className="text-footnote text-muted-foreground">{translate(isInAccount ? 'maker.keptInAccount' : 'maker.kept')}</p>
            </div>
          )}
        </section>
        <div className="maker-side">
          {failed && dish.parts.length > 0 && <ErrorBox message={translate('maker.failed')} onRetry={again} />}
          <DishSum figures={figures} />
          {figures && <DishFacts figures={figures} />}
        </div>
      </div>
      <Disclaimer />
    </main>
  );
}
