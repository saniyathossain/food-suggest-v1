// The dish that came: its foods on one table, its name, what it takes and why it was chosen, and the ways on: cook it, ask for another, or
// change it by hand in the recipe maker.
import type { CSSProperties } from 'react';
import { KindIcon, RotateCw } from '@/components/icons';
import { Check, ChefHat, Clock, CookingPot, Info, Pencil } from '@/components/icons/page';
import { EatKey } from '@/components/eat/EatKey';
import { FoodThumb } from '@/components/FoodRow';
import { Button } from '@/components/ui/button';
import { buttonClass } from '@/components/ui/button-styles';
import { useDishes } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import { navigate, onLink } from '@/lib/router';
import type { Idea } from '@/lib/types';

/** The first foods are the ones that make the dish; oil and spices follow and are not pictured. */
const PICTURED = 5;

function Table({ idea }: Readonly<{ idea: Idea }>) {
  const foods = idea.figures.parts.filter((part) => part.category !== 'kitchen').slice(0, PICTURED);
  return (
    <ul aria-hidden className="idea-table">
      {foods.map((part, at) => (
        <li key={part.food} style={{ '--i': at } as CSSProperties}>
          <FoodThumb image={part.image} name="" category={part.category} size="idea-food" />
        </li>
      ))}
    </ul>
  );
}

function Facts({ idea }: Readonly<{ idea: Idea }>) {
  const { translate, num } = useI18n();
  const { kind, minutes, difficulty } = idea.recipe;
  return (
    <ul className="flex flex-wrap gap-x-5 gap-y-1.5 text-subhead">
      <li className="flex items-center gap-1.5"><KindIcon kind={kind} size={17} /> {translate(`recipes.kinds.${kind}`)}</li>
      <li className="flex items-center gap-1.5"><Clock size={17} /> {num(minutes)} {translate('recipes.minutes')}</li>
      <li className="flex items-center gap-1.5"><ChefHat size={17} /> {translate(`recipes.difficulty.${difficulty}`)}</li>
    </ul>
  );
}

export function DishStage({ idea, isWaiting, onAnother }: Readonly<{ idea: Idea; isWaiting: boolean; onAnother: () => void }>) {
  const { translate } = useI18n();
  const { add } = useDishes();
  const { recipe } = idea;
  const onKeep = () => {
    add({ ...idea.ask, name: recipe.title, method: recipe.steps.join('\n'), kcal: null });
    navigate('/recipes/make');
  };
  return (
    <section id="idea-stage" aria-labelledby="idea-dish" aria-busy={isWaiting} className="surface idea-dish">
      <div key={idea.seed} className="idea-come">
        <Table idea={idea} />
        <div className="grid gap-3">
          <h2 id="idea-dish" className="text-title-1">{recipe.title}</h2>
          <p className="max-w-[56ch] text-callout text-muted-foreground">{recipe.summary}</p>
          <Facts idea={idea} />
          {idea.why.length > 0 && (
            <ul className="grid gap-1.5 text-subhead">
              {idea.why.map(({ reason, foods }) => <li key={reason} className="flex gap-2"><Check size={17} className="mt-0.5 shrink-0" /> {translate(`idea.why.${reason}`, { list: foods.join(', ') })}</li>)}
            </ul>
          )}
        </div>
      </div>
      <div className="flex flex-wrap gap-2.5">
        <a href="/recipes/idea/cook" onClick={onLink} className={buttonClass('default', 'default')}><CookingPot /> {translate('recipes.cookNow')}</a>
        <Button variant="outline" icon={RotateCw} onClick={onAnother}>{translate('idea.another')}</Button>
        <EatKey variant="ghost" title={recipe.title} eaten={{ name: recipe.title, dish: idea.ask }} />
        <Button variant="ghost" icon={Pencil} onClick={onKeep}>{translate('idea.keep')}</Button>
      </div>
      {idea.without_advice.length > 0 && (
        <p role="status" className="flex gap-2.5 rounded-xl bg-warning-soft p-4 text-subhead text-limit-ink">
          <Info size={18} className="mt-0.5 shrink-0" /> {translate('idea.unjudged', { list: idea.without_advice.join(', ') })}
        </p>
      )}
    </section>
  );
}
