// The timers that run, side by side, and a key for one of the cook's own.
import { useState } from 'react';
import { Timer } from '@/components/icons/page';
import { TimerDial } from '@/components/cook/TimerDial';
import { Counter } from '@/components/kit/counter';
import { Heading } from '@/components/kit/heading';
import { Button } from '@/components/ui/button';
import { useI18n } from '@/lib/i18n';
import { isFull, startTimer, useTimers, type CookTimer } from '@/lib/timers';

const MOST_MINUTES = 180;

export function RunningTimers() {
  const { translate } = useI18n();
  const timers = useTimers();
  if (timers.length === 0) return null;
  return (
    <section aria-label={translate('cook.timers')} className="surface cook-timers">
      <ul>{timers.map((timer) => <TimerDial key={timer.id} timer={timer} />)}</ul>
      <p className="text-footnote text-muted-foreground">{translate('cook.keepOpen')}</p>
    </section>
  );
}

export function OwnTimer({ recipe }: Readonly<{ recipe: CookTimer['recipe'] }>) {
  const { translate } = useI18n();
  const [minutes, setMinutes] = useState(10);
  useTimers();
  return (
    <section className="surface cook-own">
      <Heading icon={Timer} as="h2">{translate('cook.own')}</Heading>
      <div className="flex flex-wrap items-center gap-2.5">
        <Counter value={minutes} min={1} max={MOST_MINUTES} label={translate('recipes.minutes')} onChange={setMinutes} />
        <Button variant="outline" disabled={isFull()} onClick={() => startTimer({ recipe, step: null, total: minutes * 60_000, more: 0 })}>
          {translate('cook.start', { time: translate('cook.minutes', { n: minutes }) })}
        </Button>
      </div>
      {isFull() && <p role="status" className="text-footnote text-muted-foreground">{translate('cook.full')}</p>}
    </section>
  );
}
