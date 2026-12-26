// Food lookup: search in English or Bangla, narrow by group, kind, season or glycemic index (season adds &season=now to the request),
// each choice with its live count, in any order, as photo cards or as rows; while a search or filter loads, cards-shaped skeletons hold the grid.
import { useDeferredValue, useEffect, useState } from 'react';
import { CategoryIcon, LayoutGrid, Search } from '@/components/icons';
import { Droplet, Leaf, ListChecks, Star } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { FoodCard, FoodLine } from '@/components/FoodCard';
import { FoodGridBones } from '@/components/kit/bones';
import { ErrorBox } from '@/components/kit/loaderror';
import { countVerdicts, VerdictBadge, VerdictCounts, VerdictMeter } from '@/components/Verdict';
import { endpoints, useResource } from '@/lib/api';
import { FilterBar, type ListView } from '@/components/kit/filterbar';
import type { FilterField } from '@/components/kit/filtermenu';
import { PlateOfFoods, Stage } from '@/components/kit/stage';
import { RevealMore, useReveal } from '@/components/kit/reveal';
import { useShuffle } from '@/lib/shuffle';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap, FoodSearch } from '@/lib/types';
import { usePrefs } from '@/lib/prefs';
import { usePersisted } from '@/lib/persisted';
import { FOOD_SORTS, foodOrder } from '@/lib/sorts';
import { BabyStages } from '@/components/food/BabyStages';
import { useFoodFilters } from '@/lib/foodfilters';

function useDebounced(value: string, delay: number): string {
  const [settled, setSettled] = useState(value);
  useEffect(() => {
    const timer = window.setTimeout(() => setSettled(value), delay);
    return () => window.clearTimeout(timer);
  }, [value, delay]);
  return settled;
}

// the reader's own conditions by name when they have some; otherwise how all conditions divide, as one bar with its counts
const SHOWN = 3;
/** The cards whose pictures are asked for at once: the largest paint is among them. */
const FIRST = 2;

function Verdicts({ food, boot, mine }: { food: FoodSearch; boot: Bootstrap; mine: string[] }) {
  const { translate } = useI18n();
  if (food.verdicts.length === 0) return <small className="mt-2 text-footnote text-muted-foreground">{translate('foods.neutral')}</small>;
  const own = food.verdicts.filter((entry) => mine.includes(entry.condition)).slice(0, SHOWN);
  if (own.length > 0) {
    const names = new Map(boot.conditions.map((condition) => [condition.slug, condition]));
    return (
      <ul className="mt-2 grid gap-1">
        {own.map((entry) => (
          <li key={entry.condition} title={entry.reason} className="flex items-center justify-between gap-2 text-footnote">
            <span className="min-w-0 truncate">{names.get(entry.condition)?.name ?? entry.condition}</span>
            <VerdictBadge verdict={entry.verdict} />
          </li>
        ))}
      </ul>
    );
  }
  const verdicts = food.verdicts.map((entry) => entry.verdict);
  return (
    <div className="mt-2.5 grid gap-2">
      <VerdictMeter counts={countVerdicts(verdicts)} />
      <VerdictCounts words verdicts={verdicts} />
    </div>
  );
}

/** The opening pane: how many foods are advised for at least one condition, and three shares of the whole list. */
function FoodStage() {
  const { translate, lang } = useI18n();
  const { data } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const count = (test: (food: FoodSearch) => boolean) => data?.filter(test).length ?? 0;
  return (
    <Stage
      color="var(--mango)"
      title={translate('stage.foods')}
      soft={translate('stage.foodsSoft')}
      lead={translate('foods.lead')}
      caption={translate('stage.foodsGood')}
      part={data && count((food) => food.verdicts.some((entry) => entry.verdict === 'recommended'))}
      total={data?.length ?? 0}
      rows={[
        { label: translate('foods.inSeason'), part: count((food) => food.in_season) },
        { label: translate('foods.lowGi'), part: count((food) => food.gi !== null && food.gi <= 55) },
        { label: translate('stage.local'), part: count((food) => food.origin === 'local') },
      ]}
      plate={<PlateOfFoods dishes={(data ?? []).filter((food) => food.in_season && food.cutout).map((food) => ({ href: `/food/${food.slug}`, name: food.name, src: food.cutout ?? '' }))} />}
    />
  );
}

export default function Foods({ boot }: { boot: Bootstrap }) {
  const { translate, lang } = useI18n();
  const mine = usePrefs().profile?.conditions ?? [];
  const [filters, setFilters, reset] = useFoodFilters();
  const { q: query, categories, subcategories, inSeason, lowGi, age, sort } = filters;
  const [view, setView] = usePersisted<ListView>('pathya.foods.view', 'grid');
  const settled = useDebounced(query.trim(), 180);
  const { data, error } = useResource<FoodSearch[]>(endpoints.foods(lang, settled, '', inSeason));
  const results = useDeferredValue(data);
  const isLowGi = (food: FoodSearch) => food.gi !== null && food.gi <= 55;
  const inGroups = (food: FoodSearch) => categories.length === 0 || categories.includes(food.category);
  const inKinds = (food: FoodSearch) => subcategories.length === 0 || (food.subcategory !== null && subcategories.includes(food.subcategory));
  const suitsAge = (food: FoodSearch) => age === null || (food.age_from_months !== null && food.age_from_months <= age);
  const shown = results?.filter((food) => inGroups(food) && inKinds(food) && (!lowGi || isLowGi(food)) && suitsAge(food))?.sort(foodOrder[sort]);
  const reveal = useReveal(shown, `${shown?.length}${sort}`);
  const list = useShuffle<HTMLDivElement>();
  // the counts on a chip are what that chip would show if you chose it now, with every other filter kept (so they move as you choose)
  const counts = new Map<string, number>();
  results?.filter((food) => (!lowGi || isLowGi(food))).forEach((food) => counts.set(food.category, (counts.get(food.category) ?? 0) + 1));
  const kindCount = (slug: string) => results?.filter((food) => food.subcategory === slug && inGroups(food) && (!lowGi || isLowGi(food))).length;
  const groups = boot.subcategories.filter((item) => categories.includes(item.category));
  const lowGiCount = results?.filter((food) => isLowGi(food) && inGroups(food) && inKinds(food)).length;
  const seasonCount = results?.filter((food) => food.in_season && inGroups(food) && inKinds(food) && (!lowGi || isLowGi(food))).length;
  const names = new Map(boot.categories.map((item) => [item.slug, item.name]));
  // a kind belongs to its group, and the baby's age to the baby group: leaving the group takes them along
  const setCategories = (next: string[]) => {
    const keep = new Set(boot.subcategories.filter((item) => next.includes(item.category)).map((item) => item.slug));
    setFilters({ categories: next, subcategories: subcategories.filter((item) => keep.has(item)), ...(next.includes('baby') ? {} : { age: null }) });
  };

  const fields: FilterField[] = [
    { key: 'group', label: translate('list.group'), icon: LayoutGrid, picked: categories, onSet: setCategories, options: boot.categories.map((item) => ({ value: item.slug, label: item.name, count: counts.get(item.slug) ?? 0, icon: <CategoryIcon slug={item.slug} size={17} /> })) },
    { key: 'kind', label: translate('list.kind'), icon: ListChecks, picked: subcategories, onSet: (values) => setFilters({ subcategories: values }), options: groups.map((item) => ({ value: item.slug, label: item.name, count: kindCount(item.slug) })) },
    {
      key: 'show',
      label: translate('list.show'),
      icon: Star,
      picked: [...(inSeason ? ['season'] : []), ...(lowGi ? ['lowGi'] : [])],
      onSet: (values) => setFilters({ inSeason: values.includes('season'), lowGi: values.includes('lowGi') }),
      options: [
        { value: 'season', label: translate('foods.inSeason'), count: seasonCount, icon: <Leaf size={17} className="text-mango" /> },
        { value: 'lowGi', label: translate('foods.lowGi'), count: lowGiCount, icon: <Droplet size={17} className="text-leaf" /> },
      ],
    },
  ];

  return (
    <main className="page grid gap-6">
      <FoodStage />
      <FilterBar
        label={translate('foods.title')}
        query={query}
        onQuery={(q) => setFilters({ q })}
        placeholder={translate('foods.placeholder')}
        fields={fields}
        sort={{ value: sort, onChange: (next) => setFilters({ sort: next }), options: FOOD_SORTS.map((item) => ({ value: item, label: translate(`list.sorts.${item}`) })) }}
        count={shown ? translate('foods.results', shown.length) : ''}
        busy={!data}
        view={{ value: view, onChange: setView }}
        onReset={reset}
      />
      {categories.includes('baby') && (
        <div>
          <BabyStages age={age} onPick={(next) => setFilters({ age: next })} />
        </div>
      )}
      <div>
        {error && <ErrorBox />}
        {!shown && !error && <FoodGridBones />}
        {shown && <h2 className="sr-only">{translate('foods.listLabel')}</h2>}
        {shown?.length === 0 && (
          <EmptyState
            icon={Search}
            title={translate('journey.empty.foodsTitle')}
            lead={translate('journey.empty.foodsLead')}
            primary={{ label: translate('foods.reset'), onClick: reset }}
            secondary={{ label: translate('journey.empty.conditions'), href: '/' }}
          />
        )}
        {shown && shown.length > 0 && view === 'list' && (
          <ul className="surface divide-y rounded-xl px-2 py-1.5">
            {reveal.visible?.map((food) => (
              <FoodLine key={food.slug} food={food} category={names.get(food.category)} />
            ))}
          </ul>
        )}
        {shown && view === 'grid' && (
          <div ref={list} className="stagger grid gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 2xl:grid-cols-5 2xl:gap-8">
            {reveal.visible?.map((food, index) => (
              <FoodCard key={food.slug} food={food} eager={index < FIRST} category={names.get(food.category)} ratio="16 / 9" sizes="(max-width: 640px) 100vw, (max-width: 1024px) 50vw, (max-width: 1280px) 33vw, 340px">
                <Verdicts food={food} boot={boot} mine={mine} />
              </FoodCard>
            ))}
          </div>
        )}
        <RevealMore {...reveal} />
      </div>
    </main>
  );
}
