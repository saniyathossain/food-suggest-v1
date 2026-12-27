// The round counter: a dial of sixty marks with an arc that runs down to the moment waited for, a bead at its head and the seconds
// rolling in the middle. While the answer is on its way the arc goes round; when it came, the dial closes with a check. Arc, bead and
// sweep are CSS animations set going once per wait, so nothing is drawn by script between two seconds.
import { useState, type CSSProperties, type ReactNode } from 'react';
import { Check } from '@/components/icons/page';
import { Rolling } from '@/components/kit/rolling';
import { secondsLeft, shareLeft, useNow } from '@/lib/countdown';
import { cn } from '@/lib/utils';

export type CounterState = 'waiting' | 'paused' | 'checking' | 'done';

type Props = Readonly<{
  state: CounterState;
  until: number;
  total: number;
  /** what the seconds are counted to */
  label: string;
  /** said while the answer is on its way */
  checking: string;
  /** a sign over the figure */
  icon?: ReactNode;
  format?: ((seconds: number) => string) | undefined;
  className?: string | undefined;
}>;

function Arc({ until, total }: Readonly<{ until: number; total: number }>) {
  // where it starts is worked out once, then the browser runs it on its own
  const [delay] = useState(() => -(1 - shareLeft(until, total, Date.now())) * total);
  const run: CSSProperties = { animationDuration: `${total}ms`, animationDelay: `${delay}ms` };
  return (
    <>
      <circle cx="100" cy="100" r="84" pathLength={100} className="dial-arc" style={run} />
      <g className="dial-head" style={run}>
        <circle cx="100" cy="16" r="7" />
      </g>
    </>
  );
}

/** The arc as it stood when the count was stopped. */
function StillArc({ until, total }: Readonly<{ until: number; total: number }>) {
  const [gone] = useState(() => 1 - shareLeft(until, total, Date.now()));
  return <circle cx="100" cy="100" r="84" pathLength={100} className="dial-still" style={{ strokeDashoffset: gone * 100 }} />;
}

function Left({ until, label, icon, format }: Readonly<{ until: number; label: string; icon: ReactNode; format: (seconds: number) => string }>) {
  const text = format(secondsLeft(until, useNow()));
  return (
    <span role="timer" aria-label={`${label}: ${text}`} className="swap-in dial-words">
      {icon}
      <Rolling text={text} className="numeral" />
      <small>{label}</small>
    </span>
  );
}

export function RoundCounter({ state, until, total, label, checking, icon, format = String, className }: Props) {
  return (
    <div data-state={state} className={cn('dial', className)}>
      <svg viewBox="0 0 200 200" aria-hidden>
        <circle cx="100" cy="100" r="97" pathLength={360} className="dial-marks" />
        <circle cx="100" cy="100" r="84" className="dial-track" />
        {state === 'waiting' && <Arc key={`${until}/${total}`} until={until} total={total} />}
        {state === 'paused' && <StillArc until={until} total={total} />}
        {state === 'checking' && <circle cx="100" cy="100" r="84" pathLength={100} className="dial-sweep" />}
        {state === 'done' && <circle cx="100" cy="100" r="84" pathLength={100} className="dial-full" />}
      </svg>
      {state === 'paused' && <span className="dial-words">{icon}<span className="numeral">{format(secondsLeft(until, Date.now()))}</span><small>{label}</small></span>}
      {state === 'waiting' && <Left until={until} label={label} icon={icon} format={format} />}
      {state === 'checking' && <span role="status" className="swap-in dial-words">{icon}<small>{checking}</small></span>}
      {state === 'done' && <span className="swap-in dial-words"><Check size={56} strokeWidth={2} /></span>}
    </div>
  );
}
