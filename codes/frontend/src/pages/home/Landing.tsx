// Today for a visitor who is not signed in: the public front page. The first screen (one headline, today's food), the tiles in the colours of
// fruit, how Pathya works in three steps, the plan builder to try without an account, recipes with videos, then the shared reading below
// (conditions, swaps, tip) and a band that invites them to keep it all with a free account. What lies
// below the first screens arrives when the reader moves (components/kit/later).
import { lazy, Suspense } from 'react';
import { ArrowRight } from '@/components/icons/page';
import { Sparkles } from '@/components/icons';
import { Later } from '@/components/kit/later';
import { PageDock } from '@/components/kit/dock';
import { Hero } from './Hero';
import { buttonClass } from '@/components/ui/button-styles';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Bootstrap } from '@/lib/types';

const Bento = lazy(() => import('./Bento'));
const Builder = lazy(() => import('./Builder'));
const HomeMore = lazy(() => import('./More'));
const RecipeShelf = lazy(() => import('./RecipeShelf'));
const LandingMore = lazy(() => import('./LandingMore'));

function How() {
  const { t, num } = useI18n();
  const steps = t.landing.steps.split(';').map((step) => step.split('|') as [string, string]);
  return (
    <section aria-labelledby="how-title" data-fruit="almond" className="juice grid gap-4 p-5 sm:p-6">
      <h2 id="how-title" className="text-title-2">{t.landing.howTitle}</h2>
      <ol className="rise grid gap-3 md:grid-cols-3">
        {steps.map(([title, detail], index) => (
          <li key={title} className="surface grid grid-cols-[auto_minmax(0,1fr)] content-start gap-x-3 gap-y-0.5 rounded-lg p-4">
            <span aria-hidden className="tile row-span-2 size-9 rounded-md text-callout font-bold tabular-nums [--tone:var(--mango)]">{num(index + 1)}</span>
            <h3 className="text-headline">{title}</h3>
            <p className="text-subhead text-muted-foreground">{detail}</p>
          </li>
        ))}
      </ol>
    </section>
  );
}

function Invite() {
  const { t } = useI18n();
  return (
    <section className="promo grid gap-5 p-6 sm:p-8 lg:grid-cols-[minmax(0,1fr)_auto] lg:items-center">
      <div className="grid max-w-2xl gap-2">
        <h2 className="text-title-1">{t.landing.ctaTitle}</h2>
        <p className="text-callout text-muted-foreground">{t.landing.ctaLead}</p>
      </div>
      <div className="flex flex-wrap gap-3">
        <a href="/register" onClick={onLink} className={buttonClass('default', 'lg')}>
          <Sparkles size={18} /> {t.landing.ctaSignUp}
        </a>
        <a href="/login" onClick={onLink} className="key press inline-flex h-12 items-center gap-2 rounded-full px-6 text-callout font-semibold">
          {t.landing.ctaSignIn} <ArrowRight size={17} />
        </a>
      </div>
    </section>
  );
}

export function Landing({ boot }: { boot: Bootstrap }) {
  const { t } = useI18n();
  return (
    <div className="home grid gap-10 lg:gap-12">
      <div className="grid gap-6 lg:gap-8">
        <Hero boot={boot} />
        <Suspense fallback={<span className="block h-[1180px] sm:h-[776px] xl:h-[512px]" />}>
          <Bento boot={boot} />
        </Suspense>
      </div>
      <How />
      <Later place="h-[820px] md:h-[550px] lg:h-[380px]">
        <Suspense fallback={<span className="shimmer block h-[820px] rounded-xl md:h-[550px] lg:h-[380px]" />}>
          <Builder boot={boot} />
        </Suspense>
      </Later>
      <Later place="h-[500px] md:h-[435px] lg:h-[410px]">
        <Suspense fallback={<span className="block h-[500px] md:h-[435px] lg:h-[410px]" />}>
          <RecipeShelf />
        </Suspense>
      </Later>
      <Later place="h-[1240px] md:h-[950px] lg:h-[730px]">
        <Suspense fallback={<span className="block h-[1240px] md:h-[950px] lg:h-[730px]" />}>
          <HomeMore boot={boot} />
        </Suspense>
      </Later>
      <Later place="h-[2070px] md:h-[1640px] lg:h-[1210px]">
        <Suspense fallback={<span className="block h-[2070px] md:h-[1640px] lg:h-[1210px]" />}>
          <LandingMore />
        </Suspense>
      </Later>
      <Invite />
      <PageDock
        parts={[
          { id: 'builder', label: t.dock.try },
          { id: 'shelf-title', label: t.nav.recipes },
          { id: 'conditions-title', label: t.nav.conditions },
          { id: 'articles-title', label: t.nav.read },
          { id: 'faq-title', label: t.dock.questions },
        ]}
      />
    </div>
  );
}
