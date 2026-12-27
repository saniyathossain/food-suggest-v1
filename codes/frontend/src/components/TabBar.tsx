// The phone tab bar: a floating capsule of glass at the bottom with five places, icon over label; the current one stands on a raised
// drop that glides to the next. More opens the same sheet as the top bar's menu (every link, conditions, language, theme). Hidden from 1024 px,
// where the top bar carries the links.
import { CalendarDays, ChefHat, Foods, Home, LayoutGrid, type AppIcon } from '@/components/icons';
import { useI18n } from '@/lib/i18n';
import { LiquidPill, useLiquid } from '@/components/kit/liquid';
import { onLink, usePath } from '@/lib/router';
import { isCooking, sectionOf } from '@/lib/section';
import { cn } from '@/lib/utils';

const item = 'ios-tab press grid min-w-0 flex-1 cursor-pointer justify-items-center gap-0.5 rounded-full px-1 pb-1.5 pt-1.5 text-[11px] font-medium leading-[1.35] text-muted-foreground transition-colors';

function Tab({ href, label, Glyph, current }: { href: string; label: string; Glyph: AppIcon; current: boolean }) {
  return (
    <a href={href} onClick={onLink} aria-current={current ? 'page' : undefined} className={cn(item, current && 'text-primary')}>
      <span className="grid h-7 place-items-center">
        <Glyph size={24} />
      </span>
      <span className="max-w-full truncate">{label}</span>
    </a>
  );
}

export function TabBar() {
  const { translate } = useI18n();
  const path = usePath();
  const section = sectionOf(path);
  const liquid = useLiquid<HTMLDivElement>(section);
  if (isCooking(path)) return null;
  const tabs = [
    { href: '/', label: translate('nav.today'), Glyph: Home },
    { href: '/plan', label: translate('nav.plan'), Glyph: CalendarDays },
    { href: '/foods', label: translate('nav.foods'), Glyph: Foods },
    { href: '/recipes', label: translate('nav.recipes'), Glyph: ChefHat },
  ];
  return (
    <nav data-chrome aria-label={translate('nav.main')} className="tabbar fixed inset-x-0 bottom-0 z-40 px-3 pb-[calc(8px+env(safe-area-inset-bottom))] lg:hidden">
      <div ref={liquid.host} className="liquid-host glass glass-dense mx-auto flex max-w-md items-stretch gap-0.5 rounded-full p-1.5">
        <LiquidPill pill={liquid.pill} />
        {tabs.map((tab) => (
          <Tab key={tab.href} {...tab} current={section === tab.href} />
        ))}
        <button type="button" data-menu-toggle onClick={() => window.dispatchEvent(new Event('menu:toggle'))} className={item}>
          <span className="grid h-7 place-items-center">
            <LayoutGrid size={24} />
          </span>
          <span className="max-w-full truncate">{translate('nav.more')}</span>
        </button>
      </div>
    </nav>
  );
}
