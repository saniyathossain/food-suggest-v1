// One meal of a fasting day's menu: its dishes with their pictures, what to go light on, what else would do, and what was left out for
// this person and why.
import { FoodThumb } from '@/components/FoodRow';
import { PairNotes } from '@/components/food/PairNotes';
import { MealIcon } from '@/components/icons';
import { VerdictBadge } from '@/components/Verdict';
import { dishHref } from '@/lib/fastmenu';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { cn } from '@/lib/utils';
import type { Dish, DishBrief, LeftOut, MenuMeal } from '@/lib/types';

/** "Or: guava, pear", each a link of its own. */
export function DishLinks({ label, dishes, className }: Readonly<{ label: string; dishes: DishBrief[]; className?: string }>) {
  return (
    <div className={cn('flex flex-wrap gap-x-2.5 text-footnote', className)}>
      <span>{label}:</span>
      {dishes.map((dish) => (
        <a key={dish.slug} href={dishHref(dish)} onClick={onLink} className="py-0.5 -my-0.5 font-semibold text-foreground transition-colors hover:text-primary">{dish.name}</a>
      ))}
    </div>
  );
}

function DishRow({ dish }: Readonly<{ dish: Dish }>) {
  const { translate, num } = useI18n();
  return (
    <li className="menu-dish">
      {/* the name beside it is the link; the picture only makes it easier to hit */}
      <a href={dishHref(dish)} onClick={onLink} tabIndex={-1} aria-hidden="true">
        <FoodThumb image={dish.image} cutout={dish.cutout} name="" category={dish.category ?? ''} size="size-14" />
      </a>
      <div className="grid min-w-0 content-center gap-0.5">
        <p className="flex flex-wrap items-baseline gap-x-2">
          <a href={dishHref(dish)} onClick={onLink} className="text-callout font-semibold transition-colors hover:text-primary">{dish.name}</a>
          {dish.minutes !== null && dish.minutes > 0 && <span className="text-footnote tabular-nums text-muted-foreground">{num(dish.minutes)} {translate('common.min')}</span>}
          {dish.verdict === 'limit' && <VerdictBadge verdict="limit" />}
        </p>
        {dish.ease.length > 0 && <p className="text-footnote font-medium text-limit-ink">{translate('fastMenu.less', { list: dish.ease.join(', ') })}</p>}
        {dish.swaps.length > 0 && <DishLinks label={translate('fastMenu.or')} dishes={dish.swaps} className="text-muted-foreground" />}
      </div>
    </li>
  );
}

export function LeftOutLine({ items }: Readonly<{ items: LeftOut[] }>) {
  const { translate } = useI18n();
  if (items.length === 0) return null;
  const reason = (item: LeftOut) => (item.allergen ? translate('fastMenu.allergy', { name: translate(`account.allergen.${item.allergen}`) }) : (item.condition ?? ''));
  // foods left out for the same reason share it
  const groups = new Map<string, string[]>();
  for (const item of items) {
    const why = translate('fastMenu.because', { verdict: translate(`verdict.${item.verdict}`), reason: reason(item) });
    groups.set(why, [...(groups.get(why) ?? []), item.name]);
  }
  return (
    <p className="text-footnote text-muted-foreground">
      <b className="font-semibold text-foreground">{translate('fastMenu.leftOut')}:</b> {[...groups].map(([why, names]) => why.replace('{name}', names.join(', '))).join('; ')}
    </p>
  );
}

type Props = Readonly<{ meal: MenuMeal; name: string; when: string; time: string; isNext: boolean }>;

export function MenuMealColumn({ meal, name, when, time, isNext }: Props) {
  const { translate } = useI18n();
  return (
    <li className="menu-meal">
      <header className="grid gap-0.5">
        <div className="flex items-center gap-2">
          <MealIcon slug={meal.slot} size={19} />
          <h3 className="text-headline">{name}</h3>
          {isNext && <span className="tone-soft rounded-full px-2.5 py-0.5 text-caption font-bold [--tone:var(--aubergine)]">{translate('fastMenu.next')}</span>}
          {time && <span className="ml-auto text-callout font-semibold tabular-nums">{time}</span>}
        </div>
        <p className="text-footnote tabular-nums text-muted-foreground">{when}</p>
      </header>
      {meal.dishes.length > 0 ? <ul className="grid content-start">{meal.dishes.map((dish) => <DishRow key={dish.slug} dish={dish} />)}</ul> : <p className="text-subhead">{translate('fastMenu.nothing')}</p>}
      <div className="grid content-end gap-3">
        <PairNotes notes={meal.pair_notes} />
        <LeftOutLine items={meal.left_out} />
      </div>
    </li>
  );
}
