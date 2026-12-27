// The home page's tiles: the next meal, what is in season, light recipes, today's water, the conditions and the food of the day. The
// visitor's page (Bento) and the member's (Dashboard) lay out the same ones. Every figure is real: the catalogue, the clock, this
// device's water log.
import { useState, type CSSProperties } from 'react';
import { Plus } from '@/components/icons/page';
import { FruitPicture, FruitTile } from '@/components/kit/fruittile';
import { toast } from '@/components/kit/toast';
import { useMealClock } from '@/components/NextMeal';
import { GOAL, useGlasses } from '@/lib/glasses';
import { useI18n } from '@/lib/i18n';
import { pickForToday } from '@/lib/plan';
import type { Bootstrap, Fasting, FoodSearch } from '@/lib/types';

const NAMED = 2;
/** the member's largest picture, preloaded by the server with exactly these sizes (backend services/home.rs) */
const MEAL_SIZES = '(max-width: 640px) 270px, (max-width: 1024px) calc(100vw - 64px), 600px';
const FOOD_SIZES = '270px';

/** advised for some condition and to be avoided in none */
export const isAdvised = (food: FoodSearch) => food.verdicts.some((entry) => entry.verdict === 'recommended') && !food.verdicts.some((entry) => entry.verdict === 'avoid');

export type TilePictures = Record<'season' | 'recipes' | 'water' | 'conditions' | 'day', FoodSearch | undefined>;

/** Today's food for each tile, from the catalogue: a new one each day, never the same one twice on a page. */
export function picturesOfToday(foods: FoodSearch[], shown?: string | undefined): TilePictures {
  const pictured = foods.filter((food) => food.cutout !== null);
  const used = new Set(shown ? [shown] : []);
  const take = (group: FoodSearch[], salt: number) => {
    const food = pickForToday(group.filter((item) => !used.has(item.slug)), salt);
    if (food) used.add(food.slug);
    return food;
  };
  const advised = pictured.filter(isAdvised);
  const greens = advised.filter((food) => food.category === 'vegetables');
  return {
    water: pictured.find((food) => food.slug === 'water'),
    season: take(pictured.filter((food) => food.in_season), 1),
    recipes: take(greens, 2),
    conditions: take(greens, 5),
    day: take(advised.filter((food) => food.category === 'fruits' || food.category === 'lentils'), 3),
  };
}

/** `dish`: what stands in the tile in place of the meal's own picture. */
export function MealTile({ boot, own, plate, dish, eager }: { boot: Bootstrap; own?: Bootstrap['meal_slots']; plate?: string | undefined; dish?: { image: string | null; cutout?: string | null } | undefined; eager?: boolean | undefined }) {
  const { translate } = useI18n();
  const meal = useMealClock(boot, own);
  if (!meal) return null;
  const shown = dish && (dish.cutout ?? dish.image) ? dish : meal.next;
  return (
    <FruitTile
      name="meal"
      fruit="mango"
      title={meal.next.name}
      href="/plan"
      note={plate ? `${meal.time}: ${plate}` : translate('front.nextMeal', { time: meal.time })}
      picture={<FruitPicture cutout={shown.cutout} photo={shown.image} sizes={MEAL_SIZES} eager={eager} />}
      aside={
        <span className="numeral">
          {!meal.isNow && translate('front.etaBefore') && <small>{translate('front.etaBefore')} </small>}
          {meal.eta}
          {!meal.isNow && translate('front.etaAfter') && <small> {translate('front.etaAfter')}</small>}
        </span>
      }
    />
  );
}

/** In the meal's place while someone fasts and has not chosen a place: no sehri or iftar time can be told yet. */
export function PlaceTile({ picture }: { picture: Bootstrap['meal_slots'][number] | undefined }) {
  const { translate } = useI18n();
  return (
    <FruitTile
      name="meal"
      fruit="mango"
      title={translate('fastTimes.title')}
      href="/plan"
      note={translate('fastTimes.pick')}
      picture={<FruitPicture cutout={picture?.cutout ?? null} photo={picture?.image ?? null} sizes={MEAL_SIZES} eager />}
    />
  );
}

export function SeasonTile({ boot, foods, food }: { boot: Bootstrap; foods: FoodSearch[] | undefined; food: FoodSearch | undefined }) {
  const { translate, num } = useI18n();
  const names = (foods ?? []).filter((item) => item.in_season).slice(0, NAMED).map((item) => item.name).join(', ');
  return (
    <FruitTile
      name="season"
      fruit="papaya"
      title={translate('foods.inSeason')}
      href="/foods?season=now"
      note={names && translate('front.seasonNote', { n: num(boot.front.in_season), names })}
      picture={<FruitPicture cutout={food?.cutout} photo={food?.image} sizes={FOOD_SIZES} category={food?.category} />}
    />
  );
}

export function RecipesTile({ boot, food }: { boot: Bootstrap; food: FoodSearch | undefined }) {
  const { translate, num } = useI18n();
  return (
    <FruitTile name="recipes" fruit="lime" title={translate('front.recipes')} href="/recipes" note={translate('front.recipesNote', { n: num(boot.front.recipes) })} picture={<FruitPicture cutout={food?.cutout} sizes={FOOD_SIZES} />} />
  );
}

/** `fasting`: the fast the plan follows, null without one, undefined while it is not known. */
export function WaterTile({ food, fasting }: { food: FoodSearch | undefined; fasting: Fasting | null | undefined }) {
  const { translate, num } = useI18n();
  const { count, keep, night } = useGlasses(fasting);
  const [poured, setPoured] = useState(false);
  const pour = () => {
    setPoured(true);
    keep(count + 1);
    toast(translate('front.glassAdded', { n: num(count + 1), goal: num(GOAL) }), 'ok', { label: translate('front.takeBack'), run: () => keep(count) });
  };
  return (
    <FruitTile
      name="water"
      fruit="water"
      title={night ? translate('front.waterNight') : translate('front.water')}
      note={(night ? translate('front.waterNightNote') : translate('front.waterNote')).replace('{n}', num(count)).replace('{goal}', num(GOAL))}
      care={translate('front.waterLimit')}
      picture={
        <>
          <span aria-hidden className="fruit-level" data-poured={poured ? '' : undefined} style={{ '--level': count / GOAL } as CSSProperties}><i key={count} /></span>
          <FruitPicture cutout={food?.cutout} sizes={FOOD_SIZES} />
        </>
      }
      aside={
        <button type="button" disabled={count >= GOAL} aria-label={translate('front.addGlass')} title={translate('front.addGlass')} onClick={pour} className="main-key press grid size-11 cursor-pointer place-items-center rounded-full disabled:cursor-default disabled:opacity-40">
          <Plus size={20} />
        </button>
      }
    />
  );
}

export function ConditionsTile({ boot, food }: { boot: Bootstrap; food: FoodSearch | undefined }) {
  const { translate, num } = useI18n();
  const names = boot.conditions.slice(0, NAMED).map((item) => item.name).join(', ');
  const rest = Math.max(0, boot.conditions.length - NAMED);
  return (
    <FruitTile name="conditions" fruit="melon" title={translate('front.conditions')} href="#conditions-title" note={translate('front.conditionsNote', { names, n: num(rest) })} picture={<FruitPicture cutout={food?.cutout} sizes={FOOD_SIZES} />} />
  );
}

export function DayTile({ food }: { food: FoodSearch | undefined }) {
  const { translate, num } = useI18n();
  if (!food) return <div className="fruit-tile juice" data-tile="day" data-fruit="almond" aria-busy="true" />;
  const helps = food.verdicts.filter((entry) => entry.verdict === 'recommended').length;
  return <FruitTile name="day" fruit="almond" title={food.name} href={`/food/${food.slug}`} note={translate(helps === 1 ? 'front.dayNoteOne' : 'front.dayNote', { n: num(helps) })} picture={<FruitPicture cutout={food.cutout} sizes={FOOD_SIZES} />} />;
}
