// A food's combinations: what it pairs well with (a balanced plate, or a better-absorbed nutrient) and what is better not eaten with it
// (stacked salt, sugar or fat, or best a couple of hours apart). All of it comes with the food from the API (`pairs`), in the page's
// language, each with its reason and source; nothing is decided here. Two groups, each shown only when it has rows.
import { Info, ThumbsUp } from '@/components/icons/page';
import { Cite } from '@/components/links/Cite';
import { FoodThumb } from '@/components/FoodRow';
import { PairKindPill, isGood } from '@/components/food/pairkind';
import { SectionTitle } from '@/components/kit/section';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { FoodPair } from '@/lib/types';

export function PairCard({ pair }: { pair: FoodPair }) {
  const { translate } = useI18n();
  return (
    <li>
      <a href={`/food/${pair.with.slug}`} onClick={onLink} aria-label={translate('pairs.open', { name: pair.with.name })} className="surface group flex h-full items-start gap-3 rounded-xl p-3.5">
        <FoodThumb image={pair.with.image} cutout={pair.with.cutout} name={pair.with.name} category={pair.with.category} size="size-14" />
        <span className="grid min-w-0 gap-1.5">
          <span className="flex flex-wrap items-center gap-x-2 gap-y-1">
            <strong className="text-headline">{pair.with.name}</strong>
            <PairKindPill kind={pair.relation} />
          </span>
          <small className="text-subhead leading-snug text-muted-foreground">{pair.reason}</small>
          <Cite source={pair.source} />
        </span>
      </a>
    </li>
  );
}

function Group({ pairs, icon, title, lead, tone }: { pairs: FoodPair[]; icon: typeof Info; title: string; lead: string; tone: 'leaf' | 'saffron' }) {
  if (pairs.length === 0) return null;
  return (
    <section className="grid gap-1">
      <SectionTitle icon={icon} title={title} lead={lead} accent={tone} />
      <ul className="grid gap-3 md:grid-cols-2">
        {pairs.map((pair) => (
          <PairCard key={pair.id} pair={pair} />
        ))}
      </ul>
    </section>
  );
}

export function Pairs({ pairs }: { pairs: FoodPair[] }) {
  const { translate } = useI18n();
  if (pairs.length === 0) return null;
  return (
    <div className="grid gap-10">
      <Group pairs={pairs.filter((pair) => isGood(pair.relation))} icon={ThumbsUp} title={translate('pairs.goodTitle')} lead={translate('pairs.goodLead')} tone="leaf" />
      <Group pairs={pairs.filter((pair) => !isGood(pair.relation))} icon={Info} title={translate('pairs.cautionTitle')} lead={translate('pairs.cautionLead')} tone="saffron" />
      <p className="-mt-4 text-footnote text-muted-foreground">{translate('pairs.note')}</p>
    </div>
  );
}
