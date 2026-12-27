// The personal day plan (signed in): built on the server from the chosen profile (self or family) and shaped by the tier.
// Shows who it is for, the way of eating with its timeline, the day's meals with other plates, the food rules (avoid · go
// easy · eat more), medicine checks, when to eat, habits, notes and sources. What the tier held back is said plainly, with
// the way to upgrade. Signed out: an invitation to sign in. No profile yet: the welcome steps.
import { useEffect, useState } from 'react';
import { UpgradeCard } from '@/components/account/Upgrade';
import { CalendarClock, Clock, HeartHandshake, ListChecks, Pencil, Pill, Printer, Repeat, StickyNote } from '@/components/icons/page';
import { KeyRound, UserRound } from '@/components/icons';
import { ErrorBox } from '@/components/kit/loaderror';
import { PlanShape, RouteBones } from '@/components/kit/routebones';
import { PageDock } from '@/components/kit/dock';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { ModePanel } from '@/components/mode/ModePanel';
import { ModePicker } from '@/components/mode/ModePicker';
import { Alternatives } from '@/components/plan/Alternatives';
import { DoctorFirst } from '@/components/plan/DoctorFirst';
import { FastMenu } from '@/components/plan/FastMenu';
import { FastTimes } from '@/components/plan/FastTimes';
import { DayHeader } from '@/components/plan/DayHeader';
import { TreatDay } from '@/components/plan/TreatDay';
import { Medication } from '@/components/plan/Medication';
import { PlanFoods, PlanMeals, ProfileBar } from '@/components/PlanParts';
import { Fineprint } from '@/components/Sources';
import { HabitGrid, TimingList } from '@/components/Timing';
import { Button } from '@/components/ui/button';
import { buttonClass } from '@/components/ui/button-styles';
import { refresh, send, useResource } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { type PlaceRules, useFasting } from '@/lib/fasting';
import { markPlanSeen } from '@/lib/firstrun';
import { useI18n } from '@/lib/i18n';
import { whyMissing, whyRefused } from '@/lib/refusal';
import { readPrefs, setPrefs } from '@/lib/prefs';
import { personInput } from '@/lib/person';
import { navigate, onLink } from '@/lib/router';
import { cn } from '@/lib/utils';
import type { Bootstrap, Person, PersonInput, PersonalPlan, Plan as PlanData } from '@/lib/types';

function SignInFirst() {
  const { translate } = useI18n();
  return (
    <main className="page grid min-h-[60dvh] place-items-center">
      <section className="surface grid max-w-lg gap-4 rounded-xl p-7 text-center">
        <span className="tone-soft mx-auto grid size-14 place-items-center rounded-2xl [--tone:var(--brand)]">
          <KeyRound size={26} />
        </span>
        <h1 className="text-title-1 font-bold">{translate('auth.needed')}</h1>
        <p className="text-subhead text-muted-foreground">{translate('auth.neededLead')}</p>
        <div className="flex flex-wrap justify-center gap-2">
          <Button onClick={() => navigate('/login?next=/plan')}>{translate('auth.signIn')}</Button>
          <Button variant="outline" onClick={() => navigate('/register')}>{translate('auth.signUp')}</Button>
        </div>
      </section>
    </main>
  );
}

function Limited({ plan }: { plan: PersonalPlan }) {
  const { translate, num } = useI18n();
  const lines = [
    plan.limited.conditions.length > 0 && translate('tiers.limitedConditions', { list: plan.limited.conditions.join(', ') }),
    plan.limited.suggestions > 0 && translate('tiers.limitedSuggestions', { n: num(plan.limited.suggestions) }),
    plan.limited.mode && translate('tiers.limitedMode'),
    plan.limited.treat_day && translate('tiers.limitedTreat'),
    plan.limited.medicines && translate('tiers.limitedMedicines'),
  ].filter(Boolean) as string[];
  if (lines.length === 0) return null;
  return <UpgradeCard text={`${translate('tiers.limited')}: ${lines.join(' ')}`} />;
}

type BodyProps = { boot: Bootstrap; data: PlanData; plan: PersonalPlan; fullName: string; ask: PlaceRules; saving: boolean; onReload: () => Promise<void>; onChange: (patch: Partial<PersonInput>) => void };

function Body({ boot, data, plan, fullName, ask, saving, onReload, onChange }: BodyProps) {
  const { translate, num } = useI18n();
  const fasts = data.mode?.kind === 'religious_fast';
  const { data: fasting, error: timesError } = useFasting(ask, fasts);
  const hasConditions = data.profile.conditions.length > 0;
  const mode = data.mode;
  const insight = hasConditions ? [
      translate('insight.plan', { 0: num(data.foods.avoid.length), 1: num(data.foods.limit.length), 2: num(data.foods.recommended.length), 3: data.foods.recommended.slice(0, 3).map((food) => food.name).join(', ') }),
      data.foods.recommended.concat(data.foods.limit, data.foods.avoid).some((food) => food.conflict) ? translate('insight.conflict') : '',
    ]
      .filter(Boolean)
      .join(' ') : undefined;
  // a fasting mode has its own meals (sehri, iftar…): the everyday meal cards would contradict it
  const ownMeals = (mode?.slots.length ?? 0) > 0;
  const everyday = data.meals.map((meal) => ({ slug: meal.slug, name: meal.name, time: meal.time, moment: '', note: '' }));
  // clock-time rules belong to everyday eating; a fasting mode keeps only the "any time" ones and brings its own times
  const timed = (items: PlanData['timing']['do']) => (ownMeals ? items.filter((item) => item.time === null) : items);
  return (
    <div className="grid grid-cols-[minmax(0,1fr)] gap-10 lg:gap-12">
      <div className="grid gap-4">
        <DayHeader name={fullName.split(' ')[0] ?? ''} data={data} insight={insight} fasting={fasting} />
        <ProfileBar boot={boot} data={data} />
      </div>
      <DoctorFirst plan={plan} name={fullName} />
      <Limited plan={plan} />
      {fasts && <FastTimes fasting={fasting} failed={timesError !== undefined} place={ask.place} saving={saving} onPlace={(code) => onChange({ place: code })} />}
      {mode && data.menu && <FastMenu key={plan.profile_id} menu={data.menu} mode={mode} fasting={fasting} />}
      {mode && (
        <section className="grid gap-5">
          <SectionTitle icon={Clock} id="plan-mode" title={translate('modes.title')} lead={translate('modes.lead')} accent="aubergine" />
          <ModePicker modes={boot.modes} value={mode.slug} onChange={(slug) => onChange({ mode: slug })} />
          <ModePanel mode={mode} everyday={everyday} />
        </section>
      )}
      {!ownMeals && (
        <section className="grid gap-6">
          <SectionTitle icon={CalendarClock} id="plan-day" title={translate('plan.day')} accent="saffron" />
          <PlanMeals data={data} />
          {plan.alternatives.some((row) => row.options.length > 1) && (
            <div className="grid gap-3">
              <h3 className="flex items-center gap-2 text-headline">
                <Repeat size={18} /> {translate('alternatives.title')}
              </h3>
              <Alternatives plan={plan} />
            </div>
          )}
        </section>
      )}
      {plan.treat && <TreatDay key={`treat-${plan.profile_id}`} boot={boot} treat={plan.treat} person={plan.profile_id} onSaved={onReload} />}
      {hasConditions && (
        <section>
          <SectionTitle icon={ListChecks} id="plan-foods" title={translate('plan.foods')} accent="leaf" />
          <PlanFoods data={data} />
        </section>
      )}
      {plan.medication && (
        <section>
          <SectionTitle icon={Pill} id="plan-checks" title={translate('meds.checks')} accent="river" />
          <Medication report={plan.medication} />
          <a href="/medicines?part=mine" onClick={onLink} className={cn(buttonClass('outline'), 'mt-5')}>{translate('library.open')}</a>
        </section>
      )}
      <section>
        <SectionTitle icon={Clock} id="plan-when" title={translate('plan.when')} accent="river" />
        <div className="grid gap-6 lg:grid-cols-2">
          <TimingList items={timed(data.timing.do)} showCondition />
          <TimingList items={timed(data.timing.dont)} showCondition />
        </div>
      </section>
      <section>
        <SectionTitle icon={HeartHandshake} id="plan-habits" title={translate('plan.habits')} accent="coral" />
        <HabitGrid items={data.habits} />
      </section>
      {data.notes.length > 0 && (
        <section className="tone-ground rounded-2xl p-6 [--tone:var(--aubergine)] sm:p-8">
          <SectionTitle icon={StickyNote} title={translate('plan.notes')} accent="aubergine" />
          <ul className="grid list-disc gap-2 pl-5 text-callout marker:text-aubergine">
            {data.notes.map((note) => (
              <li key={note}>{note}</li>
            ))}
          </ul>
        </section>
      )}
      <Fineprint items={data.sources} />
      <PageDock
        parts={[
          { id: 'plan-times', label: translate('fastTimes.title') },
          { id: 'plan-menu', label: translate('fastMenu.title') },
          { id: 'plan-mode', label: translate('modes.title') },
          { id: 'plan-day', label: translate('plan.day') },
          { id: 'plan-treat', label: translate('treat.title') },
          { id: 'plan-foods', label: translate('plan.foods') },
          { id: 'plan-checks', label: translate('meds.checks') },
          { id: 'plan-when', label: translate('plan.when') },
          { id: 'plan-habits', label: translate('plan.habits') },
        ]}
      />
    </div>
  );
}

export default function Plan({ boot }: { boot: Bootstrap }) {
  const { translate, lang } = useI18n();
  const auth = useAuth();
  const profilesUrl = `/api/v1/me/profiles?lang=${lang}`;
  const { data: people, error: noPeople } = useResource<Person[]>(auth.status === 'in' ? profilesUrl : null);
  const [chosen, setChosen] = useState<number | null>(null);
  // the first person's plan is the one Today shows, so it is often here already; another person's never stands under the wrong name
  const picked = people?.find((row) => row.id === chosen);
  const planUrl = `/api/v1/me/plan?${picked ? `profile=${picked.id}&` : ''}lang=${lang}`;
  const { data: plan, error: noPlan } = useResource<PersonalPlan>(auth.status === 'in' ? planUrl : null);
  const [saving, setSaving] = useState(false);
  const load = async () => {
    await Promise.all([refresh(profilesUrl), refresh(planUrl)]);
  };
  useEffect(() => {
    if (plan) markPlanSeen();
  }, [plan]);
  const empty = people?.length === 0;
  useEffect(() => {
    if (empty) navigate('/welcome');
  }, [empty]);
  if (auth.status === 'loading' || empty) return <RouteBones path="/plan" />;
  if (auth.status === 'out') return <SignInFirst />;
  const person = picked ?? people?.find((row) => row.id === plan?.profile_id) ?? people?.[0];
  // an account with nobody in it has no plan either; that is not an error
  const error = noPeople ?? (people ? noPlan : undefined);
  const change = async (patch: Partial<PersonInput>) => {
    if (!person) return;
    setSaving(true);
    try {
      await send(`/api/v1/me/profiles/${person.id}`, 'PUT', { ...personInput(person), ...patch });
      // the meal island reads the way of eating from this device's own profile
      const { profile } = readPrefs();
      if (patch.mode && profile) setPrefs({ profile: { ...profile, mode: patch.mode } });
      await load();
    } catch (failure) {
      toast(whyRefused(failure, translate), 'bad');
    } finally {
      setSaving(false);
    }
  };
  return (
    <main className="page">
      <div className="mb-5 flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="sr-only">{translate('plan.title')}</h1>
          {people && people.length > 1 && (
            <div className="mt-3 flex flex-wrap gap-2">
              {people.map((row) => (
                <button key={row.id} type="button" aria-pressed={row.id === person?.id} onClick={() => setChosen(row.id)} className="chip press gap-1.5">
                  <UserRound size={15} /> {row.name}
                </button>
              ))}
            </div>
          )}
        </div>
        <div className="no-print flex gap-2">
          <a href="/account" onClick={onLink} className="inline-flex h-11 items-center gap-2 rounded-full border px-5 text-subhead font-semibold">
            <Pencil size={17} /> {translate('profile.edit')}
          </a>
          <Button variant="outline" icon={Printer} onClick={() => window.print()}>
            {translate('plan.print')}
          </Button>
        </div>
      </div>
      {error && <ErrorBox message={whyMissing(error, translate)} />}
      {!plan && !error && <PlanShape />}
      {plan && <Body boot={boot} data={plan.plan} plan={plan} fullName={person?.name ?? auth.me?.name ?? ''} ask={{ place: person?.place ?? '', method: person?.time_method ?? null, night: person?.night ?? null }} saving={saving} onReload={load} onChange={(patch) => void change(patch)} />}
    </main>
  );
}
