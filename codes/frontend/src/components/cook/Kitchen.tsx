// Cook mode: one step at a time in type that is read from an arm's length, with the times that step names as keys, what goes in close at
// hand, and the screen kept on. Arrow keys turn the steps. The words and amounts are the recipe's; the timers are lib/timers.
import { useEffect, useEffectEvent, useState } from 'react';
import { ArrowLeft, ArrowRight, Check, Leaf, X } from '@/components/icons/page';
import { Basket } from '@/components/cook/Basket';
import { StartKeys } from '@/components/cook/StartKeys';
import { OwnTimer, RunningTimers } from '@/components/cook/Timers';
import { EatKey, type Eaten } from '@/components/eat/EatKey';
import { Button } from '@/components/ui/button';
import { iconButtonClass } from '@/components/ui/button-styles';
import { useAwake } from '@/lib/awake';
import { useI18n } from '@/lib/i18n';
import { navigate, onLink } from '@/lib/router';
import { useTitle } from '@/lib/title';
import type { Recipe } from '@/lib/types';

/** Which step somebody stood at, so a reload in the middle of a dish does not send them to the start. */
function useStep(slug: string, count: number): [number, (step: number) => void] {
  const name = `pathya.cook.${slug}`;
  const [step, setStep] = useState(() => {
    try {
      return Number(sessionStorage.getItem(name)) || 0;
    } catch {
      return 0;
    }
  });
  const go = (next: number) => {
    const at = Math.min(count, Math.max(0, next));
    setStep(at);
    try {
      sessionStorage.setItem(name, String(at));
    } catch {
      // storage blocked: the step lives as long as the page
    }
  };
  return [Math.min(step, count), go];
}

function useArrows(turn: (by: number) => void): void {
  const onKey = useEffectEvent(({ key, target, metaKey, altKey, ctrlKey }: KeyboardEvent) => {
    if (metaKey || altKey || ctrlKey || (target instanceof HTMLElement && target.closest('input, textarea, select, [role=dialog]'))) return;
    if (key === 'ArrowRight') turn(1);
    if (key === 'ArrowLeft') turn(-1);
  });
  // one listener for as long as the page stands: one that is replaced while a key is pressed misses that key
  useEffect(() => {
    const listen = (event: KeyboardEvent) => onKey(event);
    window.addEventListener('keydown', listen);
    return () => window.removeEventListener('keydown', listen);
  }, []);
}

function Ready({ recipe, eaten, onAgain }: Readonly<{ recipe: Recipe; eaten: Eaten | null; onAgain: () => void }>) {
  const { translate } = useI18n();
  return (
    <>
      <span className="cook-ready" aria-hidden><Check size={34} strokeWidth={2.2} /></span>
      <h2 className="text-title-1">{translate('cook.ready')}</h2>
      <p className="text-callout text-muted-foreground">{translate('cook.readyLead', { n: recipe.amounts_for })}</p>
      {recipe.tips.length > 0 && (
        <ul className="grid gap-2.5">
          {recipe.tips.map((tip) => <li key={tip} className="flex gap-2.5 text-subhead"><Leaf size={17} className="mt-0.5 shrink-0" /> {tip}</li>)}
        </ul>
      )}
      <div className="flex flex-wrap gap-2.5">
        {eaten && <EatKey title={recipe.title} eaten={eaten} />}
        <Button variant="ghost" onClick={onAgain}>{translate('cook.again')}</Button>
      </div>
    </>
  );
}

export function Kitchen({ recipe, back, eaten }: Readonly<{ recipe: Recipe; back: string; /** what a meal log is told of this dish; null when it cannot be counted */ eaten: Eaten | null }>) {
  const { translate } = useI18n();
  const count = recipe.steps.length;
  const [step, go] = useStep(recipe.slug, count);
  const [way, setWay] = useState<'on' | 'back'>('on');
  const isAwake = useAwake();
  const turn = (by: number) => {
    setWay(by > 0 ? 'on' : 'back');
    go(step + by);
  };
  useArrows(turn);
  useTitle(recipe.title);
  const isReady = step === count;
  return (
    <main className="page cook">
      <header className="cook-top">
        <a href={back} onClick={onLink} aria-label={translate('cook.close')} title={translate('cook.close')} className={iconButtonClass('md', 'soft')}><X /></a>
        <h1>{recipe.title}</h1>
      </header>
      <div className="cook-way" role="progressbar" aria-label={recipe.title} aria-valuemin={0} aria-valuemax={count} aria-valuenow={step}>
        {recipe.steps.map((words, at) => <i key={words} data-done={at < step || undefined} data-here={at === step || undefined} />)}
      </div>
      <section aria-live="polite" className="surface cook-stage">
        <div key={step} data-way={way} className="cook-step">
          {isReady ? <Ready recipe={recipe} eaten={eaten} onAgain={() => go(0)} /> : (
            <>
              <h2 className="text-subhead font-semibold text-muted-foreground">{translate('recipes.stepOf', { n: step + 1, m: count })}</h2>
              <p className="cook-words">{recipe.steps[step]}</p>
              <StartKeys recipe={recipe} step={step} large />
            </>
          )}
        </div>
      </section>
      <div className="cook-side">
        <RunningTimers />
        <Basket recipe={recipe} />
        <OwnTimer recipe={{ slug: recipe.slug, title: recipe.title }} />
        {isAwake && <p className="px-1 text-footnote text-muted-foreground">{translate('cook.awake')}</p>}
      </div>
      <nav aria-label={translate('recipes.steps')} className="cook-keys">
        <div className="glass glass-dense">
          <Button size="lg" variant="ghost" disabled={step === 0} onClick={() => turn(-1)}><ArrowLeft />{translate('cook.back')}</Button>
          {isReady ? (
            <Button size="lg" onClick={() => navigate(back)}>{translate('cook.toRecipe')}</Button>
          ) : (
            <Button size="lg" onClick={() => turn(1)}>{translate(step === count - 1 ? 'cook.finish' : 'cook.next')}<ArrowRight /></Button>
          )}
        </div>
      </nav>
    </main>
  );
}
