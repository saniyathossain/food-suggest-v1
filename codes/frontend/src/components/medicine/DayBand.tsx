// A day with its medicines: morning, noon, evening and night side by side, each under a drop of its light, each medicine with how it stands to the
// plate. The part of the day it is now is marked. It tells what was written down, never whether it was taken.
import { Moon, Sun, Sunrise, Sunset } from '@/components/icons/page';
import type { AppIcon } from '@/components/icons';
import { PlateSign } from '@/components/medicine/PlateSign';
import { useMinute } from '@/lib/countdown';
import { useI18n } from '@/lib/i18n';
import type { DayPart, MyMedicines, PersonMedicine } from '@/lib/types';

const SIGN: Record<DayPart, AppIcon> = { morning: Sunrise, noon: Sun, evening: Sunset, night: Moon };

/** Which of the four it is at an hour of the clock. */
function partAt(hour: number): DayPart {
  if (hour >= 4 && hour < 11) return 'morning';
  if (hour >= 11 && hour < 16) return 'noon';
  return hour >= 16 && hour < 20 ? 'evening' : 'night';
}

export function Taken({ item }: Readonly<{ item: PersonMedicine }>) {
  const { translate } = useI18n();
  return (
    <li className="med-dose">
      <PlateSign timing={item.food_timing} />
      <span className="grid min-w-0">
        <strong>{item.name}</strong>
        <small>{[item.strength, item.dose_text, translate(`meds.foodOptions.${item.food_timing}`)].filter(Boolean).join(' · ')}</small>
      </span>
    </li>
  );
}

export function DayBand({ day }: Readonly<{ day: MyMedicines['day'] }>) {
  const { translate } = useI18n();
  const now = partAt(new Date(useMinute()).getHours());
  return (
    <ol className="med-day">
      {day.map(({ part, medicines }) => {
        const Glyph = SIGN[part];
        return (
          <li key={part} data-part={part} aria-current={part === now ? 'time' : undefined}>
            <h3><i><Glyph size={19} /></i>{translate(`meds.timeOptions.${part}`)}{part === now && <small>{translate('library.now')}</small>}</h3>
            {medicines.length > 0 ? <ul>{medicines.map((item) => <Taken key={item.id} item={item} />)}</ul> : <p>{translate('library.nothing')}</p>}
          </li>
        );
      })}
    </ol>
  );
}
