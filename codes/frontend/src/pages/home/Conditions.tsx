// Explore by condition: one shelf, each condition with its photo, its name and its two telling figures.
import { Icon, LayoutGrid } from '@/components/icons';
import { Carousel } from '@/components/kit/carousel';
import { Photo } from '@/components/kit/photo';
import { SectionTitle } from '@/components/kit/section';
import { verdictColor } from '@/components/Verdict';
import { endpoints, prefetch } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Bootstrap, ConditionSummary, Verdict } from '@/lib/types';
import { tone } from '@/lib/utils';

/** The two figures worth knowing before opening a condition: how much is good to eat and how much is not. A condition with nothing to eat more
 *  of or nothing to avoid shows the next step of the scale instead. */
function Counts({ condition: { counts } }: { condition: ConditionSummary }) {
  const { translate, num } = useI18n();
  const shown: Verdict[] = [counts.recommended > 0 ? 'recommended' : 'ok', counts.avoid > 0 ? 'avoid' : 'limit'];
  return (
    <span className="shot-line">
      {shown.map((verdict) => (
        <span key={verdict} className="inline-flex items-center gap-1.5">
          <i className="dot" style={{ background: verdictColor[verdict] }} />
          <b className="font-semibold tabular-nums text-foreground">{num(counts[verdict])}</b> {translate(`verdict.${verdict}`)}
        </span>
      ))}
    </span>
  );
}

/** A condition on the shelf: its photo with its sign in the corner (no photo yet: the sign alone, large); its name and two figures stand where the photo melts away. */
function ConditionShot({ condition }: { condition: ConditionSummary }) {
  const { lang } = useI18n();
  const warm = () => prefetch(endpoints.condition(condition.slug, lang));
  return (
    <a href={`/condition/${condition.slug}`} onClick={onLink} onPointerEnter={warm} onFocus={warm} title={condition.summary} className="shot-card group w-[min(78vw,290px)]">
      <span data-shot className="shot-picture">
        {condition.image ? (
          <Photo src={condition.image} tone={condition.color} ratio="auto" sizes="(max-width: 640px) 78vw, 290px" zoom melt className="size-full" />
        ) : (
          <span className="shot-plain" style={tone(condition.color)}><Icon name={condition.icon} size={84} /></span>
        )}
      </span>
      {condition.image && <span className="shot-mark"><Icon name={condition.icon} size={19} /></span>}
      <span className="shot-words">
        <strong className="text-title-2 line-clamp-2 font-semibold">{condition.name}</strong>
        <Counts condition={condition} />
      </span>
    </a>
  );
}

export function Conditions({ boot }: { boot: Bootstrap }) {
  const { translate } = useI18n();
  if (boot.conditions.length === 0) return null;
  return (
    <section aria-labelledby="conditions-title">
      <SectionTitle icon={LayoutGrid} id="conditions-title" title={translate('home.conditionsTitle')} lead={translate('home.conditionsLead')} accent="leaf" />
      <Carousel label={translate('home.conditionsTitle')} previous={translate('common.previous')} next={translate('common.next')}>
        {boot.conditions.map((condition) => (
          <ConditionShot key={condition.slug} condition={condition} />
        ))}
      </Carousel>
    </section>
  );
}
