// The top bar: one row that lies open on the page and turns to liquid glass once the page moves under it (styles/fruit.css). On a phone
// the links fold into a sheet that drops from the bar. Brand, the main links, the Conditions menu (Radix, its own chunk, loaded after first paint), Spotlight, the clock,
// language and theme, and the account menu under the round picture.
import { lazy, Suspense, useEffect, useState } from 'react';
import { Book, CalendarDays, ChefHat, ChevronDown, Foods, Home, LayoutGrid, ListChecks, Menu, Moon, Close, Pill, Scale, Search, type AppIcon } from '@/components/icons';
import { AccountLink } from '@/components/AccountLink';
import { LiquidPill, useLiquid } from '@/components/kit/liquid';
import { LanguageButton, PreferenceButtons } from '@/components/Preferences';
import { iconButtonClass } from '@/components/ui/button-styles';
import { useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import { onLink, usePath } from '@/lib/router';
import { sectionOf } from '@/lib/section';
import type { Bootstrap } from '@/lib/types';
import { useSettled } from '@/lib/settled';
import { cn } from '@/lib/utils';

const AccountMenu = lazy(() => import('@/components/AccountMenu'));
const ConditionsMenu = lazy(() => import('@/components/ConditionsMenu'));
const MenuSheet = lazy(() => import('@/components/MenuSheet').then((module) => ({ default: module.MenuSheet })));

export interface NavLink {
  href: string;
  label: string;
  Glyph: AppIcon;
  /** shown in the menu sheet and the dock's More, not in the crowded top bar */
  menuOnly?: boolean;
}

export function useLinks(): NavLink[] {
  const { translate } = useI18n();
  return [
    { href: '/', label: translate('nav.today'), Glyph: Home },
    { href: '/plan', label: translate('nav.plan'), Glyph: CalendarDays },
    { href: '/planner', label: translate('nav.meals'), Glyph: ListChecks },
    { href: '/foods', label: translate('nav.foods'), Glyph: Foods },
    { href: '/recipes', label: translate('nav.recipes'), Glyph: ChefHat },
    { href: '/read', label: translate('nav.read'), Glyph: Book },
    { href: '/medicines', label: translate('nav.medicines'), Glyph: Pill },
    { href: '/fasting', label: translate('nav.fasting'), Glyph: Moon, menuOnly: true },
    { href: '/tools/bmi', label: translate('nav.bmi'), Glyph: Scale, menuOnly: true },
  ];
}

export const navItem =
  'nav-link press inline-flex h-9 cursor-pointer items-center gap-2 whitespace-nowrap rounded-full px-3.5 text-[14.5px] font-medium';

/** Static twin of the Radix menu trigger, shown until the menu's chunk arrives (keeps Radix off the first paint). */
export function ConditionsTrigger() {
  const { translate } = useI18n();
  const path = usePath();
  return (
    <button type="button" className={navItem} aria-current={path.startsWith('/condition/') ? 'page' : undefined}>
      <LayoutGrid size={17} className="@max-[1459px]/bar:hidden" /> {translate('nav.conditions')} <ChevronDown size={14} />
    </button>
  );
}

function openSpotlight() {
  window.dispatchEvent(new Event('spotlight:open'));
}

export function MenuBar({ boot }: { boot: Bootstrap | undefined }) {
  const { translate } = useI18n();
  const path = usePath();
  const links = useLinks();
  const [open, setOpen] = useState(false);
  const settled = useSettled();
  const auth = useAuth();
  const section = sectionOf(path);
  const liquid = useLiquid<HTMLElement>(section);
  useEffect(() => {
    setOpen(false);
  }, [path]);
  // the phone tab bar's More button opens the same sheet
  useEffect(() => {
    const toggle = () => setOpen((now) => !now);
    window.addEventListener('menu:toggle', toggle);
    return () => window.removeEventListener('menu:toggle', toggle);
  }, []);
  return (
    <header data-chrome className="gutter @container/bar sticky top-0 z-40 pt-[calc(10px+env(safe-area-inset-top))]">
      <div className="open-bar flex h-14 min-w-0 items-center gap-2 rounded-full pl-3 pr-2">
        <a href="/" onClick={onLink} className="press flex shrink-0 items-center gap-2.5 rounded-full pr-1 text-title-3 font-bold tracking-[-0.018em]">
          <img src="/favicon.svg" alt="" width="32" height="32" />
          <span>{translate('app.name')}</span>
        </a>
        <nav ref={liquid.host} aria-label={translate('nav.main')} className="liquid-host ml-4 hidden min-w-0 items-center gap-0.5 xl:flex">
          <LiquidPill pill={liquid.pill} />
          {links.filter((link) => !link.menuOnly).map((link) => (
            <a key={link.href} href={link.href} onClick={onLink} className={navItem} aria-current={section === link.href ? 'page' : undefined}>
              <link.Glyph size={17} className="@max-[1459px]/bar:hidden" /> {link.label}
            </a>
          ))}
          {settled ? (
            <Suspense fallback={<ConditionsTrigger />}>
              <ConditionsMenu boot={boot} />
            </Suspense>
          ) : (
            <ConditionsTrigger />
          )}
        </nav>
        <span className="flex-1" />
        {/* below 1024 px the search stands beside the tab bar, within a thumb's reach */}
        <button type="button" onClick={openSpotlight} aria-label={translate('spotlight.button')} className="key press flex h-10 min-w-10 shrink-0 max-lg:hidden cursor-pointer items-center justify-center gap-2 rounded-full text-[14.5px] text-muted-foreground @min-[1460px]/bar:min-w-44 @min-[1460px]/bar:justify-start @min-[1460px]/bar:px-3.5 @min-[1460px]/bar:pr-2">
          <Search size={18} />
          <span className="hidden flex-1 text-start @min-[1460px]/bar:inline">{translate('spotlight.button')}</span>
          <kbd className="hidden rounded-full bg-[var(--track)] px-2 py-0.5 text-caption font-medium @min-[1460px]/bar:inline">⌘K</kbd>
        </button>
        <LanguageButton className="hidden @min-[320px]/bar:max-xl:grid" />
        <PreferenceButtons className="max-xl:hidden" />
        {auth.me ? (
          <Suspense fallback={<AccountLink name={auth.me.name} />}>
            <AccountMenu me={auth.me} />
          </Suspense>
        ) : (
          <a href={`/login?next=${encodeURIComponent(path)}`} onClick={onLink} className="press inline-flex h-10 shrink-0 items-center gap-1.5 whitespace-nowrap main-key rounded-full px-4 text-subhead font-semibold">
            {translate('auth.signIn')}
          </a>
        )}
        <button type="button" className={cn(iconButtonClass('md', 'ghost'), 'max-lg:hidden xl:hidden')} aria-expanded={open} aria-controls="menu-sheet" aria-label={translate('nav.menu')} onClick={() => setOpen(!open)}>
          <span key={String(open)} className="swap-in grid">
            {open ? <Close size={21} /> : <Menu size={21} />}
          </span>
        </button>
      </div>
      {open && (
        <Suspense fallback={null}>
          <MenuSheet boot={boot} links={links} onClose={() => setOpen(false)} />
        </Suspense>
      )}
    </header>
  );
}
