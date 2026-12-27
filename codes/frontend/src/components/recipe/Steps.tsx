// The method as numbered cards, each with a key for the times it names.
import { StartKeys } from '@/components/cook/StartKeys';
import { CookingPot } from '@/components/icons/page';
import { useI18n } from '@/lib/i18n';
import type { Recipe } from '@/lib/types';

export function Steps({ data }: Readonly<{ data: Recipe }>) {
  const { translate, num } = useI18n();
  return (
    <section aria-labelledby="steps-title" className="grid gap-4">
      <h2 id="steps-title" className="flex items-center gap-2.5 text-title-2">
        <span className="tile size-9 rounded-md [--tone:var(--brand)]"><CookingPot size={18} /></span>
        {translate('recipes.steps')}
      </h2>
      <ol className="grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
        {data.steps.map((step, index) => (
          <li key={step} className="surface grid content-start gap-3 rounded-xl p-5">
            <span className="flex items-center justify-between gap-3">
              <span className="text-caption font-semibold text-muted-foreground">{translate('recipes.stepOf', { n: num(index + 1), m: num(data.steps.length) })}</span>
              <span className="grid size-9 place-items-center rounded-full bg-ink text-subhead font-extrabold text-ink-foreground">{num(index + 1)}</span>
            </span>
            <p className="text-callout leading-relaxed">{step}</p>
            <StartKeys recipe={data} step={index} />
          </li>
        ))}
      </ol>
    </section>
  );
}
