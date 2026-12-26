// Foods of one meal that go well together, or should be kept apart, each with its reason.
import { PairKindPill, isGood } from '@/components/food/pairkind';
import { useI18n } from '@/lib/i18n';
import type { MealPair } from '@/lib/types';

export function PairNotes({ notes }: Readonly<{ notes: MealPair[] }>) {
  const { translate } = useI18n();
  if (notes.length === 0) return null;
  return (
    <ul aria-label={translate('pairs.inMeal')} className="grid gap-1.5 border-t pt-3">
      {notes.map((note) => (
        <li key={`${note.first}-${note.second}`} className="grid gap-0.5 text-footnote">
          <span className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <PairKindPill kind={note.relation} />
            <b className="font-semibold">
              {note.first} {isGood(note.relation) ? '+' : '·'} {note.second}
            </b>
          </span>
          <span className="text-muted-foreground">{note.reason}</span>
        </li>
      ))}
    </ul>
  );
}
