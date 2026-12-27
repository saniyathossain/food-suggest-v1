// The medicines somebody picked, on a ring, with a line between two that something is recorded about: a full line where it is important, a
// broken one where care is enough. The list beside it says the same in words.
import { useI18n } from '@/lib/i18n';
import type { DrugConflict, MedicineCard } from '@/lib/types';
import { toneOf } from './MedicineCard';

const MIDDLE = 150;
const RING = 96;
const NAME_AT = 124;
const LONG = 13;

function place(at: number, count: number, reach: number) {
  const angle = (at / count) * 2 * Math.PI - Math.PI / 2;
  return { x: MIDDLE + reach * Math.cos(angle), y: MIDDLE + reach * Math.sin(angle) };
}

const short = (name: string): string => (name.length > LONG ? `${name.slice(0, LONG - 1)}…` : name);

/** A name at the side of the ring grows away from it, so it never lies over a line. */
const anchorAt = (x: number): 'start' | 'middle' | 'end' => (Math.abs(x - MIDDLE) < 24 ? 'middle' : x > MIDDLE ? 'start' : 'end');

export function LinkMap({ medicines, drugs }: Readonly<{ medicines: readonly MedicineCard[]; drugs: readonly DrugConflict[] }>) {
  const { translate } = useI18n();
  const count = medicines.length;
  const spot = new Map(medicines.map((item, at) => [item.slug, place(at, count, RING)]));
  return (
    <svg viewBox="-60 0 420 300" role="img" aria-label={translate('library.graph')} className="link-map">
      <circle cx={MIDDLE} cy={MIDDLE} r={RING} className="link-ring" />
      {drugs.map((row) => {
        const [from, to] = [spot.get(row.first_slug), spot.get(row.second_slug)];
        if (!from || !to) return null;
        return <path key={`${row.first_slug}-${row.second_slug}`} d={`M${from.x} ${from.y}Q${MIDDLE} ${MIDDLE} ${to.x} ${to.y}`} pathLength={100} className="link-line" data-severity={row.severity} />;
      })}
      {medicines.map((item, at) => {
        const dot = place(at, count, RING);
        const name = place(at, count, NAME_AT);
        return (
          <g key={item.slug}>
            <circle cx={dot.x} cy={dot.y} r="13" fill={toneOf(item.group_slug)} className="link-dot" />
            <text x={name.x} y={name.y + 5} textAnchor={anchorAt(name.x)}>{short(item.name)}</text>
          </g>
        );
      })}
    </svg>
  );
}
