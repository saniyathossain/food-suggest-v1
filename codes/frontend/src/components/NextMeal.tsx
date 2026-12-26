// The next meal, live: a ring filling toward it, its name and time, and how long until (Today's hero).
import { Utensils } from '@/components/icons';
import { useMinute } from '@/lib/countdown';
import { clock, digits, useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import type { Bootstrap, ModeSlot } from '@/lib/types';

const minutesOf = (time: string) => {
  const [hour = '0', minute = '0'] = time.split(':');
  return Number(hour) * 60 + Number(minute);
};

type Slots = Bootstrap['meal_slots'];

/** A mode's own meals that have a time (sehri and iftar, a 16:8 window), each with the picture of the everyday meal nearest to it. */
export function ownMeals(boot: Bootstrap, slots: ModeSlot[]): Slots {
  const everyday = boot.meal_slots.filter((slot) => slot.country === 'BD');
  return slots.flatMap(({ slug, name, time }) => {
    if (time === null) return [];
    const distance = (slot: Slots[number]) => Math.abs(minutesOf(slot.time) - minutesOf(time));
    const near = [...everyday].sort((left, right) => distance(left) - distance(right))[0];
    return [{ country: 'BD', slug, name, time, image: near?.image ?? null, cutout: near?.cutout ?? null }];
  });
}

/** The day's meals (the plan's own, or Bangladesh's meal slots), and the next one from now (wrapping to tomorrow's first). */
export function useNextSlot(boot: Bootstrap, own?: Slots) {
  const now = new Date(useMinute());
  const slots = own && own.length > 0 ? own : boot.meal_slots.filter((slot) => slot.country === 'BD');
  const current = now.getHours() * 60 + now.getMinutes();
  const next = slots.find((slot) => minutesOf(slot.time) >= current) ?? slots[0];
  return { slots, next, current };
}

/** The way to the next meal: how much of the gap since the last one has passed (0 to 1), and the time left in words. */
export function useMealClock(boot: Bootstrap, own?: Slots) {
  const { translate, lang } = useI18n();
  const { slots, next, current } = useNextSlot(boot, own);
  if (!next) return null;
  const previous = slots[slots.indexOf(next) - 1];
  const target = minutesOf(next.time) + (minutesOf(next.time) < current ? 1440 : 0);
  const start = previous ? minutesOf(previous.time) : target - 180;
  const left = target - current;
  const share = Math.max(0.04, Math.min(1, (current - start) / Math.max(1, target - start)));
  const isNow = left <= 5;
  const hours = Math.floor(left / 60);
  const eta = (
    <>
      {hours > 0 && <>{digits(String(hours), lang)} <small>{translate('common.h')}</small> </>}
      {digits(String(left % 60), lang)} <small>{translate('common.min')}</small>
    </>
  );
  return { next, share, isNow, eta: isNow ? <>{translate('widget.now')}</> : eta, time: clock(next.time, lang) };
}

/** The next meal as a pill on the hero photo: a ring filling toward it, its name and time, and how long until. */
export function NextMeal({ boot }: { boot: Bootstrap }) {
  const { translate } = useI18n();
  const { profile } = usePrefs();
  const meal = useMealClock(boot);
  // everyday clock meals only: a fasting mode (Ramadan, 16:8) has its own times, shown on the plan
  if (!meal || (profile?.mode && profile.mode !== 'everyday')) return null;
  return (
    <div role="status" className="surface flex items-center gap-3 rounded-full py-2 pl-2 pr-6">
      <span className="relative grid size-11 place-items-center rounded-full" style={{ background: `conic-gradient(var(--brand) ${Math.round(meal.share * 100)}%, color-mix(in srgb, var(--foreground) 10%, transparent) 0)` }}>
        <span className="grid size-8 place-items-center rounded-full bg-card">
          <Utensils size={17} />
        </span>
      </span>
      <span className="grid leading-tight">
        <small className="text-footnote text-muted-foreground">
          {translate('widget.nextMeal')} · {meal.time}
        </small>
        <strong className="text-callout">{meal.next.name}</strong>
      </span>
      <span className="ml-auto whitespace-nowrap text-callout font-semibold tabular-nums [&>small]:text-footnote [&>small]:font-normal [&>small]:text-muted-foreground">{meal.eta}</span>
    </div>
  );
}
