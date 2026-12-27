// How a medicine stands to a meal, drawn: a pill before the plate, on it, after it, or beside a plate that is empty. The words stand next
// to it wherever it is used.
import type { FoodTiming } from '@/lib/types';

const PILL_AT: Record<FoodTiming, number | null> = { empty_stomach: 7, before_food: 7, with_food: 32, after_food: 57, any: null };

export function PlateSign({ timing, className }: Readonly<{ timing: FoodTiming; className?: string }>) {
  const at = PILL_AT[timing];
  const isEmpty = timing === 'empty_stomach';
  return (
    <svg viewBox="0 0 64 28" aria-hidden className={className ? `plate-sign ${className}` : 'plate-sign'}>
      <circle cx="32" cy="14" r="12" className="plate-rim" data-empty={isEmpty || undefined} />
      {!isEmpty && <circle cx="32" cy="14" r="7" className="plate-food" />}
      {at === null ? <path d="M4 14h10M50 14h10" className="plate-any" /> : <rect x={at - 4} y="6" width="8" height="16" rx="4" className="plate-pill" />}
    </svg>
  );
}
