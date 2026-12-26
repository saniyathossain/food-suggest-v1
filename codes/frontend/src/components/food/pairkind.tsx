// How two foods relate, drawn one way everywhere: a small pill in the kind's colour. Good news (pairs well, better absorbed) is leaf green,
// a gap in time (keep apart) is amber, a heavy combination (avoid together) is the avoid red. The words come from `t.pairs`.
import type { CSSProperties } from 'react';
import { useI18n } from '@/lib/i18n';
import type { PairKind } from '@/lib/types';

export const PAIR_KINDS: PairKind[] = ['boosts_absorption', 'pairs_well', 'keep_apart', 'avoid_together'];

export const pairColor: Record<PairKind, string> = {
  pairs_well: 'var(--recommended)',
  boosts_absorption: 'var(--recommended)',
  keep_apart: 'var(--limit)',
  avoid_together: 'var(--avoid)',
};

export const isGood = (kind: PairKind): boolean => kind === 'pairs_well' || kind === 'boosts_absorption';

export function PairKindPill({ kind }: { kind: PairKind }) {
  const { translate } = useI18n();
  return (
    <span className="tone-soft inline-flex items-center rounded-full px-2.5 py-0.5 text-caption font-semibold" style={{ '--tone': pairColor[kind] } as CSSProperties}>
      {translate(`pairs.kinds.${kind}`)}
    </span>
  );
}
