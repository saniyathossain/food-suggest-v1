// The tint card: a quiet card in one hue. A small label, the word that names the card, one short sentence, and a small chart at the foot
// with one marked point, drawn in the card's own ink. Flat colour only, so any number of them costs nothing.
import type { ReactNode } from 'react';
import { cn, tone } from '@/lib/utils';

export type Tint = 'green' | 'amber' | 'red' | 'violet';

const TONE: Record<Tint, string> = { green: 'var(--tone-leaf)', amber: 'var(--tone-sun)', red: 'var(--avoid)', violet: 'var(--primary)' };

type Props = Readonly<{ tint: Tint; label: string; statement: string; word: string; chart?: ReactNode; className?: string | undefined }>;

export function TintCard({ tint, label, statement, word, chart, className }: Props) {
  return (
    <article className={cn('tint-card', className)} style={tone(TONE[tint])}>
      <p className="text-footnote">{label}</p>
      <div className="grid content-start gap-1.5">
        <p className="tint-card-word">{word}</p>
        <p className="max-w-[38ch] text-subhead">{statement}</p>
      </div>
      <div className="relative mt-3 h-24">{chart}</div>
    </article>
  );
}

/** A thin line through the points (0..1 each), with one point marked and labelled; the area under the line is a faint wash. */
export function TintLine({ values, mark, markLabel, title }: { values: number[]; mark: number; markLabel: string; title: string }) {
  if (values.length < 2) return null;
  const max = Math.max(1, ...values);
  const points = values.map((value, index) => [4 + (index / (values.length - 1)) * 92, 86 - (value / max) * 66] as const);
  const line = points.map(([x, y], index) => `${index === 0 ? 'M' : 'L'}${x.toFixed(1)} ${y.toFixed(1)}`).join(' ');
  const area = `${line} L96 96 L4 96 Z`;
  const [mx, my] = points[Math.min(points.length - 1, Math.max(0, mark))]!;
  return (
    <>
      <svg viewBox="0 0 100 100" preserveAspectRatio="none" role="img" aria-label={title} className="absolute inset-0 size-full overflow-visible">
        <path d={area} fill="currentColor" opacity="0.1" />
        <path d={line} fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinejoin="round" strokeLinecap="round" vectorEffect="non-scaling-stroke" />
        <line x1={mx} y1={my} x2={mx} y2="96" stroke="currentColor" opacity="0.4" strokeWidth="1" vectorEffect="non-scaling-stroke" />
      </svg>
      <span aria-hidden className="absolute size-2.5 -translate-x-1/2 -translate-y-1/2 rounded-full bg-current" style={{ left: `${mx}%`, top: `${my}%` }} />
      <span aria-hidden className="tint-card-mark absolute -translate-x-1/2 -translate-y-[170%]" style={{ left: `${Math.min(88, Math.max(12, mx))}%`, top: `${my}%` }}>
        {markLabel}
      </span>
    </>
  );
}

/** Thin bars (0..1 each), the largest full and labelled, the rest faint. */
export function TintBars({ values, labels, title, markLabel }: { values: number[]; labels: string[]; title: string; markLabel: string }) {
  const max = Math.max(1, ...values);
  const top = values.indexOf(Math.max(...values));
  return (
    <div role="img" aria-label={title} className="absolute inset-0 flex items-end gap-1.5">
      {values.map((value, index) => (
        <span key={labels[index] ?? index} title={`${labels[index]}: ${value}`} className="relative flex h-full min-w-0 flex-1 items-end">
          <span className={cn('w-full rounded-[5px]', index === top ? 'bg-current' : 'bg-current opacity-20')} style={{ height: `${Math.max(6, (value / max) * 100)}%` }} />
          {index === top && <span className={cn('tint-card-mark absolute -top-5', index < values.length / 2 ? 'left-0' : 'right-0')}>{markLabel}</span>}
        </span>
      ))}
    </div>
  );
}
