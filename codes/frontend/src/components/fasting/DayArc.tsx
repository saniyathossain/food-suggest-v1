// A day of fasting as the sun draws it: the way from the end of sehri to iftar, one dot for each hour. On the day itself the hours that
// have passed are filled and the sun stands where it is now. The times stand at its two feet, so the drawing never carries them alone.
import { useMinute } from '@/lib/countdown';
import { useHours } from '@/lib/fasting';
import { clock, useI18n } from '@/lib/i18n';

const MIDDLE = 160;
const GROUND = 118;
const WIDE = 134;
const HIGH = 100;
const HOUR = 60;
const MINUTE = 60_000;
/** so long after iftar the drawing still shows the day as done */
const EVENING = 6 * HOUR;

const place = (share: number) => ({ x: MIDDLE - WIDE * Math.cos(Math.PI * share), y: GROUND - HIGH * Math.sin(Math.PI * share) });

/** Clock times to read, and the same moments with their offset to measure by: a fast can end after midnight. */
type Props = Readonly<{ sehri: string; iftar: string; fajr?: string | null; sehriAt: string; iftarAt: string }>;

export function DayArc({ sehri, iftar, fajr, sehriAt, iftarAt }: Props) {
  const { translate, lang } = useI18n();
  const now = useMinute();
  const hours = useHours();
  const length = Math.round((Date.parse(iftarAt) - Date.parse(sehriAt)) / MINUTE);
  const gone = (now - Date.parse(sehriAt)) / MINUTE;
  const passed = gone > length + EVENING ? 0 : Math.min(1, Math.max(0, gone / length));
  const sun = place(passed);
  const dots = Array.from({ length: Math.floor((length - 1) / HOUR) }, (_, index) => ((index + 1) * HOUR) / length);
  return (
    <div className="day-arc">
      <svg viewBox="0 0 320 126" aria-hidden>
        <path className="day-arc-ground" d="M2 118H318" />
        <path className="day-arc-way" d={`M${MIDDLE - WIDE} ${GROUND}A${WIDE} ${HIGH} 0 0 1 ${MIDDLE + WIDE} ${GROUND}`} />
        {passed > 0 && <path className="day-arc-passed" d={`M${MIDDLE - WIDE} ${GROUND}A${WIDE} ${HIGH} 0 0 1 ${sun.x} ${sun.y}`} />}
        {dots.map((share) => {
          const dot = place(share);
          return <circle key={share} className="day-arc-hour" data-passed={share <= passed || undefined} cx={dot.x} cy={dot.y} r="3" />;
        })}
        {passed > 0 && passed < 1 && <circle className="day-arc-sun" cx={sun.x} cy={sun.y} r="10" />}
      </svg>
      <p className="day-arc-length">
        <strong>{translate('fastYear.length', { time: hours(length) })}</strong>
        <span>{translate('fastYear.dots')}</span>
      </p>
      <dl>
        <div>
          <dt>{translate('fastTimes.next.sehri')}</dt>
          <dd>{clock(sehri, lang)}</dd>
          {fajr && <dd className="day-arc-fajr">{translate('fastTimes.fajr')} {clock(fajr, lang)}</dd>}
        </div>
        <div>
          <dt>{translate('fastTimes.next.iftar')}</dt>
          <dd>{clock(iftar, lang)}</dd>
        </div>
      </dl>
    </div>
  );
}
