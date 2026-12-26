// Today for a member:
//   · the greeting, then the tiles in the colours of fruit (./tiles): the next meal (the page's largest image, preloaded by the server),
//     what is in season, today's water, the food of the day
//   · their plan as three cards, today's schedule (the week as date pills, the day's meals, past ones ticked, the next marked), eat more
//     of these as a ticked list, the plan card and the glycemic index of one food; without a plan, good foods by group as bars.
// Every number is real: the catalogue, the clock and this device's water log. Nothing here is invented.
import { Gauge } from '@/components/charts/Gauge';
import { Plate } from '@/components/charts/Plate';
import { CategoryIcon, Utensils } from '@/components/icons';
import { ArrowRight, Cake, Check, Leaf, Pill } from '@/components/icons/page';
import { FirstRun } from '@/components/journey/FirstRun';
import { DoctorFirstBrief } from '@/components/plan/DoctorFirst';
import { Kept } from '@/components/kit/kept';
import { TintBars, TintCard, type Tint } from '@/components/kit/tintcard';
import { FoodThumb } from '@/components/FoodRow';
import { ownMeals, useNextSlot } from '@/components/NextMeal';
import { endpoints, useResource } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { usePlanFasting } from '@/lib/fasting';
import { nextMealOf } from '@/lib/fastmenu';
import { clock, digits, useI18n } from '@/lib/i18n';
import { useLean } from '@/lib/lean';
import { pickForToday } from '@/lib/plan';
import { onLink } from '@/lib/router';
import { plateOf, useTreatLine } from '@/lib/treat';
import type { Bootstrap, FoodSearch, PersonalPlan } from '@/lib/types';
import { cn } from '@/lib/utils';
import { DayTile, MealTile, picturesOfToday, PlaceTile, SeasonTile, WaterTile } from './tiles';

const minutesOf = (time: string) => {
  const [hour = '0', minute = '0'] = time.split(':');
  return Number(hour) * 60 + Number(minute);
};

/** A white bento card with the reference's small outlined icon and title. */
export function Card({ icon: Glyph, title, lead, action, className, children, id }: { icon: typeof Leaf; title: string; lead?: string | undefined; action?: React.ReactNode; className?: string | undefined; children: React.ReactNode; id?: string | undefined }) {
  return (
    <section aria-labelledby={id} className={cn('surface grid content-start gap-5 rounded-xl p-5 sm:p-6', className)}>
      <header className="flex items-center gap-2.5">
        <span className="grid tile size-8 shrink-0 place-items-center rounded-md [--tone:var(--brand)]" aria-hidden>
          <Glyph size={17} />
        </span>
        <h2 id={id} className="text-callout font-bold">
          {title}
          {lead && <span className="ml-1.5 text-footnote font-medium text-muted-foreground">{lead}</span>}
        </h2>
        {action && <span className="ml-auto">{action}</span>}
      </header>
      {children}
    </section>
  );
}

function Greeting() {
  const { t } = useI18n();
  const { me } = useAuth();
  const first = me?.name.trim().split(/\s+/)[0];
  return (
    <div className="flex flex-wrap items-baseline gap-x-4 gap-y-0.5">
      <h1 className="text-large-title">{first ? t.dash.helloName.replace('{name}', first) : t.dash.hello}</h1>
      <p className="text-callout text-muted-foreground">{t.dash.lead}</p>
    </div>
  );
}

type Slot = { slug: string; name: string; time: string };

function Schedule({ boot, meals, needsPlace, treat }: { boot: Bootstrap; meals?: Slot[] | undefined; needsPlace: boolean; treat: string | null }) {
  const { t, lang } = useI18n();
  const general = useNextSlot(boot);
  const current = general.current;
  const slots: Slot[] = meals && meals.length > 0 ? meals : general.slots;
  const next = slots.find((slot) => minutesOf(slot.time) >= current) ?? slots[0];
  const today = new Date();
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const days = Array.from({ length: 5 }, (_, offset) => {
    const day = new Date(today);
    day.setDate(today.getDate() + offset - 2);
    return day;
  });
  return (
    <Card icon={Utensils} id="schedule-title" title={t.dash.schedule}>
      <ol className="grid grid-cols-5 gap-1.5" aria-label={today.toLocaleDateString(locale, { month: 'long' })}>
        {days.map((day) => {
          const isToday = day.toDateString() === today.toDateString();
          return (
            <li key={day.toISOString()} aria-current={isToday ? 'date' : undefined} className={cn('grid justify-items-center gap-0.5 rounded-full py-2.5', isToday ? 'main-key' : 'bg-muted text-muted-foreground')}>
              <span className="text-callout font-extrabold leading-none">{digits(String(day.getDate()), lang)}</span>
              <span className="text-[11px]">{day.toLocaleDateString(locale, { weekday: 'short' })}</span>
            </li>
          );
        })}
      </ol>
      {needsPlace && <p className="text-subhead text-muted-foreground">{t.fastTimes.pickLead}</p>}
      <ul className="grid">
        {!needsPlace && slots.map((slot) => {
          const past = minutesOf(slot.time) < current && slot !== next;
          const isNext = slot === next;
          return (
            <li key={slot.slug} className="grid grid-cols-[22px_1fr_auto] items-center gap-3 border-b py-2.5 last:border-0">
              <span className={cn('grid size-[22px] place-items-center rounded-full border-2', past ? 'border-foreground bg-ink text-ink-foreground' : 'border-border')}>
                {past && <Check size={12} strokeWidth={2.6} />}
              </span>
              <span className="grid min-w-0 leading-tight">
                <span className="text-caption text-muted-foreground">{clock(slot.time, lang)}</span>
                <strong className={cn('truncate text-subhead', past && 'text-muted-foreground line-through decoration-1')}>{slot.name}</strong>
              </span>
              {isNext ? <span className="main-key rounded-full px-2.5 py-0.5 text-caption font-bold">{t.dash.next}</span> : past ? <span className="text-caption text-muted-foreground">{t.dash.done}</span> : null}
            </li>
          );
        })}
      </ul>
      {treat && (
        <a href="/plan#plan-treat" onClick={onLink} className="flex items-center gap-2.5 text-subhead transition-colors hover:text-primary">
          <Cake size={17} className="shrink-0" /> <span className="min-w-0 tabular-nums">{treat}</span>
        </a>
      )}
    </Card>
  );
}

function GiTile({ foods }: { foods: FoodSearch[] | undefined }) {
  const { t, num } = useI18n();
  const measured = foods?.filter((food) => food.gi !== null && food.gi < 70 && food.verdicts.some((entry) => entry.verdict === 'recommended') && !food.verdicts.some((entry) => entry.verdict === 'avoid')) ?? [];
  const food = pickForToday(measured, 3);
  const gi = food?.gi ?? null;
  const band = gi === null ? null : gi <= 55 ? 'low' : gi < 70 ? 'medium' : 'high';
  const color = band === 'low' ? 'var(--recommended)' : band === 'medium' ? 'var(--limit)' : 'var(--avoid)';
  return (
    <a href={food ? `/food/${food.slug}` : '/foods'} onClick={onLink} data-fruit="papaya" className="juice press grid min-h-52 content-between p-5 sm:p-6">
      <span className="text-subhead font-semibold">{t.dash.gi}</span>
      <Gauge value={(gi ?? 0) / 100} color={color} label={food && gi !== null ? `${t.dash.giOf.replace('{food}', food.name)}: ${gi}` : t.dash.gi} className="mx-auto -mb-1 w-[70%] max-w-56" />
      <span className="flex items-end justify-between gap-2">
        <strong className="text-[28px] font-extrabold leading-none tabular-nums">
          {gi === null ? '—' : num(gi)}
          {band && <small className="ml-1 text-caption font-bold">{t.glycemic.band[band]}</small>}
        </strong>
        <span className="truncate text-caption font-semibold opacity-75">{food?.name}</span>
      </span>
    </a>
  );
}

type Item = { slug: string; name: string; image: string | null; cutout: string | null; category: string };

function EatMoreList({ boot, foods, mine }: { boot: Bootstrap; foods: FoodSearch[] | undefined; mine?: Item[] | undefined }) {
  const { t } = useI18n();
  const names = new Map(boot.categories.map((item) => [item.slug, item.name]));
  const good: Item[] = mine ?? (foods ?? []).filter((food) => food.verdicts.some((entry) => entry.verdict === 'recommended') && !food.verdicts.some((entry) => entry.verdict === 'avoid'));
  const shown = [0, 1, 2, 3, 4, 5, 6, 7].map((salt) => pickForToday(good, salt * 7)).filter((food, index, all): food is Item => Boolean(food) && all.indexOf(food) === index);
  return (
    <Card icon={Check} id="eatmore-title" title={t.home.eatMore} className="grid-rows-[auto_1fr_auto] content-stretch">
      <ul className="grid content-between">
        {shown.map((food) => (
          <li key={food.slug}>
            <a href={`/food/${food.slug}`} onClick={onLink} className="flex items-center gap-3 rounded-xl py-1.5 transition-colors hover:bg-muted">
              <span className="grid size-[22px] shrink-0 place-items-center rounded-md bg-recommended text-white" aria-hidden>
                <Check size={13} strokeWidth={2.6} />
              </span>
              <FoodThumb image={food.image} cutout={food.cutout} name={food.name} category={food.category} size="size-9" />
              <span className="min-w-0 flex-1 truncate text-subhead font-semibold">{food.name}</span>
              <span className="truncate text-caption text-muted-foreground">{names.get(food.category)}</span>
            </a>
          </li>
        ))}
        {!foods && !mine && [0, 1, 2, 3, 4].map((index) => <li key={index} className="shimmer my-1.5 h-9 rounded-xl" />)}
      </ul>
      <a href="/foods" onClick={onLink} className="press inline-flex h-12 w-full items-center justify-center gap-2 main-key rounded-full text-subhead font-bold">
        <Leaf size={17} /> {t.dash.seeFoods}
      </a>
    </Card>
  );
}

function Groups({ boot, foods }: { boot: Bootstrap; foods: FoodSearch[] | undefined }) {
  const { t, num } = useI18n();
  const good = (foods ?? []).filter((food) => food.verdicts.some((entry) => entry.verdict === 'recommended') && !food.verdicts.some((entry) => entry.verdict === 'avoid'));
  const rows = boot.categories
    .map((category) => ({ slug: category.slug, name: category.name, value: good.filter((food) => food.category === category.slug).length }))
    .filter((row) => row.value > 0)
    .sort((left, right) => right.value - left.value)
    .slice(0, 7);
  const max = Math.max(1, ...rows.map((row) => row.value));
  return (
    <Card icon={Leaf} id="groups-title" title={t.dash.groups} className="grid-rows-[auto_auto_1fr] content-stretch">
      <p className="-mt-2 text-caption text-muted-foreground">{t.dash.groupsLead}</p>
      <ul className="grid h-full min-h-52 pt-6 grid-flow-col auto-cols-fr items-end gap-2" aria-label={t.dash.groups}>
        {rows.map((row, index) => (
          <li key={row.slug} className="grid h-full grid-rows-[1fr_auto] justify-items-center gap-1.5" title={`${row.name}: ${num(row.value)}`}>
            <span className="relative flex h-full w-full max-w-11 items-end">
              <span className="w-full rounded-t-[10px] rounded-b-[4px] transition-[height] duration-700 ease-[var(--ease-out)]" style={{ height: `${Math.max(8, (row.value / max) * 100)}%`, background: index === 0 ? 'var(--brand)' : 'color-mix(in oklab, var(--brand) 26%, var(--card))' }} />
              {index === 0 && <span className="absolute -top-6 left-1/2 -translate-x-1/2 text-caption font-bold tabular-nums">{num(row.value)}</span>}
            </span>
            <span className="grid size-7 place-items-center rounded-full bg-muted text-muted-foreground" aria-hidden>
              <CategoryIcon slug={row.slug} size={15} />
            </span>
            <span className="sr-only">{`${row.name}: ${num(row.value)}`}</span>
          </li>
        ))}
      </ul>
    </Card>
  );
}

function YourPlan({ plan }: { plan: PersonalPlan }) {
  const { t, num } = useI18n();
  const foods = plan.plan.foods;
  const alerts = (plan.medication?.drugs.length ?? 0) + (plan.medication?.foods.length ?? 0);
  const portions = [
    { value: foods.recommended.length, color: 'var(--recommended)' },
    { value: foods.limit.length, color: 'var(--limit)' },
    { value: foods.avoid.length, color: 'var(--avoid)' },
  ];
  return (
    <section className="promo grid grid-cols-[minmax(0,1fr)_auto] content-between gap-x-4 gap-y-5 p-5 sm:p-6">
      <div className="grid content-start gap-3">
        <h2 className="text-title-3">{t.dash.yourPlan}</h2>
        <ul className="flex flex-wrap gap-1.5">
          {plan.plan.profile.conditions.map((condition) => (
            <li key={condition.slug} className="surface rounded-full px-3 py-1 text-caption font-semibold">{condition.name}</li>
          ))}
          {plan.plan.profile.conditions.length === 0 && <li className="text-footnote text-muted-foreground">{t.plan.noConditions}</li>}
        </ul>
        {alerts > 0 && (
          <p className="flex items-center gap-2 text-footnote font-semibold">
            <Pill size={16} /> {t.dash.alerts.replace('{n}', num(alerts))}
          </p>
        )}
      </div>
      <Plate portions={portions} className="size-28">
        <b className="numeral text-title-3">{num(portions.reduce((sum, item) => sum + item.value, 0))}</b>
        <small className="text-caption text-muted-foreground">{t.dayHeader.foods}</small>
      </Plate>
      <a href="/plan" onClick={onLink} className="press inline-flex h-11 w-fit items-center gap-2 main-key rounded-full px-5 text-subhead font-bold">
        {t.dash.openPlan} <ArrowRight size={17} />
      </a>
    </section>
  );
}

function FinishProfile() {
  const { t } = useI18n();
  return (
    <section className="promo grid content-between gap-6 p-6">
      <div className="grid gap-2">
        <h2 className="text-title-3">{t.dash.finishTitle}</h2>
        <p className="text-subhead text-muted-foreground">{t.dash.finishLead}</p>
      </div>
      <a href="/welcome" onClick={onLink} className="press inline-flex h-11 w-fit items-center gap-2 main-key rounded-full px-5 text-subhead font-bold">
        {t.dash.finishButton} <ArrowRight size={17} />
      </a>
    </section>
  );
}

function PlanTrio({ boot, plan }: { boot: Bootstrap; plan: PersonalPlan }) {
  const { t, num } = useI18n();
  const names = new Map(boot.categories.map((item) => [item.slug, item.name]));
  const lists: { key: 'recommended' | 'limit' | 'avoid'; tint: Tint }[] = [
    { key: 'recommended', tint: 'green' },
    { key: 'limit', tint: 'amber' },
    { key: 'avoid', tint: 'red' },
  ];
  return (
    <section aria-label={t.dash.yourPlan} className="grid gap-4 md:grid-cols-3">
      {lists.map((list) => {
        const items = plan.plan.foods[list.key];
        const groups = [...new Set(items.map((item) => item.category))];
        const counts = groups.map((group) => items.filter((item) => item.category === group).length);
        const top = groups[counts.indexOf(Math.max(0, ...counts))];
        return (
          <a key={list.key} href="/plan" onClick={onLink} className="press grid">
            <TintCard
              tint={list.tint}
              label={t.dash.trioLabel.replace('{n}', num(items.length))}
              statement={items.length > 0 ? items.slice(0, 3).map((item) => item.name).join(', ') : t.overview.none}
              word={t.verdict[list.key]}
              chart={items.length > 0 && <TintBars values={counts} labels={groups.map((group) => names.get(group) ?? group)} title={t.dash.groupsMine} markLabel={names.get(top ?? '') ?? ''} />}
              
            />
          </a>
        );
      })}
    </section>
  );
}

export function Dashboard({ boot }: { boot: Bootstrap }) {
  const { t, lang } = useI18n();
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
  const mine = plan?.plan.foods.recommended;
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
  const side = plan ? <YourPlan plan={plan} /> : planError ? <FinishProfile /> : <span className="shimmer block min-h-52 rounded-xl" />;
  return (
    <div className="home grid gap-5">
      <Greeting />
      <FirstRun plan={plan} noProfile={Boolean(planError)} />
      <Kept name="doctor" ready={known}>{plan && <DoctorFirstBrief key={plan.profile_id} plan={plan} />}</Kept>
      <div ref={tiles} className="fruit-grid" data-for="member" role="group" aria-label={t.dash.report}>
        {needsPlace ? <PlaceTile picture={next} /> : <MealTile boot={boot} own={own} plate={special?.name ?? plate} dish={special} eager />}
        <SeasonTile boot={boot} foods={foods} food={pictures.season} />
        <WaterTile food={pictures.water} fasting={noFast ? null : fasting} />
        <DayTile food={pictures.day} />
      </div>
      <Kept name="trio" ready={known}>{plan && <PlanTrio boot={boot} plan={plan} />}</Kept>
      <div className="grid gap-4 md:grid-cols-2 xl:grid-cols-3">
        <Schedule boot={boot} meals={meals} needsPlace={needsPlace} treat={treat} />
        <EatMoreList boot={boot} foods={foods} mine={mine} />
        <div className="grid gap-4 md:max-xl:col-span-2 md:max-xl:grid-cols-2">
          {side}
          <GiTile foods={foods} />
        </div>
      </div>
      {/* without a plan there are no three lanes above, so the good foods by group stand here instead */}
      {planError && <Groups boot={boot} foods={foods} />}
    </div>
  );
}

export default Dashboard;
