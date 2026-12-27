// What to eat during the fast: the next three meals from now, or all of one fast with the arrows, and what belongs only to now and then.
// The server chose every dish for this person (plan.menu); times come from the person's place and are left out without one.
import { useState } from 'react';
import { Heading } from '@/components/kit/heading';
import { FoodThumb } from '@/components/FoodRow';
import { Utensils } from '@/components/icons';
import { ArrowLeft, ArrowRight, Cake } from '@/components/icons/page';
import { SectionTitle } from '@/components/kit/section';
import { DishLinks, MenuMealColumn } from '@/components/plan/MenuMeals';
import { Button } from '@/components/ui/button';
import { IconButton } from '@/components/ui/icon-button';
import { dayWords } from '@/lib/fasting';
import { mealOf } from '@/lib/fastmenu';
import { clock, useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { DietMode, FastMenu as Menu, Fasting, MenuStep } from '@/lib/types';

type Props = Readonly<{ menu: Menu; mode: DietMode; fasting: Fasting | null | undefined }>;

function Treats({ menu }: Readonly<{ menu: Menu }>) {
  const { translate } = useI18n();
  if (menu.treats.length === 0) return null;
  return (
    <section aria-labelledby="menu-treats" data-fruit="papaya" className="juice menu-treats">
      <div className="grid gap-1">
        <Heading icon={Cake} id="menu-treats">{translate('fastMenu.treats')}</Heading>
        <p className="text-subhead">{translate('fastMenu.treatsLead')}</p>
      </div>
      <ul>
        {menu.treats.map((treat) => (
          <li key={treat.slug} className="menu-dish">
            <FoodThumb image={treat.image} cutout={treat.cutout} name="" category={treat.category} size="size-14" />
            <div className="grid min-w-0 content-start gap-0.5">
              <a href={`/food/${treat.slug}`} onClick={onLink} className="w-fit text-callout font-semibold">{treat.name}</a>
              <p className="text-footnote">{treat.note}</p>
              <DishLinks label={translate('fastMenu.instead')} dishes={[treat.swap]} />
            </div>
          </li>
        ))}
      </ul>
    </section>
  );
}

export function FastMenu({ menu, mode, fasting }: Props) {
  const { translate, lang, num } = useI18n();
  // null = the next meals from now, which may belong to two fasts
  const [number, setNumber] = useState<number | null>(null);
  const first = menu.next[0];
  const base = first?.number ?? menu.days;
  const isWhole = first === undefined || first.slot === mode.slots[0]?.slug;
  const whole = (of: number): MenuStep[] => mode.slots.map((slot) => ({ slot: slot.slug, number: of }));
  // weeks before the first fast nothing is "next" yet: the first day is shown as what is to come
  const isOn = typeof fasting?.today === 'number';
  const steps = number === null && first ? menu.next : whole(number ?? base);
  // from "next meals" one step back first shows today's fast as a whole, when part of it has passed
  const before = number === null ? (isWhole ? base - 1 : base) : number - 1;
  const after = (number ?? base) + 1;
  const dayOf = (step: MenuStep) => fasting?.days.find((day) => day.number === step.number);
  const timeOf = (step: MenuStep): string => {
    const day = dayOf(step);
    const time = step.slot === 'sehri' ? day?.sehri_ends : step.slot === 'iftar' ? day?.iftar : null;
    return time ? clock(time, lang) : '';
  };
  const fastWords = (step: MenuStep) => [translate('fastTimes.fast', { n: num(step.number) }), dayOf(step) && dayWords(dayOf(step)?.day ?? '', lang)].filter(Boolean).join(', ');
  return (
    <section className="grid gap-5">
      <SectionTitle icon={Utensils} id="plan-menu" title={translate('fastMenu.title')} lead={translate('fastMenu.lead')} accent="saffron" className="mb-0" />
      <div className="flex flex-wrap items-center gap-2">
        <div className="no-print flex gap-1">
          <IconButton icon={ArrowLeft} label={translate('fastMenu.before')} size="md" tone="soft" disabled={before < 1} onClick={() => setNumber(before)} />
          <IconButton icon={ArrowRight} label={translate('fastMenu.after')} size="md" tone="soft" disabled={after > menu.days} onClick={() => setNumber(after)} />
        </div>
        <p role="status" className="text-callout font-semibold tabular-nums">{number !== null ? fastWords({ slot: '', number }) : isOn ? translate('fastMenu.nextMeals') : translate('fastMenu.firstDay')}</p>
        {number !== null && first && <Button variant="ghost" className="no-print" onClick={() => setNumber(null)}>{isOn ? translate('fastMenu.showNext') : translate('fastMenu.firstDay')}</Button>}
      </div>
      <ul className="surface menu-meals">
        {steps.map((step) => {
          const meal = mealOf(menu, step);
          if (!meal) return null;
          const name = mode.slots.find((slot) => slot.slug === step.slot)?.name ?? step.slot;
          return <MenuMealColumn key={`${step.slot}-${step.number}`} meal={meal} name={name} when={fastWords(step)} time={timeOf(step)} isNext={isOn && step.slot === first?.slot && step.number === first.number} />;
        })}
      </ul>
      <Treats menu={menu} />
    </section>
  );
}
