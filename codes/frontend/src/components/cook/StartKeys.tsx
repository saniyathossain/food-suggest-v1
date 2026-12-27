// The times a step names, each as a key that starts its timer. One that runs already shows that instead of starting twice.
import { Timer } from '@/components/icons/page';
import { useI18n, type Translate } from '@/lib/i18n';
import { isUp, startTimer, useTimers } from '@/lib/timers';
import type { Recipe, StepTimer } from '@/lib/types';
import { cn } from '@/lib/utils';

const HOUR_S = 3600;

/** 90 seconds stay seconds, 20 minutes are minutes, 2 hours are hours. */
function unitOf(seconds: number): { key: 'cook.seconds' | 'cook.minutes' | 'cook.hours'; size: number } {
  if (seconds % 60 !== 0) return { key: 'cook.seconds', size: 1 };
  return seconds % HOUR_S === 0 ? { key: 'cook.hours', size: HOUR_S } : { key: 'cook.minutes', size: 60 };
}

export function spell(seconds: number, translate: Translate): string {
  const { key, size } = unitOf(seconds);
  return translate(key, { n: seconds / size });
}

type Props = Readonly<{ recipe: Pick<Recipe, 'slug' | 'title' | 'timers'>; step: number; large?: boolean }>;

export function StartKeys({ recipe, step, large = false }: Props) {
  const { translate } = useI18n();
  const running = useTimers();
  const mine = recipe.timers.filter((timer) => timer.step === step);
  if (mine.length === 0) return null;
  const isRunning = (timer: StepTimer) => running.some((one) => one.recipe?.slug === recipe.slug && one.step === step && one.total >= timer.seconds * 1000 && one.more === moreOf(timer) && !isUp(one, Date.now()));
  return (
    <div className="flex flex-wrap gap-2">
      {mine.map((timer, index) => {
        const runs = isRunning(timer);
        return (
          <button
            key={index}
            type="button"
            disabled={runs}
            onClick={() => startTimer({ recipe: { slug: recipe.slug, title: recipe.title }, step, total: timer.seconds * 1000, more: moreOf(timer) })}
            className={cn('chip press gap-1.5 disabled:cursor-default', large && 'h-12 px-5 text-callout')}
          >
            <Timer size={large ? 20 : 16} className="text-primary" />
            {runs ? translate('cook.running') : translate('cook.start', { time: spell(timer.seconds, translate) })}
          </button>
        );
      })}
    </div>
  );
}

const moreOf = (timer: StepTimer): number => (timer.most_seconds === null ? 0 : (timer.most_seconds - timer.seconds) * 1000);
