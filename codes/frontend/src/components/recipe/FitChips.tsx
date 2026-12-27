// How a dish sits with each condition: one capsule each, the reader's own conditions first. `withWhy` also names the food that decided
// wherever the dish is to be eaten less or not at all.
import { VerdictIcon } from '@/components/icons';
import { useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import type { Recipe, Verdict } from '@/lib/types';

const isStrict = (verdict: Verdict) => verdict === 'avoid' || verdict === 'limit';

export function FitChips({ fit, withWhy }: Readonly<{ fit: Recipe['fit']; withWhy?: boolean }>) {
  const { translate } = useI18n();
  const { profile } = usePrefs();
  const mine = profile?.conditions ?? [];
  const ordered = [...fit].sort((left, right) => Number(mine.includes(right.condition.slug)) - Number(mine.includes(left.condition.slug)));
  return (
    <ul className="flex flex-wrap gap-1.5">
      {ordered.map(({ condition, verdict, because }) => {
        const why = isStrict(verdict) ? because : null;
        return (
          <li key={condition.slug} data-verdict={verdict} data-mine={mine.includes(condition.slug) || undefined} className="fit-chip" title={why ? `${translate('recipes.because')} ${why}` : undefined}>
            <VerdictIcon verdict={verdict} size={16} /> {condition.name} <span>{translate(`verdict.${verdict}`)}{withWhy && why && ` · ${why}`}</span>
          </li>
        );
      })}
    </ul>
  );
}
