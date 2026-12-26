// One recipe: the dish fills the opening band, its name, summary and facts (kind, time, servings, difficulty) on clear glass over it; how it
// fits each condition; the cooking video (our photo as poster,
// YouTube only when pressed, then a floating mini player when you scroll on); ingredients as tiles you tick off while
// cooking; the method as numbered step cards; tips on a mint card. Nothing here is invented: every value is the recipe's.
import { useState } from 'react';
import { Band } from '@/components/kit/band';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageBones } from '@/components/kit/routeskeleton';
import { VideoPlayer } from '@/components/kit/video';
import { Check, ChefHat, Clock, Leaf, ListChecks, People, Youtube } from '@/components/icons/page';
import { Utensils } from '@/components/icons';
import { Disclaimer } from '@/components/Sources';
import { VerdictBadge } from '@/components/Verdict';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { whyMissing } from '@/lib/refusal';
import { usePrefs } from '@/lib/prefs';
import { Crumbs } from '@/components/journey/Crumbs';
import { PlanNext } from '@/components/journey/NextStep';
import { onLink } from '@/lib/router';
import type { Recipe as RecipeData } from '@/lib/types';
import { cn } from '@/lib/utils';
import NotFound from '@/pages/NotFound';


function Fit({ data }: { data: RecipeData }) {
  const { translate } = useI18n();
  const { profile } = usePrefs();
  const mine = profile?.conditions ?? [];
  if (data.fit.length === 0) return null;
  const ordered = [...data.fit].sort((left, right) => Number(mine.includes(right.condition.slug)) - Number(mine.includes(left.condition.slug)));
  return (
    <div className="grid gap-2">
      <h2 className="text-headline">{translate('recipes.fit')}</h2>
      <ul className="flex flex-wrap gap-1.5">
        {ordered.map((entry) => (
          <li key={entry.condition.slug} className={cn('inline-flex items-center gap-2 rounded-full border py-1 pl-3 pr-1 text-footnote font-semibold', mine.includes(entry.condition.slug) ? 'border-transparent bg-primary-soft' : 'bg-card')} title={entry.verdict !== 'recommended' && entry.verdict !== 'ok' ? `${translate('recipes.because')} ${entry.because}` : undefined}>
            {entry.condition.name} <VerdictBadge verdict={entry.verdict} />
          </li>
        ))}
      </ul>
    </div>
  );
}

function Ingredients({ data }: { data: RecipeData }) {
  const { translate, num } = useI18n();
  const [done, setDone] = useState<number[]>([]);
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
              {item.food && (
                <a href={`/food/${item.food}`} onClick={onLink} className="mt-1 inline-block px-1 justify-self-start py-1 text-caption font-semibold text-primary">
                  {item.food_name ?? item.item}
                </a>
              )}
            </li>
          );
        })}
      </ul>
    </section>
  );
}

function Steps({ data }: { data: RecipeData }) {
  const { translate, num } = useI18n();
  return (
    <section aria-labelledby="steps-title" className="grid gap-4">
      <h2 id="steps-title" className="flex items-center gap-2.5 text-title-2">
        <span className="tile size-9 rounded-md [--tone:var(--brand)]"><Utensils size={18} /></span>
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
          </li>
        ))}
      </ol>
    </section>
  );
}

export default function Recipe({ slug }: { slug: string }) {
  const { translate, lang, num } = useI18n();
  const { data, error } = useResource<RecipeData>(endpoints.recipe(slug, lang));
  if (error?.status === 404) return <NotFound />;
  if (error) return <main className="page"><ErrorBox message={whyMissing(error, translate)} /></main>;
  if (!data) return <PageBones shape="recipe" />;
  return (
    <main className="page grid grid-cols-[minmax(0,1fr)] gap-10">
      <Crumbs trail={[{ href: '/recipes', label: translate('nav.recipes') }]} here={data.title} />
      <Band
        fruit="mango"
        title={data.title}
        picture={data.image ? { src: data.image, transparent: false } : null}
      >
        <p className="max-w-[56ch] text-callout">{data.summary}</p>
        <div className="flex flex-wrap gap-1.5">
          <span className="band-fact"><Utensils size={15} /> {translate(`recipes.kinds.${data.kind}`)}</span>
          <span className="band-fact"><Clock size={15} /> {num(data.minutes)} {translate('recipes.minutes')}</span>
          <span className="band-fact"><People size={15} /> {translate('recipes.serves')} {num(data.servings)}</span>
          <span className="band-fact"><ChefHat size={15} /> {translate(`recipes.difficulty.${data.difficulty}`)}</span>
        </div>
        <p className="text-subhead">
          {translate('recipes.prep')} {num(data.prep_minutes)} {translate('recipes.minutes')} · {translate('recipes.cook')} {num(data.cook_minutes)} {translate('recipes.minutes')}
        </p>
      </Band>
      <Fit data={data} />
      {data.video_url && (
        <section aria-labelledby="video-title" className="grid gap-4 lg:grid-cols-[minmax(0,1.6fr)_minmax(0,1fr)] lg:items-start lg:gap-8">
          <VideoPlayer url={data.video_url} title={data.title} channel={data.video_channel} poster={data.image} />
          <div className="order-first grid content-start gap-2 lg:order-none lg:gap-3 lg:pt-2">
            <h2 id="video-title" className="flex items-center gap-2.5 text-title-2">
              <span className="tile size-9 rounded-md [--tone:var(--brand)]"><Youtube size={18} /></span>
              {translate('video.label')}
            </h2>
            <p className="text-subhead text-muted-foreground">{translate('video.note')}</p>
          </div>
        </section>
      )}
      <Ingredients data={data} />
      <Steps data={data} />
      {data.tips.length > 0 && (
        <section aria-labelledby="tips-title" className="pastel grid gap-3 p-6 [--tile:var(--tint-mint)] sm:p-7">
          <h2 id="tips-title" className="flex items-center gap-2 text-title-3">
            <Leaf size={20} /> {translate('recipes.tips')}
          </h2>
          <ul className="grid gap-2.5 sm:grid-cols-2">
            {data.tips.map((tip) => (
              <li key={tip} className="flex gap-2.5 text-subhead">
                <Check size={17} className="mt-0.5 shrink-0" /> {tip}
              </li>
            ))}
          </ul>
        </section>
      )}
      <PlanNext kind="recipe" />
      <Disclaimer />
    </main>
  );
}
