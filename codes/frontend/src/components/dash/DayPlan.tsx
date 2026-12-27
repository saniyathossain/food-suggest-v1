// Today's meals on the sun's way: a dot for each, the ones whose time has passed filled, the sun where it is now; the same dots stand
// beside the names and times under it. It tells the time of meals, never whether they were eaten.
import type { CSSProperties } from 'react';
import { useNextSlot } from '@/components/NextMeal';
import { Cake, Clock } from '@/components/icons/page';
import { clock, useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Bootstrap } from '@/lib/types';
import { Pane } from './Pane';

export type Slot = { slug: string; name: string; time: string };

const MIDDLE = 160;
const GROUND = 104;
const WIDE = 146;
const HIGH = 88;

const minutesOf = (time: string) => {
  const [hour = '0', minute = '0'] = time.split(':');
  return Number(hour) * 60 + Number(minute);
};
const place = (share: number) => ({ x: MIDDLE - WIDE * Math.cos(Math.PI * share), y: GROUND - HIGH * Math.sin(Math.PI * share) });
const arcTo = ({ x, y }: { x: number; y: number }) => `M${MIDDLE - WIDE} ${GROUND}A${WIDE} ${HIGH} 0 0 1 ${x.toFixed(1)} ${y.toFixed(1)}`;

function Arc({ slots, now }: { slots: Slot[]; now: number }) {
  const first = minutesOf(slots[0]?.time ?? '');
  const length = minutesOf(slots.at(-1)?.time ?? '') - first;
  if (slots.length < 2 || length <= 0) return null;
  const gone = Math.min(1, Math.max(0, (now - first) / length));
  const sun = place(gone);
  return (
    <div aria-hidden className="day-arc">
      <svg viewBox="0 0 320 116">
        <path className="day-arc-ground" d={`M2 ${GROUND}H318`} />
        <path className="day-arc-way" d={arcTo(place(1))} />
        {gone > 0 && <path className="day-arc-passed" pathLength={1} d={arcTo(sun)} />}
        {slots.map((slot) => {
          const dot = place((minutesOf(slot.time) - first) / length);
          return <circle key={slot.slug} className="day-arc-hour" data-passed={minutesOf(slot.time) < now || undefined} cx={dot.x} cy={dot.y} r="5" />;
        })}
        {gone > 0 && gone < 1 && <circle className="day-arc-sun" cx={sun.x} cy={sun.y} r="10" />}
      </svg>
    </div>
  );
}

type Props = Readonly<{ boot: Bootstrap; meals?: Slot[] | undefined; needsPlace: boolean; treat: string | null; className?: string }>;

export function DayPlan({ boot, meals, needsPlace, treat, className }: Props) {
  const { translate, lang } = useI18n();
  const general = useNextSlot(boot);
  const now = general.current;
  const slots: Slot[] = meals && meals.length > 0 ? meals : general.slots;
  const next = slots.find((slot) => minutesOf(slot.time) >= now) ?? slots[0];
  const date = new Date().toLocaleDateString(lang === 'bn' ? 'bn-BD' : 'en-GB', { weekday: 'long', day: 'numeric', month: 'long' });
  return (
    <Pane icon={Clock} id="schedule-title" title={translate('dash.schedule')} lead={date} className={className}>
      {needsPlace ? <p className="text-subhead text-muted-foreground">{translate('fastTimes.pickLead')}</p> : (
        <>
          <Arc slots={slots} now={now} />
          <ul className="day-list" style={{ '--rows': slots.length } as CSSProperties}>
            {slots.map((slot) => (
              <li key={slot.slug} aria-current={slot === next ? 'step' : undefined} data-passed={(minutesOf(slot.time) < now && slot !== next) || undefined}>
                <i aria-hidden />
                <strong>{slot.name}</strong>
                {slot === next && <small>{translate('dash.next')}</small>}
                <span>{clock(slot.time, lang)}</span>
              </li>
            ))}
          </ul>
        </>
      )}
      {treat && (
        <a href="/plan#plan-treat" onClick={onLink} className="flex items-center gap-2.5 text-subhead transition-colors hover:text-primary">
          <Cake size={17} className="shrink-0" /> <span className="min-w-0 tabular-nums">{treat}</span>
        </a>
      )}
    </Pane>
  );
}
