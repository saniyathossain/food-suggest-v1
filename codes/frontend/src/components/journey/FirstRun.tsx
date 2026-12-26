// The guided first run, on Today for a member whose set-up is not finished: four steps (account, about you, conditions, your first
// plan) with the current one lit and one button for it. It reads the account's own state (no profile yet → step 2, a profile without
// conditions → step 3, both → step 4 until the plan has been opened), and the reader can put it away.
import { Bones } from '@/components/kit/ink';
import { FirstRunShape } from '@/components/kit/routebones';
import { useState } from 'react';
import { ArrowRight, Check } from '@/components/icons/page';
import { buttonClass } from '@/components/ui/button-styles';
import { checklistHidden, hideChecklist, markPlanSeen, planSeen } from '@/lib/firstrun';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { PersonalPlan } from '@/lib/types';
import { cn } from '@/lib/utils';

type Step = { key: 'account' | 'about' | 'conditions' | 'plan'; done: boolean };

export function FirstRun({ plan, noProfile }: { plan: PersonalPlan | undefined; noProfile: boolean }) {
  const { translate, words, num } = useI18n();
  const [hidden, setHidden] = useState(checklistHidden);
  const known = plan !== undefined || noProfile;
  if (hidden) return null;
  // its place is held while the plan is asked for, unless this device knows the steps are behind the reader
  if (!known) return planSeen() ? null : <Bones><FirstRunShape /></Bones>;
  const hasProfile = plan !== undefined;
  const hasConditions = (plan?.plan.profile.conditions.length ?? 0) > 0;
  const steps: Step[] = [
    { key: 'account', done: true },
    { key: 'about', done: hasProfile },
    { key: 'conditions', done: hasConditions },
    { key: 'plan', done: hasProfile && hasConditions && planSeen() },
  ];
  const current = steps.findIndex((step) => !step.done);
  if (current === -1) return null;
  const step = steps[current];
  if (!step) return null;
  const copy = words.journey.steps[step.key];
  const to = step.key === 'plan' ? '/plan' : '/welcome';
  const finished = steps.filter((item) => item.done).length;
  return (
    <section aria-labelledby="first-run-title" className="first-run surface grid gap-4 rounded-xl p-5 xl:grid-cols-[auto_minmax(0,1fr)_auto] xl:items-center xl:gap-6">
      <header className="flex flex-wrap items-center justify-between gap-3">
        <h2 id="first-run-title" className="text-title-3 font-bold">
          {translate('journey.firstTitle')}
        </h2>
        <p className="rounded-full bg-primary-soft px-3 py-1 text-footnote font-bold text-primary tabular-nums">
          {translate('journey.progress', { done: num(finished), total: num(steps.length) })}
        </p>
      </header>
      <ol className="grid gap-2 sm:grid-cols-4">
        {steps.map((item, index) => {
          const now = index === current;
          return (
            <li
              key={item.key}
              aria-current={now ? 'step' : undefined}
              className={cn('first-run-step grid grid-cols-[auto_1fr] items-center gap-2.5 rounded-full p-1.5 pr-3 transition-colors', now ? 'bg-primary-soft' : 'bg-muted/60', item.done && 'text-muted-foreground')}
            >
              <span className={cn('grid size-8 place-items-center rounded-full text-footnote font-bold tabular-nums', item.done ? 'bg-recommended text-white' : now ? 'bg-primary text-primary-foreground' : 'bg-card text-muted-foreground')}>
                {item.done ? <Check size={15} strokeWidth={2.6} className="check-pop" /> : num(index + 1)}
              </span>
              <span className="min-w-0 truncate text-subhead font-semibold">{translate(`journey.steps.${item.key}.name`)}</span>
            </li>
          );
        })}
      </ol>
      <div className="flex flex-wrap items-center gap-x-5 gap-y-3">
        <p className="min-w-0 max-w-none flex-1 basis-64 text-subhead text-muted-foreground xl:hidden">{copy.lead}</p>
        <div className="flex items-center gap-2">
          <a
            href={to}
            onClick={(event) => {
              if (step.key === 'plan') markPlanSeen();
              onLink(event);
            }}
            className={buttonClass('default', 'lg')}
          >
            {copy.action} <ArrowRight />
          </a>
          <button
            type="button"
            onClick={() => {
              hideChecklist();
              setHidden(true);
            }}
            className="press h-12 rounded-full px-4 text-subhead font-semibold text-muted-foreground transition-colors hover:bg-accent hover:text-foreground"
          >
            {translate('journey.later')}
          </button>
        </div>
      </div>
    </section>
  );
}
