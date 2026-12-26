// The visitor's first screen: one giant headline (its letters swell near the pointer), today's food as a huge cut-out under it, two callouts
// of glass that point at it (./Callouts, after the first paint), and one capsule of glass with the search and the plan key. The food is
// chosen by the server (boot.front.pick: in season, advised, avoided nowhere) and is the page's largest paint: eager, preloaded with
// exactly these sizes (backend services/home.rs).
import { Suspense, useRef } from 'react';
import { Search } from '@/components/icons';
import { Cutout } from '@/components/kit/cutout';
import { Swell } from '@/components/kit/swell';
import { buttonClass } from '@/components/ui/button-styles';
import { extra } from '@/lib/extra';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Bootstrap } from '@/lib/types';

const Callouts = extra(() => import('./Callouts'));
const PICK_SIZES = '(max-width: 640px) 400px, 530px';

export function Hero({ boot }: { boot: Bootstrap }) {
  const { translate, lang } = useI18n();
  const { pick } = boot.front;
  const find = useRef<HTMLDivElement>(null);
  return (
    <section aria-labelledby="hero-title" className="front">
      <Swell id="hero-title" text={translate('front.title')} lang={lang} className="front-title" />
      {pick && (
        <a href={`/food/${pick.slug}`} onClick={onLink} className="front-food" tabIndex={-1} aria-hidden>
          <Cutout src={pick.cutout} eager shadow={false} ratio="5 / 3" sizes={PICK_SIZES} />
        </a>
      )}
      <Suspense fallback={null}>
        <Callouts front={boot.front} find={find} />
      </Suspense>
      <div ref={find} className="front-find glass">
        <button type="button" onClick={() => window.dispatchEvent(new Event('spotlight:open'))}>
          <Search size={20} />
          <span>{translate('home.find')}</span>
        </button>
        <a href="#builder" className={buttonClass('default', 'lg')}>{translate('front.plan')}</a>
      </div>
    </section>
  );
}
