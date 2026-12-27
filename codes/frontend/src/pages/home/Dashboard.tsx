// Today for a member:
//   · the greeting, then the tiles in the colours of fruit (./tiles): the next meal (the page's largest image, preloaded by the server),
//     what is in season, today's water, the food of the day
//   · the graphs (components/dash): two weeks of meals (with a tier that has the meal log) or the plan by group, today's meals on the sun's
//     way, the week's water, the year of the bazaar, the blood sugar ladder, their readings, and the foods to eat more of.
// Every number is real: the catalogue, the clock, their meal log and readings, this device's water log. Nothing here is invented.
import { Heading } from '@/components/kit/heading';
import { ListChecks } from '@/components/icons';
import { ArrowRight } from '@/components/icons/page';
import { UpgradeCard } from '@/components/account/Upgrade';
import { DayPlan } from '@/components/dash/DayPlan';
import { FoodsRail } from '@/components/dash/FoodsRail';
import { GiLadder } from '@/components/dash/GiLadder';
import { GoodGroups, PlanShape } from '@/components/dash/PlanShape';
import { MedicinesToday } from '@/components/dash/MedicinesToday';
import { Readings } from '@/components/dash/Readings';
import { SeasonYear } from '@/components/dash/SeasonYear';
import { WaterWeek } from '@/components/dash/WaterWeek';
import { Week } from '@/components/dash/Week';
import { FirstRun } from '@/components/journey/FirstRun';
import { DoctorFirstBrief } from '@/components/plan/DoctorFirst';
import { Bones } from '@/components/kit/ink';
import { GraphsShape } from '@/components/kit/routebones';
import { Kept } from '@/components/kit/kept';
import { ownMeals, useNextSlot } from '@/components/NextMeal';
import { endpoints, useResource } from '@/lib/api';
import { feature, useAuth } from '@/lib/auth';
import { usePlanFasting } from '@/lib/fasting';
import { nextMealOf } from '@/lib/fastmenu';
import { useI18n } from '@/lib/i18n';
import { useLean } from '@/lib/lean';
import { onLink } from '@/lib/router';
import { plateOf, useTreatLine } from '@/lib/treat';
import type { Bootstrap, Fasting, FoodSearch, PersonalPlan } from '@/lib/types';
import { cn } from '@/lib/utils';
import { DayTile, isAdvised, MealTile, picturesOfToday, PlaceTile, SeasonTile, WaterTile } from './tiles';

const WIDE = 'md:col-span-2 xl:col-span-8';
const FULL = 'md:col-span-2 xl:col-span-12';
const NARROW = 'xl:col-span-4';

function Greeting() {
  const { translate } = useI18n();
  const { me } = useAuth();
  const first = me?.name.trim().split(/\s+/)[0];
  return (
    <div className="flex flex-wrap items-baseline gap-x-4 gap-y-0.5">
      <h1 className="text-large-title">{first ? translate('dash.helloName', { name: first }) : translate('dash.hello')}</h1>
      <p className="text-callout text-muted-foreground">{translate('dash.lead')}</p>
    </div>
  );
}

function FinishProfile({ className }: { className?: string }) {
  const { translate } = useI18n();
  return (
    <section className={cn('promo grid content-between gap-6 p-6', className)}>
      <div className="grid gap-2">
        <Heading icon={ListChecks} as="h2" className="text-title-3">{translate('dash.finishTitle')}</Heading>
        <p className="text-subhead text-muted-foreground">{translate('dash.finishLead')}</p>
      </div>
      <a href="/welcome" onClick={onLink} className="press inline-flex h-11 w-fit items-center gap-2 main-key rounded-full px-5 text-subhead font-bold">
        {translate('dash.finishButton')} <ArrowRight size={17} />
      </a>
    </section>
  );
}

type GraphsProps = Readonly<{ boot: Bootstrap; foods: FoodSearch[] | undefined; plan: PersonalPlan | undefined; fasting: Fasting | null | undefined; day: React.ReactNode }>;

/** What the tier holds decides the first graph: the meals of two weeks, else the plan by group. Readings and meals it does not hold are named once. */
function Graphs({ boot, foods, plan, fasting, day }: GraphsProps) {
  const { translate } = useI18n();
  const { me } = useAuth();
  const hasMeals = plan !== undefined && feature(me, 'meal_log') > 0 && feature(me, 'charts_pack') > 0;
  const hasReadings = plan !== undefined && feature(me, 'history') > 0;
  const advised = foods?.filter(isAdvised);
  const good = new Set((plan?.plan.foods.recommended ?? advised ?? []).map((food) => food.slug));
  const careful = new Set((plan ? plan.plan.foods.limit : (foods ?? []).filter((food) => !isAdvised(food))).map((food) => food.slug));
  const shape = plan && <PlanShape boot={boot} plan={plan} className={hasMeals && !hasReadings ? FULL : WIDE} />;
  return (
    <div className="dash">
      {hasMeals ? <Week profile={plan.profile_id} className={WIDE} /> : shape ?? <FinishProfile className={WIDE} />}
      {day}
      <WaterWeek fasting={fasting} className={NARROW} />
      <SeasonYear foods={foods} className={NARROW} />
      <GiLadder foods={foods} good={good} careful={careful} className={NARROW} />
      {hasMeals && shape}
      {hasReadings && <Readings profile={plan.profile_id} className={hasMeals ? 'md:col-span-2 xl:col-span-4' : FULL} />}
      {!plan && advised && <GoodGroups boot={boot} foods={advised} className={FULL} />}
      {plan?.medication && <MedicinesToday profile={plan.profile_id} className={FULL} />}
      <FoodsRail foods={plan?.plan.foods.recommended ?? advised} className={FULL} />
      {plan && !(hasMeals && hasReadings) && <UpgradeCard text={hasMeals ? translate('dash.moreReadings') : translate('dash.moreGraphs')} className={FULL} />}
    </div>
  );
}

export function Dashboard({ boot }: { boot: Bootstrap }) {
  const { translate, lang } = useI18n();
  const { data: foods } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  // signed in: the person's own plan drives the schedule, the lists and the plan card
  const { data: plan, error: planError } = useResource<PersonalPlan>(`/api/v1/me/plan?lang=${lang}`);
  const known = plan !== undefined || Boolean(planError);
  const own = ownMeals(boot, plan?.plan.mode?.slots ?? []).map((slot) => {
    const dish = nextMealOf(plan?.plan.menu, slot.slug)?.dishes.find((item) => item.part !== 'drink' && (item.cutout ?? item.image) !== null);
    return dish ? { ...slot, image: dish.image, cutout: dish.cutout } : slot;
  });
  const { data: fasting } = usePlanFasting(plan);
  const noFast = Boolean(planError) || (plan !== undefined && plan.plan.mode?.kind !== 'religious_fast');
  // during the fast without a place there are no meal times to show, and the everyday ones would be wrong
  const needsPlace = typeof fasting?.today === 'number' && own.length === 0;
  const meals = plan ? (own.length > 0 ? own : plan.plan.meals.map((meal) => ({ slug: meal.slug, name: meal.name, time: meal.time }))) : undefined;
  const pictures = picturesOfToday(foods ?? []);
  const tiles = useLean<HTMLDivElement>('.fruit-tile');
  // with a plan, the meal's tile names what is on this plate
  const { next } = useNextSlot(boot, own);
  const menuMeal = nextMealOf(plan?.plan.menu, next?.slug);
  const names = menuMeal ? menuMeal.dishes.filter((dish) => dish.part !== 'drink') : plan?.plan.meals.find((meal) => meal.slug === next?.slug)?.items;
  const plate = names?.slice(0, 4).map((food) => food.name).join(', ');
  const treat = useTreatLine(boot, plan?.treat);
  // on the day itself, its meal has the treat on the plate
  const special = plan?.treat?.next?.is_today && own.length === 0 && next?.slug === plan.treat.meal ? plateOf(plan.treat) : undefined;
  return (
    <div className="home grid gap-5">
      <Greeting />
      <FirstRun plan={plan} noProfile={Boolean(planError)} />
      <div ref={tiles} className="fruit-grid" data-for="member" role="group" aria-label={translate('dash.report')}>
        {needsPlace ? <PlaceTile picture={next} /> : <MealTile boot={boot} own={own} plate={special?.name ?? plate} dish={special} eager />}
        <SeasonTile boot={boot} foods={foods} food={pictures.season} />
        <WaterTile food={pictures.water} fasting={noFast ? null : fasting} />
        <DayTile food={pictures.day} />
      </div>
      <Kept name="doctor" ready={known}>{plan && <DoctorFirstBrief key={plan.profile_id} plan={plan} />}</Kept>
      <Kept name="graphs" ready={known} shape={<Bones name="graphs"><GraphsShape /></Bones>}>
        <Graphs boot={boot} foods={foods} plan={plan} fasting={noFast ? null : fasting} day={<DayPlan boot={boot} meals={meals} needsPlace={needsPlace} treat={treat} className={NARROW} />} />
      </Kept>
    </div>
  );
}

export default Dashboard;
