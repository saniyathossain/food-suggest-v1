// One cooking timer: the round counter with its keys. When it rings the dial closes and says what to look at.
import { Pause, Play, Plus, X } from '@/components/icons/page';
import { spell } from '@/components/cook/StartKeys';
import { RoundCounter } from '@/components/kit/countdown';
import { IconButton } from '@/components/ui/icon-button';
import { TICK_MS, useNow } from '@/lib/countdown';
import { digits, useI18n } from '@/lib/i18n';
import { addMinute, clockText, isUp, pauseTimer, putAway, resumeTimer, type CookTimer } from '@/lib/timers';

/** "Step 3", or that it is the cook's own. */
export function useTimerName(): (timer: CookTimer) => string {
  const { translate } = useI18n();
  return (timer) => (timer.step === null ? translate('cook.ownName') : translate('cook.stepName', { n: timer.step + 1 }));
}

export function TimerDial({ timer }: Readonly<{ timer: CookTimer }>) {
  const { translate, lang } = useI18n();
  const now = useNow();
  const name = useTimerName()(timer);
  const up = isUp(timer, now);
  const paused = timer.until === null;
  return (
    <li className="cook-timer" data-up={up || undefined}>
      <RoundCounter
        className="dial-small"
        state={up ? 'done' : paused ? 'paused' : 'waiting'}
        until={timer.until ?? now + timer.left}
        total={timer.total}
        label={translate(paused ? 'cook.paused' : 'cook.left')}
        checking=""
        format={(seconds) => digits(clockText(seconds), lang)}
      />
      <div className="cook-timer-words">
        <strong>{up ? translate('cook.up') : name}</strong>
        <small>{up ? (timer.more > 0 ? translate('cook.look', { time: spell(timer.more / TICK_MS, translate) }) : name) : timer.recipe?.title}</small>
        <div className="cook-timer-keys">
          {!up && <IconButton icon={paused ? Play : Pause} size="md" tone="soft" label={translate(paused ? 'cook.resume' : 'cook.pause')} onClick={() => (paused ? resumeTimer(timer.id) : pauseTimer(timer.id))} />}
          <IconButton icon={Plus} size="md" tone="soft" label={translate('cook.plus')} onClick={() => addMinute(timer.id)} />
          <IconButton icon={X} size="md" tone="soft" label={translate('cook.away')} onClick={() => putAway(timer.id)} />
        </div>
      </div>
      <span className="sr-only" role="status">{up ? `${name}: ${translate('cook.up')}` : ''}</span>
    </li>
  );
}
