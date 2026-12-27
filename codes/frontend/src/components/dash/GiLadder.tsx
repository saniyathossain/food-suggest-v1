// How fast foods turn into blood sugar, side by side: foods of the person's own plan on one scale from 0 to 100, slowest first. The two marks
// are the published borders of low and high. Only measured foods stand here.
import type { CSSProperties } from 'react';
import { ChartLine } from '@/components/icons/page';
import { RowsShape } from '@/components/kit/shapes';
import { FoodThumb } from '@/components/FoodRow';
import { useI18n } from '@/lib/i18n';
import { pickForToday } from '@/lib/plan';
import { onLink } from '@/lib/router';
import type { FoodSearch } from '@/lib/types';
import { Pane } from './Pane';

const LOW = 55;
const HIGH = 70;
const SLOW_FOODS = 3;
const FAST_FOODS = 2;

type Measured = FoodSearch & { gi: number };
const isMeasured = (food: FoodSearch): food is Measured => food.gi !== null;

/** Up to `count` foods of today from a group, never the same twice. */
function some(group: Measured[], count: number, salt: number): Measured[] {
  const left = [...group];
  return Array.from({ length: Math.min(count, group.length) }, (_, index) => {
    const food = pickForToday(left, salt + index * 5);
    if (food) left.splice(left.indexOf(food), 1);
    return food;
  }).filter((food): food is Measured => food !== undefined);
}

type Props = Readonly<{ foods: FoodSearch[] | undefined; good: ReadonlySet<string>; careful: ReadonlySet<string>; className?: string }>;

export function GiLadder({ foods, good, careful, className }: Props) {
  const { translate, num } = useI18n();
  const measured = (foods ?? []).filter(isMeasured);
  const slow = some(measured.filter((food) => good.has(food.slug) && food.gi <= LOW), SLOW_FOODS, 3);
  const fast = some(measured.filter((food) => careful.has(food.slug) && food.gi > LOW), FAST_FOODS, 11);
  const rows = [...slow, ...fast].sort((left, right) => left.gi - right.gi);
  const bandOf = (gi: number) => (gi <= LOW ? 'low' : gi < HIGH ? 'medium' : 'high');
  if (foods && rows.length === 0) return null;
  return (
    <Pane icon={ChartLine} id="gi-title" fruit="papaya" title={translate('dash.gi')} lead={translate('dash.giLead')} className={className}>
      {!foods && <RowsShape rows={5} className="flex-1" />}
      <ul className="gi-ladder">
        {rows.map((food, index) => (
          <li key={food.slug} style={{ '--turn': index } as CSSProperties}>
            <a href={`/food/${food.slug}`} onClick={onLink}>
              <FoodThumb image={food.image} cutout={food.cutout} name="" category={food.category} size="size-8" />
              <span>{food.name}</span>
              <b>{num(food.gi)}</b>
              <span aria-hidden className="gi-way"><i style={{ width: `${Math.min(100, food.gi)}%` }} /></span>
              <span className="sr-only">{translate(`glycemic.band.${bandOf(food.gi)}`)}</span>
            </a>
          </li>
        ))}
      </ul>
      {rows.length > 0 && (
        <p aria-hidden className="gi-scale">
          <span style={{ width: `${LOW}%` }}>{translate('glycemic.band.low')}</span>
          <span style={{ width: `${HIGH - LOW}%` }}>{translate('glycemic.band.medium')}</span>
          <span>{translate('glycemic.band.high')}</span>
        </p>
      )}
    </Pane>
  );
}
