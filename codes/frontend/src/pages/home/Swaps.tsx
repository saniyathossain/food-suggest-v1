// Swaps that help: today's food that conditions restrict, and the better choices from its own group (the food page's swaps), on a
// melon pane: "Instead of paratha → ruti, oats".
import { ArrowRight, Repeat } from '@/components/icons/page';
import { FoodThumb } from '@/components/FoodRow';
import { RowBone } from '@/components/kit/bones';
import { SectionTitle } from '@/components/kit/section';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { pickForToday } from '@/lib/plan';
import { whyMissing } from '@/lib/refusal';
import { onLink } from '@/lib/router';
import type { FoodDetail, FoodSearch } from '@/lib/types';

export function Swaps({ foods }: { foods: FoodSearch[] }) {
  const { translate, lang } = useI18n();
  // only a food that has better choices: a pane that found none would vanish and pull the page up
  const restricted = foods.filter((food) => food.has_swaps && food.verdicts.some((entry) => entry.verdict === 'avoid' || entry.verdict === 'limit'));
  const food = pickForToday(restricted, 3);
  const { data, error } = useResource<FoodDetail>(food ? endpoints.food(food.slug, lang) : null);
  if (!food) return null;
  if (data && data.swaps.length === 0) return null;
  return (
    <section aria-labelledby="swaps-title" data-fruit="melon" className="juice p-5 sm:p-6">
      <SectionTitle icon={Repeat} id="swaps-title" title={translate('home.swapsTitle')} lead={translate('food.swapsLead')} accent="river" />
      <div className="grid items-center gap-4 md:grid-cols-[minmax(0,1fr)_auto_minmax(0,2fr)]">
        <a href={`/food/${food.slug}`} onClick={onLink} className="surface group flex items-center gap-3 rounded-lg p-2.5">
          <FoodThumb image={food.image} cutout={food.cutout} name={food.name} category={food.category} size="size-12" />
          <span className="grid">
            <small className="text-footnote text-muted-foreground">{translate('home.insteadOf')}</small>
            <strong className="text-headline">{food.name}</strong>
          </span>
        </a>
        <ArrowRight size={22} className="mx-auto rotate-90 text-river md:rotate-0" />
        <ul className="grid gap-3 sm:grid-cols-2">
          {error && <li className="text-callout text-muted-foreground sm:col-span-2">{whyMissing(error, translate)}</li>}
          {!data && !error && [0, 1, 2, 3].map((index) => <li key={index}><RowBone /></li>)}
          {data?.swaps.slice(0, 4).map((swap) => (
            <li key={swap.slug}>
              <a href={`/food/${swap.slug}`} onClick={onLink} className="surface group flex items-center gap-3 rounded-lg p-2.5">
                <FoodThumb image={swap.image} cutout={swap.cutout} name={swap.name} category="" size="size-11" />
                <strong className="text-callout">{swap.name}</strong>
              </a>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}
