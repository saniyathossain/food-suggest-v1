// What the links screens share: the words for an end (a food or condition names itself; an allergen or a criterion is worded from the
// language files), where an end opens, and a verdict drawn in its colour. Food verdicts and medicine severities use one badge.
import { Badge } from '@/components/ui/badge';
import { useI18n } from '@/lib/i18n';
import type { Allergen, LinkEnd, LinkVerdict } from '@/lib/types';

export const LINK_VERDICTS: LinkVerdict[] = ['serious', 'avoid', 'caution', 'limit', 'recommended', 'ok'];
export const LINK_KINDS: LinkEnd['kind'][] = ['food', 'condition', 'medicine', 'allergen', 'criterion'];

const TONE: Record<LinkVerdict, 'avoid' | 'limit' | 'ok' | 'recommended'> = { serious: 'avoid', avoid: 'avoid', caution: 'limit', limit: 'limit', recommended: 'recommended', ok: 'ok' };

export function LinkBadge({ verdict }: { verdict: LinkVerdict }) {
  const { translate } = useI18n();
  return <Badge variant={TONE[verdict]}>{translate(`links.verdict.${verdict}`)}</Badge>;
}

/** The words for one end, in the page's language. */
export function useEndLabel() {
  const { words } = useI18n();
  return (end: LinkEnd): string => {
    if (end.label) return end.label;
    const [head = '', tail = ''] = end.key.split(':');
    if (end.kind === 'allergen') return words.account.allergen[end.key as Allergen] ?? end.key;
    if (head === 'age') return words.links.age[tail as keyof typeof words.links.age] ?? end.key;
    if (head === 'sex') return words.links.sex[tail as keyof typeof words.links.sex] ?? end.key;
    if (head === 'pregnancy') return words.links.pregnancy[tail as keyof typeof words.links.pregnancy] ?? end.key;
    const reading = words.links.reading[head as keyof typeof words.links.reading];
    return reading ? `${reading} · ${words.links.band[tail as keyof typeof words.links.band] ?? tail}` : end.key;
  };
}

/** Where an end's own page is (an allergen or a criterion has none). */
export function endHref(end: LinkEnd): string | null {
  const key = encodeURIComponent(end.key);
  if (end.kind === 'food') return `/food/${key}`;
  if (end.kind === 'condition') return `/condition/${key}`;
  if (end.kind === 'medicine') return `/medicines/${key}`;
  return null;
}
