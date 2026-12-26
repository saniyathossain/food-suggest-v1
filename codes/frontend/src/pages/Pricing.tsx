// Plans: every tier and what it includes, straight from the tiers the super admin set (names, prices, limits). The
// signed-in account's tier is marked. A paid tier opens its checkout (months, gateway) right in its card; the gateways are
// the ones the super admin switched on, so the page changes with them and never needs a deploy.
import { lazy, Suspense, useState } from 'react';
import { Check, Crown, Minus } from '@/components/icons/page';
import { TierBones } from '@/components/kit/bones';
import { ErrorBox } from '@/components/kit/loaderror';
import { Button } from '@/components/ui/button';
import { endpoints, useResource } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { isSwitch } from '@/lib/features';
import { useI18n } from '@/lib/i18n';
import { navigate } from '@/lib/router';
import type { Tier } from '@/lib/types';
import { cn } from '@/lib/utils';

const Checkout = lazy(() => import('@/components/billing/Checkout').then((module) => ({ default: module.Checkout })));

export default function Pricing() {
  const { translate, lang, num } = useI18n();
  const { me } = useAuth();
  const { data, error } = useResource<Tier[]>(endpoints.tiers(lang));
  const [buying, setBuying] = useState('');
  const value = (feature: Tier['features'][number]) => {
    if (feature.feature === 'spotlight') return translate('tiers.searchReach').split('|')[feature.value - 1] ?? num(feature.value);
    if (isSwitch(feature.feature)) return feature.value ? translate('tiers.yes') : translate('tiers.no');
    return feature.value < 0 ? translate('tiers.unlimited') : num(feature.value);
  };
  return (
    <main className="page grid gap-8">
      <header className="mx-auto grid max-w-2xl gap-3 text-center">
        <h1 className="text-display">{translate('tiers.title')}</h1>
        <p className="text-callout text-muted-foreground">{translate('tiers.lead')}</p>
      </header>
      {error && <ErrorBox />}
      {!data && !error && <TierBones />}
      {data && (
        <div className="grid gap-5 md:grid-cols-3">
          {data.map((tier, position) => {
            const mine = me?.tier.slug === tier.slug;
            const featured = position === 1;
            return (
              <section key={tier.slug} className={cn('grid content-start gap-5 p-6', featured ? 'promo' : 'surface rounded-xl')}>
                <div className="grid content-start gap-1 md:min-h-[5.25rem]">
                  <p className="flex items-center gap-2 text-title-3 font-bold">
                    {featured && <Crown size={18} className="text-primary" />} {tier.name}
                    {mine && <span className="main-key rounded-full px-2 py-0.5 text-caption">{translate('tiers.current')}</span>}
                  </p>
                  <p className="text-subhead text-muted-foreground">{tier.summary}</p>
                </div>
                <p className="flex items-baseline gap-1">
                  {tier.price_bdt === null ? <span className={tier.is_default ? 'numeral text-[36px]' : 'flex h-9 items-end text-title-3 font-semibold'}>{tier.is_default ? translate('tiers.free') : translate('tiers.notOnSale')}</span> : (
                    <>
                      <span className="numeral text-[36px]">৳{num(tier.price_bdt)}</span>
                      <span className="text-subhead text-muted-foreground">/ {translate('tiers.month')}</span>
                    </>
                  )}
                </p>
                <ul className="grid gap-2.5">
                  {tier.features.map((feature) => (
                    <li key={feature.feature} className="flex items-start justify-between gap-3 text-subhead">
                      <span className="flex items-start gap-2">
                        {feature.value === 0 ? <Minus size={16} className="mt-1 shrink-0 text-faint-foreground" /> : <Check size={16} className="mt-1 shrink-0" />}
                        {feature.feature === 'spotlight' ? translate('tiers.searchCovers') : translate(`tiers.features.${feature.feature}`)}
                      </span>
                      <strong className={cn('text-right tabular-nums', feature.value === 0 && 'font-normal text-faint-foreground')}>{value(feature)}</strong>
                    </li>
                  ))}
                </ul>
                {!me && tier.is_default && <Button onClick={() => navigate('/register')}>{translate('auth.signUp')}</Button>}
                {!me && !tier.is_default && tier.price_bdt !== null && (
                  <Button variant="outline" onClick={() => navigate(`/login?next=${encodeURIComponent('/pricing')}`)}>{translate('billing.signIn')}</Button>
                )}
                {me && !tier.is_default && tier.price_bdt !== null && buying !== tier.slug && (
                  <Button onClick={() => setBuying(tier.slug)}>{mine ? translate('billing.renew') : translate('tiers.upgrade')}</Button>
                )}
                {me && buying === tier.slug && (
                  <Suspense fallback={null}>
                    <Checkout tier={tier} />
                  </Suspense>
                )}
              </section>
            );
          })}
        </div>
      )}
    </main>
  );
}
