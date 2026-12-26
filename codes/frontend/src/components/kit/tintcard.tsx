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
      <div className="tint-card-chart relative mt-3 h-24">{chart}</div>
    </article>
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
