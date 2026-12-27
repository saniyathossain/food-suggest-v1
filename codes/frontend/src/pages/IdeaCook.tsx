// Cook mode of the dish that was put together: the same question is asked again, so it is the same dish after a reload too.
import { useEffect } from 'react';
import { Kitchen } from '@/components/cook/Kitchen';
import { ErrorBox } from '@/components/kit/loaderror';
import { RouteBones } from '@/components/kit/routebones';
import { useI18n } from '@/lib/i18n';
import { useIdea } from '@/lib/idea';
import { whyMissing } from '@/lib/refusal';
import { navigate } from '@/lib/router';

const HOME = '/recipes/idea';

export default function IdeaCook() {
  const { translate } = useI18n();
  const { ask, idea, isNothing, error, again } = useIdea();
  const hasNoDish = ask.seed === null || isNothing;
  useEffect(() => {
    if (hasNoDish) navigate(HOME);
  }, [hasNoDish]);
  if (error !== null && !idea) return <main className="page"><ErrorBox message={whyMissing(error, translate)} onRetry={again} /></main>;
  if (!idea) return <RouteBones path="/recipes/idea/cook" />;
  return <Kitchen recipe={idea.recipe} back={HOME} eaten={{ name: idea.recipe.title, dish: idea.ask }} />;
}
