// How a mode fits the person: a card per condition, pregnancy, age or medicine, with "suits", "take care" or "doctor first".
import { Heading } from '@/components/kit/heading';
import { Stethoscope } from '@/components/icons/page';
import { SourceLink } from '@/components/mode/SourceLink';
import { useI18n } from '@/lib/i18n';
import type { DietMode, ModeStance, Source } from '@/lib/types';

const STANCE_TONE: Record<ModeStance, string> = { suits: 'var(--leaf)', caution: 'var(--saffron)', doctor_first: 'var(--coral)' };

function Fit({ title, stance, reason, source }: { title: string; stance: ModeStance; reason: string; source: Source | null }) {
  const { translate } = useI18n();
  return (
    <li className="grid content-start gap-2 rounded-2xl border bg-card p-4">
      <p className="flex flex-wrap items-center gap-2 text-subhead font-semibold">
        {title}
        <span className="rounded-full px-2 py-0.5 text-caption font-semibold text-[color-mix(in_srgb,var(--stance)_62%,var(--foreground))] [background:color-mix(in_srgb,var(--stance)_16%,transparent)]" style={{ '--stance': STANCE_TONE[stance] } as React.CSSProperties}>
          {translate(`modes.stance.${stance}`)}
        </span>
      </p>
      <p className="text-subhead text-muted-foreground">{reason}</p>
      <SourceLink source={source} />
    </li>
  );
}

export function FitList({ mode }: { mode: DietMode }) {
  const { translate } = useI18n();
  if (mode.conditions.length + mode.cautions.length === 0) return null;
  return (
    <div className="grid gap-3">
      <Heading icon={Stethoscope}>{translate('modes.fit')}</Heading>
      <ul className="grid gap-3 md:grid-cols-2">
        {mode.conditions.map((entry) => (
          <Fit key={entry.condition.slug} title={entry.condition.name} stance={entry.stance} reason={entry.reason} source={entry.source} />
        ))}
        {mode.cautions.map((entry) => (
          <Fit key={entry.key} title={entry.title} stance={entry.stance} reason={entry.reason} source={entry.source} />
        ))}
      </ul>
    </div>
  );
}
