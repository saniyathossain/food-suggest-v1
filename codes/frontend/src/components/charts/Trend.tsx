// Figures over time as soft lines: one colour a line, a wash of it underneath when there is only one, a dashed line for what the figures are
// measured against. A day without a figure stays empty: the line crosses it faintly and nothing is made up. The pointer, a finger or the
// arrow keys show one day's figures; a screen reader gets the same as a table. Columns are even, so what stands under the chart lines up.
import { useId, useRef, useState, type KeyboardEvent } from 'react';
import { bendsOf, start, type Spot } from '@/lib/curve';
import { cn } from '@/lib/utils';

export type TrendLine = Readonly<{ key: string; label: string; color: string; values: readonly (number | null)[] }>;

type Props = Readonly<{
  lines: readonly TrendLine[];
  /** each column's name in full, and what stands under it ('' = nothing) */
  names: readonly string[];
  ticks: readonly string[];
  label: string;
  format: (value: number) => string;
  height: number;
  limit?: { value: number; label: string } | undefined;
  /** the scale starts at zero and its steps are written at the left; without it the line fills the height */
  isScaled?: boolean | undefined;
  /** the column to mark when nothing is pointed at; the last figure by default */
  marked?: number | undefined;
  /** the first and the last figure stand at the edges, not in the middle of their columns */
  isEdged?: boolean | undefined;
  className?: string | undefined;
}>;

const WIDE = 1000;
const HEAD = 14;
const FOOT = 6;
const STEPS = [1, 2, 2.5, 5, 10];

/** A round step that fits about three times below `most`. */
function stepFor(most: number): number {
  const rough = most / 3;
  const power = 10 ** Math.floor(Math.log10(rough || 1));
  return (STEPS.find((step) => step * power >= rough) ?? 10) * power;
}

function scaleOf({ lines, limit, isScaled, height }: Props) {
  const values = lines.flatMap((line) => line.values.filter((value) => value !== null));
  const most = Math.max(...values, limit?.value ?? 0, isScaled ? 1 : Number.NEGATIVE_INFINITY);
  const least = isScaled ? 0 : Math.min(...values);
  const room = isScaled ? 0 : Math.max((most - least) * 0.12, most * 0.01);
  const top = isScaled ? most * 1.1 : most + room;
  const bottom = least - room;
  const yOf = (value: number) => HEAD + (1 - (value - bottom) / (top - bottom || 1)) * (height - HEAD - FOOT);
  const step = stepFor(top);
  const marks = isScaled ? Array.from({ length: Math.floor(top / step) + 1 }, (_, index) => index * step) : [];
  return { yOf, marks };
}

type Drawn = Readonly<{ line: TrendLine; spots: (Spot & { at: number })[]; solid: string; faint: string; area: string }>;

/** Where a column stands, as a share of the width. */
const shareOf = (at: number, count: number, isEdged: boolean): number => (isEdged && count > 1 ? at / (count - 1) : (at + 0.5) / count);

function draw(line: TrendLine, yOf: (value: number) => number, floor: number, isEdged: boolean): Drawn {
  const spots = line.values.flatMap((value, at) => (value === null ? [] : [{ x: shareOf(at, line.values.length, isEdged) * WIDE, y: yOf(value), at }]));
  let solid = '';
  let faint = '';
  let area = '';
  bendsOf(spots).forEach((bend, index) => {
    const from = spots[index];
    const to = spots[index + 1];
    if (!from || !to) return;
    const isNext = to.at === from.at + 1;
    if (!isNext) faint += start(from) + bend;
    if (!isNext) return;
    solid += start(from) + bend;
    area += `${start(from)}${bend}L${to.x.toFixed(1)},${floor}L${from.x.toFixed(1)},${floor}Z`;
  });
  return { line, spots, solid, faint, area };
}

/** Days with no neighbour have no line to lie on, so they stand as dots; the marked day always does. */
const lonely = ({ spots }: Drawn) => spots.filter((spot, index) => spots[index - 1]?.at !== spot.at - 1 && spots[index + 1]?.at !== spot.at + 1);

function Dot({ spot, color, big }: { spot: Spot; color: string; big?: boolean }) {
  return <span aria-hidden className="trend-dot" data-big={big || undefined} style={{ left: `${spot.x / 10}%`, top: spot.y, background: color }} />;
}

function Table({ lines, names, label, format }: Props) {
  return (
    <table className="sr-only">
      <caption>{label}</caption>
      <tbody>
        {names.map((name, at) => (
          <tr key={name}>
            <th scope="row">{name}</th>
            {lines.map((line) => <td key={line.key}>{line.values[at] == null ? '–' : `${line.label} ${format(line.values[at])}`}</td>)}
          </tr>
        ))}
      </tbody>
    </table>
  );
}

export function Trend(props: Props) {
  const { lines, names, ticks, label, format, height, limit, isScaled, isEdged = false, marked, className } = props;
  const id = useId();
  const plot = useRef<HTMLDivElement>(null);
  const [pointed, setPointed] = useState<number | null>(null);
  const { yOf, marks } = scaleOf(props);
  const drawn = lines.map((line) => draw(line, yOf, height - FOOT, isEdged));
  const known = [...new Set(drawn.flatMap(({ spots }) => spots.map((spot) => spot.at)))].sort((left, right) => left - right);
  const shown = pointed ?? marked ?? known.at(-1);
  const point = (clientX: number) => {
    const box = plot.current?.getBoundingClientRect();
    if (!box) return;
    const share = (clientX - box.left) / box.width;
    setPointed(Math.min(names.length - 1, Math.max(0, isEdged ? Math.round(share * (names.length - 1)) : Math.floor(share * names.length))));
  };
  const walk = (event: KeyboardEvent) => {
    const way = event.key === 'ArrowRight' ? 1 : event.key === 'ArrowLeft' ? -1 : 0;
    if (way === 0) return;
    event.preventDefault();
    setPointed(Math.min(names.length - 1, Math.max(0, (shown ?? 0) + way)));
  };
  const middle = shown === undefined ? 0 : shareOf(shown, names.length, isEdged) * 100;
  return (
    <figure className={cn('trend', isScaled && 'trend-scaled', className)}>
      <div ref={plot} className="trend-plot" style={{ height }} role="group" aria-label={label} tabIndex={0} onKeyDown={walk} onBlur={() => setPointed(null)}
        onPointerMove={(event) => point(event.clientX)} onPointerDown={(event) => point(event.clientX)} onPointerLeave={() => setPointed(null)}>
        <svg key={lines.map((line) => line.key).join()} viewBox={`0 0 ${WIDE} ${height}`} preserveAspectRatio="none" aria-hidden>
          {drawn.length === 1 && (
            <linearGradient id={id} x1="0" x2="0" y1="0" y2="1">
              <stop offset="0" stopColor={drawn[0]?.line.color} stopOpacity="0.34" />
              <stop offset="1" stopColor={drawn[0]?.line.color} stopOpacity="0.02" />
            </linearGradient>
          )}
          {marks.map((mark) => <path key={mark} className="trend-grid" d={`M0,${yOf(mark)}H${WIDE}`} />)}
          {drawn.length === 1 && <path className="trend-area" d={drawn[0]?.area} fill={`url(#${id})`} />}
          {drawn.map(({ line, solid, faint }) => (
            <g key={line.key} stroke={line.color}>
              <path className="trend-faint" d={faint} />
              <path className="trend-line" d={solid} />
            </g>
          ))}
          {limit && <path className="trend-limit" d={`M0,${yOf(limit.value)}H${WIDE}`} />}
        </svg>
        {marks.map((mark) => <span key={mark} aria-hidden className="trend-mark" style={{ top: yOf(mark) }}>{format(mark)}</span>)}
        {limit && <span className="trend-limit-name" style={{ top: yOf(limit.value) }}>{limit.label}</span>}
        {pointed !== null && <span aria-hidden className="trend-cross" style={{ left: `${middle}%` }} />}
        {drawn.map((one) => lonely(one).map((spot) => <Dot key={`${one.line.key}${spot.at}`} spot={spot} color={one.line.color} />))}
        {drawn.map(({ line, spots }) => {
          const spot = spots.find((item) => item.at === shown);
          return spot && <Dot key={line.key} spot={spot} color={line.color} big />;
        })}
        {pointed !== null && (
          <p className="trend-note glass" aria-live="polite" style={{ left: `clamp(4.25rem, ${middle}%, calc(100% - 4.25rem))` }}>
            <span>{names[pointed]}</span>
            {lines.map((line) => (
              <strong key={line.key}>
                {lines.length > 1 && <i style={{ background: line.color }} />}
                {line.values[pointed] == null ? '–' : format(line.values[pointed])}
              </strong>
            ))}
          </p>
        )}
      </div>
      <div aria-hidden className="trend-ticks">{ticks.map((tick, index) => <span key={names[index]}>{tick}</span>)}</div>
      <Table {...props} />
    </figure>
  );
}
