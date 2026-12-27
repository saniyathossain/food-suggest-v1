// The year of the bazaar: how many foods of the catalogue are in season in each month, with this month marked.
import { ChartShape } from '@/components/kit/shapes';
import { Trend } from '@/components/charts/Trend';
import { ArrowRight, Leaf } from '@/components/icons/page';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { FoodSearch } from '@/lib/types';
import { Pane } from './Pane';

const MONTHS = Array.from({ length: 12 }, (_, index) => index + 1);
/** the month's first letters stand under every third column */
const EVERY = 3;

export function SeasonYear({ foods, className }: { foods: FoodSearch[] | undefined; className?: string }) {
  const { translate, num, lang } = useI18n();
  const locale = lang === 'bn' ? 'bn-BD' : 'en-GB';
  const nameOf = (month: number, how: 'long' | 'short') => new Date(2026, month - 1, 15).toLocaleDateString(locale, { month: how });
  const counts = MONTHS.map((month) => (foods ?? []).filter((food) => food.season.includes(month)).length);
  const now = new Date().getMonth();
  const richest = counts.indexOf(Math.max(...counts));
  const lead = richest === now ? translate('dash.richestNow') : translate('dash.richest', { month: nameOf(richest + 1, 'long'), n: num(counts[richest] ?? 0) });
  return (
    <Pane icon={Leaf} id="season-title" fruit="lime" title={translate('dash.perMonth')} lead={foods && lead} className={className}
      aside={<a href="/foods?season=now" onClick={onLink} className="dash-more">{translate('dash.nowCount', { n: num(counts[now] ?? 0) })} <ArrowRight size={16} /></a>}>
      {foods ? (
        <Trend
          height={176}
          isScaled
          className="trend-bare"
          marked={now}
          lines={[{ key: 'season', label: translate('dash.inSeason'), color: 'var(--season)', values: counts }]}
          names={MONTHS.map((month) => nameOf(month, 'long'))}
          ticks={MONTHS.map((month) => ((month - 1) % EVERY === 0 ? nameOf(month, 'short') : ''))}
          format={(value) => translate('dash.foods', { n: num(value) })}
          label={translate('dash.perMonth')}
        />
      ) : <ChartShape className="min-h-[190px] flex-1" />}
    </Pane>
  );
}
