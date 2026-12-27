// The four verdicts, drawn one way everywhere: a chip in the verdict's colour (badge), its fill colour for meters and lane edges.
import { VerdictIcon } from '@/components/icons';
import { Badge } from '@/components/ui/badge';
import { useI18n } from '@/lib/i18n';
import type { Verdict } from '@/lib/types';

/** The order they are listed in everywhere: what to eat comes before what to leave. */
export const VERDICTS: Verdict[] = ['recommended', 'ok', 'limit', 'avoid'];

export const verdictColor: Record<Verdict, string> = {
  avoid: 'var(--avoid)',
  limit: 'var(--limit)',
  ok: 'var(--ok)',
  recommended: 'var(--recommended)',
};

export function VerdictBadge({ verdict }: { verdict: Verdict }) {
  const { translate } = useI18n();
  return <Badge variant={verdict}><VerdictIcon verdict={verdict} size={13} /> {translate(`verdict.${verdict}`)}</Badge>;
}

/** A list of verdicts as how many there are of each. */
export function countVerdicts(verdicts: Verdict[]): Record<Verdict, number> {
  const counts = { avoid: 0, limit: 0, ok: 0, recommended: 0 };
  verdicts.forEach((verdict) => (counts[verdict] += 1));
  return counts;
}

/** A thin bar split by how many foods have each verdict. */
export function VerdictMeter({ counts, className }: { counts: Record<Verdict, number>; className?: string | undefined }) {
  const total = VERDICTS.reduce((sum, verdict) => sum + counts[verdict], 0) || 1;
  return (
    <div aria-hidden className={`flex h-1.5 gap-0.5 overflow-hidden rounded-full ${className ?? ''}`}>
      {VERDICTS.filter((verdict) => counts[verdict] > 0).map((verdict) => (
        <span key={verdict} className="rounded-full" style={{ flex: counts[verdict] / total, background: verdictColor[verdict] }} />
      ))}
    </div>
  );
}

/** How many conditions have each verdict on a food: a coloured dot, the figure, and with `words` the verdict itself (else it is the title). */
export function VerdictCounts({ verdicts, words = false }: { verdicts: Verdict[]; words?: boolean }) {
  const { translate, num } = useI18n();
  const shown = VERDICTS.map((verdict) => ({ verdict, count: verdicts.filter((item) => item === verdict).length })).filter((item) => item.count > 0);
  return (
    <span className={words ? 'flex flex-wrap items-center gap-x-3 gap-y-0.5' : 'flex items-center justify-end gap-2.5'}>
      {shown.map(({ verdict, count }) => (
        <span key={verdict} title={`${translate(`verdict.${verdict}`)}: ${num(count)}`} className="inline-flex items-center gap-1.5 text-footnote font-medium tabular-nums">
          <i className="dot" style={{ background: verdictColor[verdict] }} />
          <span className={words ? undefined : 'sr-only'}>{translate(`verdict.${verdict}`)} </span>
          {num(count)}
        </span>
      ))}
    </span>
  );
}
