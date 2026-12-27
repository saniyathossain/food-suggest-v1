// One recipe: the dish fills the opening band, its name, summary and facts (kind, time, servings, difficulty) on clear glass over it; how it
// fits each condition; the cooking video (our photo as poster,
// YouTube only when pressed, then a floating mini player when you scroll on); ingredients as tiles you tick off while
// cooking; the method as numbered step cards; tips on a mint card. Nothing here is invented: every value is the recipe's.
import { Heading } from '@/components/kit/heading';
import { Band } from '@/components/kit/band';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageBones } from '@/components/kit/routeskeleton';
import { VideoPlayer } from '@/components/kit/video';
import { ChefHat, Clock, People, Youtube, Stethoscope, CookingPot } from '@/components/icons/page';
import { KindIcon } from '@/components/icons';
import { EatKey } from '@/components/eat/EatKey';
import { FitChips } from '@/components/recipe/FitChips';
import { Ingredients } from '@/components/recipe/Ingredients';
import { RecipeSum } from '@/components/recipe/RecipeSum';
import { Steps } from '@/components/recipe/Steps';
import { Tips } from '@/components/recipe/Tips';
import { buttonClass } from '@/components/ui/button-styles';
import { Disclaimer } from '@/components/Sources';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { whyMissing } from '@/lib/refusal';
import { Crumbs } from '@/components/journey/Crumbs';
import { PlanNext } from '@/components/journey/NextStep';
import { onLink } from '@/lib/router';
import { useServings, withServings } from '@/lib/servings';
import type { Recipe as RecipeData } from '@/lib/types';
import { cn } from '@/lib/utils';
import NotFound from '@/pages/NotFound';

function Fit({ data }: { data: RecipeData }) {
  const { translate } = useI18n();
  if (data.fit.length === 0) return null;
  return (
    <div className="grid gap-2">
      <Heading icon={Stethoscope} as="h2">{translate('recipes.fit')}</Heading>
      <FitChips fit={data.fit} />
    </div>
  );
}

export default function Recipe({ slug }: { slug: string }) {
  const { translate, lang, num } = useI18n();
  const [people, setPeople] = useServings();
  const answer = useResource<RecipeData>(endpoints.recipe(slug, lang, people));
  // while the amounts for more people are on their way the last ones stand
  const { error } = answer;
  const data = answer.data ?? answer.previous;
  if (error?.status === 404) return <NotFound />;
  if (error && !data) return <main className="page"><ErrorBox message={whyMissing(error, translate)} /></main>;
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
          <span className="band-fact"><KindIcon kind={data.kind} size={15} /> {translate(`recipes.kinds.${data.kind}`)}</span>
          <span className="band-fact"><Clock size={15} /> {num(data.minutes)} {translate('recipes.minutes')}</span>
          <span className="band-fact"><People size={15} /> {translate('recipes.serves')} {num(data.servings)}</span>
          <span className="band-fact"><ChefHat size={15} /> {translate(`recipes.difficulty.${data.difficulty}`)}</span>
        </div>
        <p className="text-subhead">
          {[['recipes.prep', data.prep_minutes] as const, ['recipes.cook', data.cook_minutes] as const].filter(([, minutes]) => minutes > 0).map(([word, minutes]) => `${translate(word)} ${num(minutes)} ${translate('recipes.minutes')}`).join(' · ')}
        </p>
        {data.steps.length > 0 && (
          <a href={withServings(`/recipe/${slug}/cook`, people)} onClick={onLink} className={buttonClass('default', 'lg') + ' w-fit'}>
            <CookingPot /> {translate('recipes.cookNow')}
          </a>
        )}
      </Band>
      <div className={cn('grid items-start gap-8', data.figures && 'lg:grid-cols-[minmax(0,1fr)_minmax(20rem,25rem)]')}>
        <Fit data={data} />
        {data.figures && (
          <div className="grid gap-3">
            <RecipeSum figures={data.figures} />
            <EatKey title={data.title} eaten={{ recipe: slug }} className="w-fit" />
          </div>
        )}
      </div>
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
      <Ingredients data={data} onPeople={(next) => setPeople(next === data.servings ? null : next)} />
      <Steps data={data} />
      <Tips tips={data.tips} />
      <PlanNext kind="recipe" />
      <Disclaimer />
    </main>
  );
}
