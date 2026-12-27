// "What shall I cook?": say how you feel, and a dish comes that suits it, with its amounts, steps and calories. The server puts it together
// (POST /kitchen/idea) from the admin's ways of cooking and the catalogue's foods, keeps to conditions, allergens and time, and stores nothing.
import { useEffect, useRef } from 'react';
import { Sparkles } from '@/components/icons';
import { CookingPot } from '@/components/icons/page';
import { Choices } from '@/components/idea/Choices';
import { DishStage } from '@/components/idea/DishStage';
import { Moods } from '@/components/idea/Moods';
import { Crumbs } from '@/components/journey/Crumbs';
import { EmptyState } from '@/components/journey/EmptyState';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageHead } from '@/components/kit/pagehead';
import { PaneShape } from '@/components/kit/routebones';
import { DishFacts } from '@/components/maker/DishFacts';
import { DishSum } from '@/components/maker/DishSum';
import { Ingredients } from '@/components/recipe/Ingredients';
import { Steps } from '@/components/recipe/Steps';
import { Tips } from '@/components/recipe/Tips';
import { Disclaimer } from '@/components/Sources';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { freshAsk, MOST_PEOPLE, useIdea, type Cooking } from '@/lib/idea';
import { calm } from '@/lib/router';
import type { Bootstrap, Idea as IdeaData, Moods as MoodsData } from '@/lib/types';

function Dish({ idea, cooking }: Readonly<{ idea: IdeaData; cooking: Cooking }>) {
  const { translate } = useI18n();
  return (
    <>
      <div className="maker idea-result">
        <DishStage idea={idea} isWaiting={cooking.isWaiting} onAnother={() => cooking.roll()} />
        <div className="maker-side"><DishSum figures={idea.figures} /></div>
      </div>
      <Ingredients key={idea.seed} data={idea.recipe} most={MOST_PEOPLE} onPeople={(servings) => cooking.change({ servings })} />
      <Steps data={idea.recipe} />
      <Tips tips={[...idea.recipe.tips, translate('idea.note')]} />
      <DishFacts figures={idea.figures} wide />
    </>
  );
}

export default function Idea({ boot }: Readonly<{ boot: Bootstrap }>) {
  const { translate, lang } = useI18n();
  const cooking = useIdea();
  const { data } = useResource<MoodsData>(endpoints.moods(lang));
  const { ask, idea, isWaiting, isNothing, error, change, roll, again } = cooking;
  const isShowing = useRef(false);
  // on a phone the answer lies below the question: the page goes to it, once for every mood that is chosen
  useEffect(() => {
    if (!idea || !isShowing.current) return;
    isShowing.current = false;
    const stage = document.getElementById('idea-stage');
    if (stage && stage.getBoundingClientRect().top > innerHeight * 0.6) stage.scrollIntoView({ behavior: calm() ? 'auto' : 'smooth', block: 'start' });
  }, [idea]);
  const onMood = (mood: string | null) => {
    isShowing.current = true;
    roll({ mood });
  };
  const onReset = () => change({ ...freshAsk(), conditions: [], allergens: [], budget: null, mood: ask.mood, servings: ask.servings, seed: ask.seed });
  return (
    <main className="page grid grid-cols-[minmax(0,1fr)] gap-6">
      <div>
        <Crumbs trail={[{ href: '/recipes', label: translate('nav.recipes') }]} here={translate('idea.title')} />
        <PageHead icon={Sparkles} title={translate('idea.title')} lead={translate('idea.lead')} color="var(--mango)" />
      </div>
      <section className="surface idea-ask">
        <h2 id="idea-mood" className="text-title-2">{translate('idea.mood')}</h2>
        <Moods moods={data?.moods} chosen={ask.mood} isAsked={ask.seed !== null} onChoose={onMood} />
        <Choices ask={ask} boot={boot} kinds={data?.kinds ?? []} change={change} />
      </section>
      {error !== null && <ErrorBox message={translate('idea.failed')} onRetry={again} />}
      {isWaiting && !idea && <PaneShape className="min-h-80" rows={5} />}
      {isNothing && <EmptyState icon={CookingPot} title={translate('idea.nothing')} lead={translate('idea.nothingLead')} primary={{ label: translate('idea.reset'), onClick: onReset }} />}
      {idea && <Dish idea={idea} cooking={cooking} />}
      <Disclaimer />
    </main>
  );
}
