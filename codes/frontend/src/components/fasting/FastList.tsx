// The kinds of fast in words: the sunnah ones with a switch each, and the days without fasting. Name, reason, source and when it comes next.
import { SourceLink } from '@/components/mode/SourceLink';
import { Switch } from '@/components/ui/switch';
import { dayWords } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import type { FastKind } from '@/lib/types';

/** "Mon, 28 December", or the first and last day of the stretch. */
function useNextDays(): (kind: FastKind) => string {
  const { translate, lang, num } = useI18n();
  return ({ next_day: first, next_last: last, pick }) => {
    if (!first) return '';
    const days = last && last !== first ? `${dayWords(first, lang)} – ${dayWords(last, lang)}` : dayWords(first, lang);
    return pick === null ? days : translate('fastYear.anyOf', { n: num(pick), days });
  };
}

type KeepProps = Readonly<{ kinds: FastKind[]; kept: string[]; onKeep: (fasts: string[]) => void }>;

export function KeepList({ kinds, kept, onKeep }: KeepProps) {
  const { translate } = useI18n();
  const nextDays = useNextDays();
  const turn = (slug: string, isOn: boolean) => onKeep(isOn ? [...kept, slug] : kept.filter((item) => item !== slug));
  return (
    <ul className="fast-list surface">
      {kinds.map((kind) => (
        <li key={kind.slug}>
          <div className="grid min-w-0 gap-1">
            <label htmlFor={`keep-${kind.slug}`} className="w-fit text-headline font-semibold">{kind.name}</label>
            {kind.next_day && <p className="text-subhead font-medium">{translate('fastYear.next', { days: nextDays(kind) })}</p>}
            <p className="max-w-[62ch] text-subhead text-muted-foreground">{kind.reason} <SourceLink source={kind.source} /></p>
            {kind.note && <p className="max-w-[62ch] text-subhead">{kind.note}</p>}
          </div>
          <Switch id={`keep-${kind.slug}`} checked={kept.includes(kind.slug)} onCheckedChange={(isOn) => turn(kind.slug, isOn)} />
        </li>
      ))}
    </ul>
  );
}

export function ClosedList({ kinds }: Readonly<{ kinds: FastKind[] }>) {
  const nextDays = useNextDays();
  return (
    <ul className="grid gap-5">
      {kinds.map((kind) => (
        <li key={kind.slug} className="grid gap-1">
          <h3 className="text-headline font-semibold">{kind.name}</h3>
          <p className="text-subhead font-medium">{nextDays(kind)}</p>
          <p className="text-subhead text-muted-foreground">{kind.reason} <SourceLink source={kind.source} /></p>
        </li>
      ))}
    </ul>
  );
}
