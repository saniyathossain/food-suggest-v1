// Recipes: the page's head, one bar of tools (search in either language, meal type, difficulty, time, with a video, fits my conditions
// when a profile is saved; any order), a shelf of recommended dishes while nothing is filtered, and every recipe as cards.
import { useDeferredValue } from 'react';
import { KindIcon, Sparkles, Utensils } from '@/components/icons';
import { ChefHat, ChevronRight, Clock, CookingPot, Leaf, Star, Youtube } from '@/components/icons/page';
import { FilterBar } from '@/components/kit/filterbar';
import type { FilterField } from '@/components/kit/filtermenu';
import { ofToday, PlateOfPhoto, Stage } from '@/components/kit/stage';
import { RECIPE_SORTS, recipeOrder, type RecipeSort } from '@/lib/sorts';
import { EmptyState } from '@/components/journey/EmptyState';
import { RecipeListBones } from '@/components/kit/bones';
import { Carousel } from '@/components/kit/carousel';
import { ErrorBox } from '@/components/kit/loaderror';
import { RevealMore, useReveal } from '@/components/kit/reveal';
import { RecipeCard } from '@/components/recipe/RecipeCard';
import { endpoints, useResource } from '@/lib/api';
import { useShuffle } from '@/lib/shuffle';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { usePersisted } from '@/lib/persisted';
import { usePrefs } from '@/lib/prefs';
import type { Difficulty } from '@/generated/Difficulty';
import type { RecipeCard as Card, RecipeKind } from '@/lib/types';

const KINDS: RecipeKind[] = ['main', 'side', 'breakfast', 'snack', 'drink'];
const LEVELS: Difficulty[] = ['easy', 'medium', 'hard'];
const SIZES = '(max-width: 640px) 78vw, (max-width: 1280px) 45vw, 320px';

/** The two ways to a dish that is not in the list. */
const WAYS = [
  { href: '/recipes/idea', name: 'idea.open', lead: 'idea.openLead', icon: Sparkles },
  { href: '/recipes/make', name: 'maker.open', lead: 'maker.openLead', icon: CookingPot },
] as const;

const TIMES = [15, 30, 60];
const QUICK = 30;
/** The cards whose pictures are asked for at once: the largest paint is among them. */
const FIRST = 2;

export default function Recipes() {
  const { translate, lang, num } = useI18n();
  const { profile } = usePrefs();
  const mine = profile?.conditions ?? [];
  const { data, error } = useResource<Card[]>(endpoints.recipes(lang));
  const [query, setQuery] = usePersisted('pathya.recipes.q', '');
  const [kinds, setKinds] = usePersisted<RecipeKind[]>('pathya.recipes.kinds', []);
  const [levels, setLevels] = usePersisted<Difficulty[]>('pathya.recipes.levels', []);
  const [within, setWithin] = usePersisted('pathya.recipes.within', 0);
  const [video, setVideo] = usePersisted('pathya.recipes.video', false);
  const [forMe, setForMe] = usePersisted('pathya.recipes.forme', false);
  const [sort, setSort] = usePersisted<RecipeSort>('pathya.recipes.sort', 'quickest');
  const needle = useDeferredValue(query.trim().toLowerCase());
  const fits = (recipe: Card) => !recipe.fit.some((entry) => mine.includes(entry.condition.slug) && entry.verdict === 'avoid');
  const is = {
    kind: (recipe: Card) => kinds.length === 0 || kinds.includes(recipe.kind),
    level: (recipe: Card) => levels.length === 0 || levels.includes(recipe.difficulty),
    time: (recipe: Card) => within === 0 || recipe.minutes <= within,
    video: (recipe: Card) => !video || recipe.has_video,
    mine: (recipe: Card) => !forMe || fits(recipe),
    text: (recipe: Card) => !needle || `${recipe.title} ${recipe.summary}`.toLowerCase().includes(needle),
  };
  // a chip's count is what choosing it would show now, every other filter kept
  const count = (skip: keyof typeof is, extra: (recipe: Card) => boolean) => data?.filter((recipe) => extra(recipe) && (Object.keys(is) as (keyof typeof is)[]).every((key) => key === skip || is[key](recipe))).length;
  const shown = data?.filter((recipe) => Object.values(is).every((test) => test(recipe))).sort(recipeOrder[sort]);
  const recommended = data?.filter((recipe) => fits(recipe) && recipe.fit.every((entry) => entry.verdict !== 'avoid')).slice(0, 8) ?? [];
  const videos = data?.filter((recipe) => recipe.has_video).length ?? 0;
  const active = Number(needle !== '') + kinds.length + levels.length + Number(within > 0) + Number(video) + Number(forMe);
  const reveal = useReveal(shown, `${kinds.join()}${levels.join()}${within}${video}${forMe}${needle}${sort}`, 12);
  const list = useShuffle<HTMLDivElement>();
  const filtering = active > 0;
  const reset = () => {
    setQuery('');
    setKinds([]);
    setLevels([]);
    setWithin(0);
    setVideo(false);
    setForMe(false);
  };
  const fields: FilterField[] = [
    { key: 'kind', label: translate('recipes.mealType'), icon: Utensils, picked: kinds, onSet: (values) => setKinds(values as RecipeKind[]), options: KINDS.map((item) => ({ value: item, label: translate(`recipes.kinds.${item}`), count: count('kind', (recipe) => recipe.kind === item), icon: <KindIcon kind={item} size={17} /> })) },
    { key: 'level', label: translate('recipes.difficultyTitle'), icon: ChefHat, picked: levels, onSet: (values) => setLevels(values as Difficulty[]), options: LEVELS.map((item) => ({ value: item, label: translate(`recipes.difficulty.${item}`), count: count('level', (recipe) => recipe.difficulty === item) })) },
    { key: 'time', label: translate('list.time'), icon: Clock, single: true, picked: within ? [String(within)] : [], onSet: ([value]) => setWithin(Number(value ?? 0)), options: TIMES.map((minutes) => ({ value: String(minutes), label: translate('list.under', { n: num(minutes) }), count: count('time', (recipe) => recipe.minutes <= minutes) })) },
    {
      key: 'show',
      label: translate('list.show'),
      icon: Star,
      picked: [...(video ? ['video'] : []), ...(forMe ? ['mine'] : [])],
      onSet: (values) => {
        setVideo(values.includes('video'));
        setForMe(values.includes('mine'));
      },
      options: [
        { value: 'video', label: translate('list.video'), count: count('video', (recipe) => recipe.has_video), icon: <Youtube size={17} /> },
        ...(mine.length > 0 ? [{ value: 'mine', label: translate('recipes.forMe'), count: count('mine', fits), icon: <Leaf size={17} /> }] : []),
      ],
    },
  ];
  const served = ofToday(data?.filter((recipe) => recipe.image) ?? []);
  return (
    <main className="page grid gap-6">
      <Stage
        color="var(--mango)"
        title={translate('stage.recipes')}
        soft={translate('stage.recipesSoft')}
        lead={translate('recipes.lead')}
        caption={translate('stage.recipesQuick', { n: num(QUICK) })}
        part={data?.filter((recipe) => recipe.minutes <= QUICK).length}
        total={data?.length ?? 0}
        rows={[
          { label: translate('recipes.difficulty.easy'), part: data?.filter((recipe) => recipe.difficulty === 'easy').length ?? 0 },
          { label: translate('list.video'), part: videos },
        ]}
        plate={<PlateOfPhoto dish={served && { href: `/recipe/${served.slug}`, name: served.title, src: served.image ?? '' }} />}
      />
      <nav aria-label={translate('idea.ways')} className="grid gap-3 md:grid-cols-2">
        {WAYS.map(({ href, name, lead, icon: Glyph }) => (
          <a key={href} href={href} onClick={onLink} className="maker-way surface press">
            <span className="tile size-11 rounded-md [--tone:var(--mango)]"><Glyph size={22} /></span>
            <span className="grid min-w-0 flex-1">
              <strong className="text-callout font-semibold">{translate(name)}</strong>
              <small className="text-footnote text-muted-foreground">{translate(lead)}</small>
            </span>
            <ChevronRight size={18} className="shrink-0 text-muted-foreground" />
          </a>
        ))}
      </nav>
      <FilterBar
        label={translate('recipes.title')}
        query={query}
        onQuery={setQuery}
        placeholder={translate('recipes.search')}
        fields={fields}
        sort={{ value: sort, onChange: setSort, options: RECIPE_SORTS.map((item) => ({ value: item, label: translate(`list.sorts.${item}`) })) }}
        count={shown ? translate('recipes.count', { n: num(shown.length) }) : ''}
        busy={!data}
        onReset={reset}
      />
      <div className="grid min-w-0 gap-10">
        {error && <ErrorBox />}
        {!data && !error && <RecipeListBones />}
        {data && !filtering && recommended.length > 0 && (
          <section aria-labelledby="recommended-title" className="grid gap-3">
            <h2 id="recommended-title" className="flex items-center gap-2.5 text-title-3 font-bold">
              <span className="tile size-9 rounded-md [--tone:var(--mango)]"><Leaf size={17} /></span>
              {translate('recipes.recommended')}
            </h2>
            <Carousel label={translate('recipes.recommended')} previous={translate('common.previous')} next={translate('common.next')}>
              {recommended.map((recipe, index) => (
                <RecipeCard key={recipe.slug} recipe={recipe} eager={index < FIRST} mine={mine} sizes={SIZES} className="w-[min(78vw,290px)]" />
              ))}
            </Carousel>
          </section>
        )}
        {shown && (
          <section aria-labelledby="all-title" className="grid gap-3">
            <h2 id="all-title" className="flex items-center gap-2.5 text-title-3 font-bold">
              <span className="tile size-9 rounded-md [--tone:var(--mango)]"><ChefHat size={17} /></span>
              {translate('recipes.allRecipes')}
            </h2>
            {shown.length === 0 && (
              <EmptyState
                icon={ChefHat}
                title={translate('journey.empty.recipesTitle')}
                lead={translate('journey.empty.recipesLead')}
                primary={{ label: translate('list.reset'), onClick: reset }}
                secondary={{ label: translate('journey.empty.foods'), href: '/foods' }}
              />
            )}
            {shown.length > 0 && (
              <div ref={list} className="rise grid gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4">
                {reveal.visible?.map((recipe) => (
                  <RecipeCard key={recipe.slug} recipe={recipe} mine={mine} sizes={SIZES} />
                ))}
              </div>
            )}
            <RevealMore {...reveal} />
          </section>
        )}
      </div>
    </main>
  );
}
