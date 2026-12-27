// What goes in, for as many people as eat: tiles that are ticked off while cooking, each with the way to its food.
import { useState } from 'react';
import { Check, ListChecks } from '@/components/icons/page';
import { Counter } from '@/components/kit/counter';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { MOST_SERVINGS } from '@/lib/servings';
import type { Recipe } from '@/lib/types';
import { cn } from '@/lib/utils';

export function Ingredients({ data, onPeople, most = MOST_SERVINGS }: Readonly<{ data: Recipe; onPeople: (people: number) => void; most?: number }>) {
  const { translate, num } = useI18n();
  const [done, setDone] = useState<number[]>([]);
  // every tile as high as the next, also the one of a thing that has no page (water)
  const hasLinks = data.ingredients.some((item) => item.food);
  const flip = (index: number) => setDone((now) => (now.includes(index) ? now.filter((item) => item !== index) : [...now, index]));
  return (
    <section aria-labelledby="ingredients-title" className="grid gap-4">
      <div className="flex flex-wrap items-end justify-between gap-2">
        <h2 id="ingredients-title" className="flex items-center gap-2.5 text-title-2">
          <span className="tile size-9 rounded-md [--tone:var(--brand)]"><ListChecks size={18} /></span>
          {translate('recipes.ingredients')}
        </h2>
        <p className="text-footnote font-semibold text-muted-foreground" aria-live="polite">
          {translate('recipes.ticked', { n: num(done.length), m: num(data.ingredients.length) })}
        </p>
      </div>
      <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
        <Counter value={data.amounts_for} min={1} max={most} label={translate('recipes.serves')} onChange={onPeople} />
        <p className="min-w-0 flex-1 basis-56 text-subhead">
          <span className="font-semibold">{translate('cook.forPeople', { n: data.amounts_for })}</span>
          {data.amounts_for !== data.servings && <span className="text-muted-foreground"> {translate('cook.timesStay')}</span>}
        </p>
      </div>
      <ul className="grid grid-cols-2 gap-2.5 sm:grid-cols-3 lg:grid-cols-4">
        {data.ingredients.map((item, index) => {
          const ticked = done.includes(index);
          return (
            <li key={`${item.item}${index}`} className="grid grid-rows-[1fr_auto] content-start">
              <button type="button" role="checkbox" aria-checked={ticked} onClick={() => flip(index)} className={cn('press grid w-full cursor-pointer content-start gap-3 rounded-lg border p-3.5 text-left transition-colors', ticked ? 'border-transparent bg-[var(--tint-mint)] text-[var(--tint-ink)]' : 'bg-card hover:border-foreground/25')}>
                <span className={cn('grid size-6 place-items-center rounded-full border-2 transition-colors', ticked ? 'border-foreground bg-ink text-ink-foreground' : 'border-border')}>
                  {ticked && <Check size={13} strokeWidth={2.4} />}
                </span>
                <span className="grid gap-0.5">
                  <strong className={cn('text-callout font-bold', ticked && 'line-through decoration-2')}>{item.amount}</strong>
                  <span className="text-footnote text-muted-foreground">{item.item}</span>
                </span>
              </button>
              {item.food ? (
                <a href={`/food/${item.food}`} onClick={onLink} className="mt-1 inline-block px-1 justify-self-start py-1 text-caption font-semibold text-primary">
                  {item.food_name ?? item.item}
                </a>
              ) : (
                hasLinks && <span aria-hidden="true" className="mt-1 py-1 text-caption">{'\u00a0'}</span>
              )}
            </li>
          );
        })}
      </ul>
    </section>
  );
}
