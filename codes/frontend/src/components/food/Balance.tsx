// "How 100 g fits a day": a tick gauge for energy, a radar of what it brings (protein, fibre, iron, calcium, potassium) and bars for
// what to watch (sugar, saturated fat, sodium) against a daily limit with the overshoot hatched, and one plain sentence about it
// (worked out from the numbers, never invented). Shares of a typical adult's day (lib/reference.ts): general guidance, not advice.
import { Heading } from '@/components/kit/heading';
import { Droplet } from '@/components/icons/page';
import { LimitBars, Plate, Radar, TickGauge, type Axis, type LimitRow } from '@/components/charts';
import { useI18n } from '@/lib/i18n';
import { DAILY_KCAL, GET, share, WATCH } from '@/lib/reference';
import type { Nutrients } from '@/lib/types';

/** where the energy comes from, in the colours of the nutrition ring */
const ENERGY = [
  { key: 'protein_g', perGram: 4, color: 'var(--river)' },
  { key: 'carb_g', perGram: 4, color: 'var(--saffron)' },
  { key: 'fat_g', perGram: 9, color: 'var(--coral)' },
] as const;
const MIN_AXES = 3;
const GOOD_SHARE = 0.15;
const HIGH_SHARE = 0.25;
/** The radar's outer ring is half a day: 100 g of one food rarely covers more, and a full-day ring would leave the shape a dot. */
const RADAR_FULL = 0.5;

export function Balance({ nutrients }: { nutrients: Nutrients }) {
  const { translate, words, num } = useI18n();
  const percent = (value: number) => `${num(Math.round(value * 100))}%`;
  const name = (id: string) => (words.food as unknown as Record<string, string>)[id] ?? id;
  const brings = GET.flatMap(({ key, id, daily }) => {
    const value = share(nutrients, key, daily);
    return value === null ? [] : [{ id, value }];
  });
  const watch = WATCH.flatMap(({ key, id, limit }) => {
    const value = share(nutrients, key, limit);
    return value === null ? [] : [{ id, value }];
  });
  const energy = nutrients.kcal === null ? null : nutrients.kcal / DAILY_KCAL;
  if (brings.length < MIN_AXES && watch.length === 0 && energy === null) return null;

  const axes: Axis[] = brings.map(({ id, value }) => ({ key: id, label: name(id), value: value / RADAR_FULL }));
  const rows: LimitRow[] = watch.map(({ id, value }) => ({ key: id, label: name(id), value, display: `${percent(value)} ${translate('food.ofLimit')}`, over: translate('food.overLimit') }));
  const best = [...brings].sort((first, second) => second.value - first.value)[0];
  const high = [...watch].sort((first, second) => second.value - first.value)[0];
  const parts = [
    best && best.value >= GOOD_SHARE ? translate('food.insightGood', { 0: name(best.id).toLowerCase(), 1: percent(best.value) }) : null,
    high && high.value >= HIGH_SHARE ? translate('food.insightWatch', { 0: name(high.id).toLowerCase(), 1: percent(high.value) }) : null,
  ].filter((part): part is string => part !== null);

  return (
    <section aria-labelledby="balance-title" className="grid gap-5 border-t pt-6">
      <div className="grid gap-1">
        <Heading icon={Droplet} id="balance-title">{translate('food.balance')}</Heading>
        <p className="text-subhead text-muted-foreground">{translate('food.balanceLead')}</p>
      </div>
      <div className="grid items-center gap-6 md:grid-cols-[minmax(0,14rem)_minmax(0,1fr)_minmax(0,1fr)]">
        {energy !== null && (
          <div className="mx-auto grid justify-items-center gap-1">
            <TickGauge value={energy} color="var(--saffron)" label={translate('food.energyShare')}>
              <span className="numeral text-title-1 font-bold leading-none">{percent(energy)}</span>
              <span className="mt-1 max-w-[7rem] text-balance text-caption leading-tight text-muted-foreground">{translate('food.energyShare')}</span>
            </TickGauge>
          </div>
        )}
        {brings.length >= MIN_AXES && (
          <figure className="grid gap-1.5">
            <Radar axes={axes} color="var(--river)" ariaLabel={`${translate('food.brings')}: ${brings.map((item) => `${name(item.id)} ${percent(item.value)}`).join(', ')}`} />
            <figcaption className="text-center text-caption text-muted-foreground">{translate('food.radarScale')}</figcaption>
          </figure>
        )}
        {rows.length > 0 && (
          <div className="grid gap-3">
            <h4 className="text-subhead font-semibold">{translate('food.watch')}</h4>
            <LimitBars rows={rows} limitLabel={translate('food.limitNote')} />
          </div>
        )}
      </div>
      {parts.length > 0 && (
        <p className="surface-soft flex items-center gap-3 rounded-2xl p-4 text-subhead">
          <Plate portions={ENERGY.map(({ key, perGram, color }) => ({ value: (nutrients[key] ?? 0) * perGram, color }))} className="size-14" />
          <span>{parts.join(' ')}</span>
        </p>
      )}
      <p className="text-caption text-muted-foreground">{translate('food.referenceNote')}</p>
    </section>
  );
}
