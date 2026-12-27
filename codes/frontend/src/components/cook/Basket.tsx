// What goes in, close at hand while cooking: a row for each with its amount, ticked off as it goes into the pot.
import { useState } from 'react';
import { Check, ListChecks } from '@/components/icons/page';
import { Heading } from '@/components/kit/heading';
import { useI18n } from '@/lib/i18n';
import type { Recipe } from '@/lib/types';

export function Basket({ recipe }: Readonly<{ recipe: Recipe }>) {
  const { translate } = useI18n();
  const [done, setDone] = useState<ReadonlySet<number>>(new Set());
  const flip = (at: number) =>
    setDone((now) => {
      const next = new Set(now);
      if (!next.delete(at)) next.add(at);
      return next;
    });
  return (
    <section className="surface cook-basket">
      <div className="flex items-baseline justify-between gap-3">
        <Heading icon={ListChecks} as="h2">{translate('recipes.ingredients')}</Heading>
        <span className="text-footnote tabular-nums text-muted-foreground">{translate('cook.forPeople', { n: recipe.amounts_for })}</span>
      </div>
      <ul>
        {recipe.ingredients.map((part, at) => (
          <li key={`${part.item}${at}`}>
            <button type="button" role="checkbox" aria-checked={done.has(at)} onClick={() => flip(at)} className="cook-part">
              <i aria-hidden>{done.has(at) && <Check size={14} strokeWidth={2.4} />}</i>
              <span>{part.item}</span>
              <b>{part.amount}</b>
            </button>
          </li>
        ))}
      </ul>
    </section>
  );
}
