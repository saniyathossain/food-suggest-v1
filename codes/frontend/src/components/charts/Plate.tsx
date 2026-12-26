// Pathya's own chart: a plate seen from above, its rim divided the way the food divides (eat more, go easy, avoid; or protein, carbs, fat).
// The middle holds a figure or stays empty. Plain SVG; the rim draws itself once. Decorative: the words beside it carry the numbers.
import type { ReactNode } from 'react';
import { cn } from '@/lib/utils';

export type Portion = { value: number; color: string };

const RIM = 54;
const AROUND = 2 * Math.PI * RIM;
const GAP = 9;

function portionsAround(portions: Portion[]) {
  const shown = portions.filter((portion) => portion.value > 0);
  const total = shown.reduce((sum, portion) => sum + portion.value, 0) || 1;
  const gap = shown.length > 1 ? GAP : 0;
  let start = 0;
  return shown.map((portion) => {
    const length = (portion.value / total) * AROUND;
    const arc = { color: portion.color, length: Math.max(1, length - gap), at: start + gap / 2 };
    start += length;
    return arc;
  });
}

export function Plate({ portions, children, className }: Readonly<{ portions: Portion[]; children?: ReactNode; className?: string | undefined }>) {
  return (
    <span aria-hidden className={cn('plate size-12', className)}>
      <svg viewBox="0 0 120 120">
        <circle className="plate-body" cx="60" cy="60" r="58.5" />
        {portionsAround(portions).map((arc) => (
          <circle key={`${arc.color}${arc.at}`} className="plate-arc" cx="60" cy="60" r={RIM} stroke={arc.color} strokeDasharray={`${arc.length} ${AROUND - arc.length}`} strokeDashoffset={-arc.at} />
        ))}
        <circle className="plate-well" cx="60" cy="60" r="42" />
      </svg>
      {children && <span className="plate-middle">{children}</span>}
    </span>
  );
}
