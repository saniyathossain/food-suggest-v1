// The phone tab bar, the same as in the app: a capsule of clear glass with five places and the search on a drop of its own beside it. The
// chosen place stands under a lens that glides to the next. While a page is read downwards the capsule draws in to its chosen sign, and a press
// on that sign brings it back. More opens the same sheet as the top bar's menu. Hidden from 1024 px, where the top bar carries the links.
import { CalendarDays, ChefHat, Foods, Home, LayoutGrid, Search, type AppIcon } from '@/components/icons';
import { useDrawnIn } from '@/lib/drawin';
import { useI18n } from '@/lib/i18n';
import { LiquidPill, useLiquid } from '@/components/kit/liquid';
import { onLink, usePath } from '@/lib/router';
import { isCooking, sectionOf } from '@/lib/section';

function Sign({ label, Glyph }: { label: string; Glyph: AppIcon }) {
  return (
    <>
      <span className="grid h-7 place-items-center">
        <Glyph size={24} />
      </span>
      <span className="max-w-full truncate">{label}</span>
    </>
  );
}

export function TabBar() {
  const { translate } = useI18n();
  const path = usePath();
  const section = sectionOf(path);
  const liquid = useLiquid<HTMLDivElement>(section);
  const [isSmall, widen] = useDrawnIn(path);
  if (isCooking(path)) return null;
  const tabs = [
    { href: '/', label: translate('nav.today'), Glyph: Home },
    { href: '/plan', label: translate('app.tabPlan'), Glyph: CalendarDays },
    { href: '/foods', label: translate('nav.foods'), Glyph: Foods },
    { href: '/recipes', label: translate('nav.recipes'), Glyph: ChefHat },
  ];
  const Here = tabs.find((tab) => tab.href === section)?.Glyph ?? LayoutGrid;
  return (
    <nav data-chrome data-small={isSmall || undefined} aria-label={translate('nav.main')} className="tabbar lg:hidden">
      {/* a key that reaches a place brings the whole bar back */}
      <div ref={liquid.host} onFocus={widen} className="liquid-host glass dock-wide">
        <LiquidPill pill={liquid.pill} />
        {tabs.map((tab) => (
          <a key={tab.href} href={tab.href} onClick={onLink} aria-current={section === tab.href ? 'page' : undefined} className="dock-tab press">
            <Sign {...tab} />
          </a>
        ))}
        <button type="button" data-menu-toggle onClick={() => window.dispatchEvent(new Event('menu:toggle'))} className="dock-tab press">
          <Sign label={translate('nav.more')} Glyph={LayoutGrid} />
        </button>
      </div>
      {/* only for a finger: the places themselves stay within reach of keys and screen readers */}
      <button type="button" tabIndex={-1} aria-hidden onClick={widen} className="glass dock-drop dock-here">
        <Here size={24} />
      </button>
      <button type="button" aria-label={translate('spotlight.button')} onClick={() => window.dispatchEvent(new Event('spotlight:open'))} className="glass dock-drop dock-search press">
        <Search size={23} />
      </button>
    </nav>
  );
}
