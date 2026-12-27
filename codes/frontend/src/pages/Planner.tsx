// My meals: a day's own plan. Four meals (suhoor, iftar and dinner on a day of the fast the plan follows), each with foods added by search or taken from what the plan suggests, a portion in grams,
// and the calories and nutrients adding up live against the day's reference (the meal log API; tier feature meal_log). A food the
// person's conditions say to avoid carries its red dot in the picker. Nothing here is advice: the reference is a typical adult's.
import { useEffect, useMemo, useState } from 'react';
import { DayTotals } from '@/components/planner/DayTotals';
import { MealCard } from '@/components/planner/MealCard';
import { bring, shift, today } from '@/components/planner/portion';
import { UpgradeCard } from '@/components/account/Upgrade';
import { PageHead } from '@/components/kit/pagehead';
import { EmptyState } from '@/components/journey/EmptyState';
import { ErrorBox } from '@/components/kit/loaderror';
import { RouteBones } from '@/components/kit/routebones';
import { CardsShape } from '@/components/kit/shapes';
import { toast } from '@/components/kit/toast';
import { ArrowLeft, ChevronRight, ListChecks, Plus } from '@/components/icons/page';
import { endpoints, prefetch, refresh, send, useResource } from '@/lib/api';
import { feature, useAuth } from '@/lib/auth';
import { usePlanFasting } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import { MEALS } from '@/lib/meals';
import { navigate } from '@/lib/router';
import type { DayLog, FoodSearch, MealTime, Person, PersonalPlan, Verdict } from '@/lib/types';
import { cn } from '@/lib/utils';

const USUAL: MealTime[] = ['breakfast', 'lunch', 'snack', 'dinner'];
const FASTING: MealTime[] = ['sehri', 'iftar', 'dinner'];

/** The meals of a day: a fast's own or the usual ones; the others join once something is logged there or they are asked for. */
function useMeals(plan: PersonalPlan | undefined, day: DayLog | undefined, date: string) {
  const { data: fasting, loading } = usePlanFasting(plan);
  const [opened, setOpened] = useState<string | null>(null);
  const fasts = fasting?.days.some((row) => row.day === date) ?? false;
  const own = fasts ? FASTING : USUAL;
  const meals = MEALS.filter((meal) => own.includes(meal) || opened === date || [...(day?.entries ?? []), ...(day?.dishes ?? [])].some((entry) => entry.meal === meal));
  return { meals, fasts, loading, more: meals.length < MEALS.length ? () => setOpened(date) : null };
}

const addressOf = (profile: number, date: string, lang: string): string => `/api/v1/me/profiles/${profile}/meals?date=${date}&lang=${lang}`;

function useDay(profile: number | null, date: string) {
  const { lang } = useI18n();
  const url = profile === null ? null : addressOf(profile, date, lang);
  const { data: day, error } = useResource<DayLog>(url);
  const isHere = day !== undefined;
  // the days beside it, so the arrows show them at once
  useEffect(() => {
    if (isHere && profile !== null) [-1, 1].forEach((step) => prefetch(addressOf(profile, shift(date, step), lang)));
  }, [isHere, profile, date, lang]);
  const load = async () => {
    // when it cannot be had now, the day as it was stays, and is asked for again on the next visit
    if (url) await refresh(url).catch(() => undefined);
  };
  return { day, failed: error !== undefined, load };
}

function DayBar({ date, onShift }: { date: string; onShift: (days: number) => void }) {
  const { translate, lang } = useI18n();
  const label = new Intl.DateTimeFormat(lang === 'bn' ? 'bn-BD' : 'en-GB', { weekday: 'long', day: 'numeric', month: 'long' }).format(new Date(`${date}T12:00:00`));
  const arrow = 'press grid size-10 place-items-center rounded-full border bg-card hover:bg-accent';
  return (
    <div className="flex items-center gap-2">
      <button type="button" onClick={() => onShift(-1)} aria-label={translate('planner.before')} className={arrow}>
        <ArrowLeft size={18} />
      </button>
      <p className="min-w-[11rem] text-center text-subhead font-semibold" aria-live="polite">
        {date === today() ? `${translate('planner.today')} · ${label}` : label}
      </p>
      <button type="button" onClick={() => onShift(1)} aria-label={translate('planner.after')} className={arrow}>
        <ChevronRight size={18} />
      </button>
    </div>
  );
}

export default function Planner() {
  const { translate, lang } = useI18n();
  const auth = useAuth();
  const { data: people, error: noPeople } = useResource<Person[]>(auth.status === 'in' ? `/api/v1/me/profiles?lang=${lang}` : null);
  const [picked, setChosen] = useState<number | null>(null);
  const chosen = people?.find((person) => person.id === picked)?.id ?? people?.[0]?.id ?? null;
  const [date, setDate] = useState(today());
  const allowed = feature(auth.me, 'meal_log') > 0;
  useEffect(() => {
    if (auth.status === 'out') navigate('/login?next=%2Fplanner');
  }, [auth.status]);
  const { data: foods } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const { data: plan, loading: planning } = useResource<PersonalPlan>(chosen !== null ? `/api/v1/me/plan?profile=${chosen}&lang=${lang}` : null);
  const { day, failed, load } = useDay(allowed ? chosen : null, date);
  const { meals, fasts, loading, more } = useMeals(plan, day, date);
  const ready = day !== undefined && !planning && !loading;
  const bySlug = useMemo(() => new Map((foods ?? []).map((food) => [food.slug, food])), [foods]);
  const verdicts = useMemo(() => {
    const map = new Map<string, Verdict>();
    (['recommended', 'limit', 'avoid'] as const).forEach((key) => plan?.plan.foods[key].forEach((food) => map.set(food.slug, key)));
    return map;
  }, [plan]);
  if (auth.status === 'in' && noPeople) return <main className="page"><ErrorBox /></main>;
  if (auth.status !== 'in' || people === undefined) return <RouteBones path="/planner" />;
  const add = async (meal: MealTime, food: FoodSearch, grams: number) => {
    try {
      await send(`/api/v1/me/profiles/${chosen}/meals`, 'POST', { food: food.slug, grams, meal, eaten_on: date });
    } catch (failure) {
      toast(translate('planner.failed'), 'bad');
      throw failure;
    }
    await load();
  };
  const remove = async (path: string) => {
    try {
      await send(`/api/v1/me/profiles/${chosen}/meals/${path}`, 'DELETE');
    } catch {
      toast(translate('planner.failed'), 'bad');
    }
    await load();
  };
  const eaten = new Set(day?.entries.map((entry) => entry.food));
  const kcal = day?.meters.find((meter) => meter.key === 'kcal');
  const left = kcal ? kcal.target - kcal.amount : Number.POSITIVE_INFINITY;
  const suggest = (index: number): FoodSearch[] => {
    const pool = (plan?.plan.foods.recommended ?? [])
      .map((food) => bySlug.get(food.slug))
      .filter((food): food is FoodSearch => food !== undefined && !eaten.has(food.slug) && food.macros !== null && (bring(food, 100)?.kcal ?? 0) <= Math.max(60, left));
    const start = pool.length === 0 ? 0 : (index * 4) % pool.length;
    return [...pool.slice(start), ...pool.slice(0, start)].slice(0, 4);
  };
  return (
    <main className="page grid gap-6">
      <PageHead icon={ListChecks} color="var(--mango)" title={translate('planner.title')} lead={translate('planner.lead')}>
        <DayBar date={date} onShift={(days) => setDate((now) => shift(now, days))} />
      </PageHead>
      {people.length === 0 && <EmptyState icon={ListChecks} title={translate('planner.noProfile')} lead={translate('planner.noProfileLead')} primary={{ label: translate('journey.steps.about.action'), href: '/welcome' }} />}
      {people.length > 1 && (
        <div className="flex flex-wrap gap-2" role="group" aria-label={translate('account.profiles')}>
          {people.map((person) => (
            <button key={person.id} type="button" aria-pressed={chosen === person.id} onClick={() => setChosen(person.id)} className={cn('chip press', chosen === person.id && 'chip-on')}>
              {person.name}
            </button>
          ))}
        </div>
      )}
      {people.length > 0 && !allowed && <UpgradeCard text={translate('planner.upgrade')} />}
      {allowed && failed && <ErrorBox />}
      {allowed && chosen !== null && !ready && !failed && <CardsShape count={4} className="lg:grid-cols-2" card="min-h-56" />}
      {allowed && ready && (
        <>
          <DayTotals day={day} />
          <div className="grid items-start gap-5 lg:grid-cols-2">
            {meals.map((meal, index) => (
              <MealCard key={meal} meal={meal} entries={day.entries.filter((entry) => entry.meal === meal)} dishes={day.dishes.filter((dish) => dish.meal === meal)} foods={foods ?? []} verdicts={verdicts} suggestions={suggest(index)} onAdd={add} onRemove={(id) => remove(String(id))} onRemoveDish={(id) => remove(`dishes/${id}`)} />
            ))}
            {more && (
              <button type="button" onClick={more} className="press inline-flex min-h-11 w-fit items-center gap-2 rounded-2xl px-4 py-2 text-start text-subhead font-semibold text-primary hover:bg-primary-soft">
                <Plus size={17} className="shrink-0" /> {fasts ? translate('planner.notFasting') : translate('planner.alsoFasting')}
              </button>
            )}
          </div>
        </>
      )}
    </main>
  );
}
