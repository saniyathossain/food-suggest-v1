// The treat day on the plan: one meal a week for a favourite. The server decides what may be offered and which day is next; here a person
// turns it on, picks the day, the meal and the dish, and moves this week's day. Off, it is one line and a button.
import { useState } from 'react';
import { Heading } from '@/components/kit/heading';
import { Cake, Check, Info, Leaf } from '@/components/icons/page';
import { Band, fruitOf } from '@/components/kit/band';
import { SectionTitle } from '@/components/kit/section';
import { toast } from '@/components/kit/toast';
import { FoodThumb } from '@/components/FoodRow';
import { Medal } from '@/components/plan/DoctorFirst';
import { DishLinks, LeftOutLine } from '@/components/plan/MenuMeals';
import { Button } from '@/components/ui/button';
import { Select } from '@/components/ui/input';
import { Label } from '@/components/ui/label';
import { VerdictBadge } from '@/components/Verdict';
import { send } from '@/lib/api';
import { dayWords } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import { onLink } from '@/lib/router';
import { mealName, TREAT_MEALS, weekdayName } from '@/lib/treat';
import type { Bootstrap, TreatDay as Treat, TreatDayInput, TreatMeal, TreatRecipe } from '@/lib/types';

const WEEK = [0, 1, 2, 3, 4, 5, 6];

type Props = Readonly<{ boot: Bootstrap; treat: Treat; person: number; onSaved: () => Promise<void> }>;
type Save = (path: string, method: string, body: unknown) => Promise<void>;

/** Off, or on while a reason to ask a doctor has come up since. */
function Start({ treat, busy, onStart }: Readonly<{ treat: Treat; busy: boolean; onStart: (asked: boolean) => void }>) {
  const { translate } = useI18n();
  const reasons = treat.ask_first.map((item) => item.name ?? translate('account.pregnancyOptions.pregnant')).join(', ');
  if (treat.needs_birth_year) {
    return (
      <div className="surface flex flex-wrap items-center justify-between gap-4 rounded-xl p-5 sm:p-6">
        <p className="max-w-[62ch] text-subhead">{translate('treat.age')}</p>
        <a href="/account" onClick={onLink} className="press main-key inline-flex h-11 items-center rounded-full px-5 text-subhead font-bold">{translate('treat.addAge')}</a>
      </div>
    );
  }
  if (reasons) {
    return (
      <div className="surface flex flex-wrap items-center justify-between gap-4 rounded-xl p-5 sm:p-6">
        <div className="flex min-w-0 flex-1 basis-80 items-start gap-3.5">
          <Medal />
          <div className="grid gap-0.5">
            <Heading icon={Info} className="text-callout font-bold">{translate('treat.askTitle')}</Heading>
            <p className="max-w-[62ch] text-subhead text-muted-foreground">{translate('treat.askLead', { list: reasons })}</p>
          </div>
        </div>
        <Button icon={Check} disabled={busy} onClick={() => onStart(true)}>{translate('treat.asked')}</Button>
      </div>
    );
  }
  return (
    <div className="surface flex flex-wrap items-center justify-between gap-4 rounded-xl p-5 sm:p-6">
      <div className="grid min-w-0 max-w-[62ch] flex-1 basis-80 gap-1 text-subhead">
        <p>{translate('treat.off')}</p>
        {/* not everybody's plan keeps medicines, so the app may not know: it is said to all */}
        <p className="text-muted-foreground">{translate('treat.offAsk')}</p>
      </div>
      <Button disabled={busy} onClick={() => onStart(false)}>{translate('treat.turnOn')}</Button>
    </div>
  );
}

const recipeLink = (recipe: TreatRecipe) => ({ kind: 'recipe' as const, slug: recipe.slug, name: recipe.name });

/** The plate itself: the favourite that leads, or a lighter dish when no favourite can be offered. */
function Plate({ boot, treat }: Readonly<{ boot: Bootstrap; treat: Treat }>) {
  const { translate, lang } = useI18n();
  const dish = treat.plates[0];
  const recipe = treat.lighter[0];
  const day = treat.next && (treat.next.is_today ? translate('treat.today') : dayWords(treat.next.day, lang, 'long'));
  const when = <span className="tabular-nums">{[day, mealName(boot, treat.meal)].filter(Boolean).join(', ')}</span>;
  if (dish) {
    const picture = dish.cutout ? { src: dish.cutout, transparent: true } : dish.image ? { src: dish.image, transparent: false } : null;
    return (
      <Band level={2} fruit={fruitOf(dish.category)} title={dish.name} alt="" picture={picture} category={dish.category} before={when}>
        {dish.verdict === 'limit' && <span className="justify-self-start"><VerdictBadge verdict="limit" /></span>}
        {dish.beside && <DishLinks label={translate('treat.beside')} dishes={[dish.beside]} />}
        {dish.lighter && <DishLinks label={translate('treat.or')} dishes={[recipeLink(dish.lighter)]} />}
      </Band>
    );
  }
  if (!recipe) return <p className="surface rounded-xl p-5 text-subhead sm:p-6">{translate('treat.nothing')}</p>;
  return (
    <Band level={2} fruit="lime" title={recipe.name} alt="" picture={recipe.image ? { src: recipe.image, transparent: false } : null} category="kitchen" before={when}>
      <p className="text-subhead">{translate('treat.noDish')}</p>
      <a href={`/recipe/${recipe.slug}`} onClick={onLink} className="press main-key inline-flex h-11 w-fit items-center rounded-full px-5 text-subhead font-bold">{translate('spotlight.open')}</a>
    </Band>
  );
}

/** Day, meal and dish, and where this one is moved to. */
function Choice({ boot, treat, busy, onChange, onMove, onOff }: Readonly<{ boot: Bootstrap; treat: Treat; busy: boolean; onChange: (patch: Partial<TreatDayInput>) => void; onMove: (day: string) => void; onOff: () => void }>) {
  const { translate, lang } = useI18n();
  const { next } = treat;
  return (
    <div className="surface no-print grid gap-5 rounded-xl p-5 sm:p-6">
      <div className="grid items-start gap-5 md:grid-cols-2 xl:grid-cols-4">
        <div className="grid content-start gap-1.5">
          <Label htmlFor="treat-day">{translate('treat.day')}</Label>
          <Select id="treat-day" aria-label={translate('treat.day')} disabled={busy} value={treat.weekday} onChange={(event) => onChange({ weekday: Number(event.target.value) })}>
            {WEEK.map((day) => <option key={day} value={day}>{weekdayName(day, lang)}</option>)}
          </Select>
        </div>
        <div className="grid content-start gap-1.5">
          <Label htmlFor="treat-meal">{translate('treat.meal')}</Label>
          <Select id="treat-meal" aria-label={translate('treat.meal')} disabled={busy} value={treat.meal} onChange={(event) => onChange({ meal: event.target.value as TreatMeal })}>
            {TREAT_MEALS.map((meal) => <option key={meal} value={meal}>{mealName(boot, meal)}</option>)}
          </Select>
        </div>
        {treat.plates.length > 1 && (
          <div className="grid content-start gap-1.5">
            <Label htmlFor="treat-dish">{translate('treat.dish')}</Label>
            <Select id="treat-dish" as="menu" aria-label={translate('treat.dish')} disabled={busy} value={treat.plates[0]?.slug} onChange={(event) => onChange({ dish: event.target.value })}>
              {treat.plates.map((plate) => <option key={plate.slug} value={plate.slug}>{plate.name}</option>)}
            </Select>
          </div>
        )}
        {next && next.days.length > 1 && (
          <div className="grid content-start gap-1.5">
            <Label htmlFor="treat-move">{translate('treat.move')}</Label>
            <Select id="treat-move" as="menu" searchable={false} aria-label={translate('treat.move')} disabled={busy} value={next.day} onChange={(event) => onMove(event.target.value)}>
              {next.days.map((day) => <option key={day} value={day}>{dayWords(day, lang)}</option>)}
            </Select>
          </div>
        )}
      </div>
      <div className="flex flex-wrap items-center justify-between gap-3">
        <p role="status" className="text-footnote text-muted-foreground">
          {treat.rests_until && translate('treat.rests', { day: dayWords(treat.rests_until, lang) })}
          {!treat.rests_until && next && next.day !== next.regular_day && translate('treat.moved', { day: dayWords(next.regular_day, lang) })}
        </p>
        <Button variant="ghost" disabled={busy} onClick={onOff}>{translate('treat.turnOff')}</Button>
      </div>
    </div>
  );
}

/** What else there is, and what is not offered and why. */
function Rest({ treat }: Readonly<{ treat: Treat }>) {
  const { translate, num } = useI18n();
  // one reason for all is named; several reasons would repeat the same foods and conditions over and over
  const reasons = new Set(treat.unchecked.map((item) => item.conditions.join(', ')));
  const lead = reasons.size === 1 ? translate('treat.uncheckedLead', { list: [...reasons].join('') }) : translate('treat.uncheckedMany');
  // the dish on the band is not told twice
  const lighter = treat.plates.length > 0 ? treat.lighter : treat.lighter.slice(1);
  return (
    <>
      {lighter.length > 0 && (
        <div className="grid gap-2">
          <Heading icon={Leaf}>{translate('treat.lighter')}</Heading>
          <ul className="grid gap-x-6 sm:grid-cols-2 lg:grid-cols-3">
            {lighter.map((recipe) => (
              <li key={recipe.slug} className="menu-dish">
                <a href={`/recipe/${recipe.slug}`} onClick={onLink} tabIndex={-1} aria-hidden="true"><FoodThumb image={recipe.image} cutout={null} name="" category="" size="size-14" /></a>
                <div className="grid min-w-0 content-center gap-0.5">
                  <a href={`/recipe/${recipe.slug}`} onClick={onLink} className="text-callout font-semibold transition-colors hover:text-primary">{recipe.name}</a>
                  <span className="text-footnote tabular-nums text-muted-foreground">{num(recipe.minutes)} {translate('common.min')}</span>
                </div>
              </li>
            ))}
          </ul>
        </div>
      )}
      {(treat.left_out.length > 0 || treat.unchecked.length > 0) && (
        <div className="grid max-w-[80ch] gap-3">
          <LeftOutLine items={treat.left_out} />
          {treat.unchecked.length > 0 && (
            <p className="text-footnote text-muted-foreground">
              <b className="font-semibold text-foreground">{translate('treat.unchecked')}:</b> {lead.replace('{foods}', treat.unchecked.map((item) => item.name).join(', '))}
            </p>
          )}
        </div>
      )}
    </>
  );
}

export function TreatDay({ boot, treat, person, onSaved }: Props) {
  const { translate } = useI18n();
  const [busy, setBusy] = useState(false);
  const save: Save = async (path, method, body) => {
    setBusy(true);
    try {
      await send(`/api/v1/me/profiles/${person}/${path}`, method, body);
      await onSaved();
    } catch (failure) {
      toast(whyRefused(failure, translate), 'bad');
    } finally {
      setBusy(false);
    }
  };
  const choose = (patch: Partial<TreatDayInput>) => save('treat-day', 'PUT', { weekday: treat.weekday, meal: treat.meal, dish: treat.dish, asked: treat.asked, ...patch });
  const isOpen = treat.on && (treat.asked || treat.ask_first.length === 0);
  return (
    <section className="grid gap-5">
      <SectionTitle icon={Cake} id="plan-treat" title={translate('treat.title')} lead={translate('treat.lead')} accent="mango" className="mb-0" />
      {isOpen ? (
        <>
          <Plate boot={boot} treat={treat} />
          <Choice boot={boot} treat={treat} busy={busy} onChange={(patch) => void choose(patch)} onMove={(day) => void save('treat-day/move', 'POST', { day })} onOff={() => void choose({ weekday: null })} />
          <Rest treat={treat} />
        </>
      ) : (
        <Start treat={treat} busy={busy} onStart={(asked) => void choose({ asked })} />
      )}
    </section>
  );
}
