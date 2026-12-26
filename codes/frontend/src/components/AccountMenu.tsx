// The menu under the round picture in the top bar, on every width: who is signed in, the way to each part of the account, and Sign out.
// Radix dropdown like ConditionsMenu, in its own chunk; until it arrives AccountLink stands in its place and opens the account page.
import { CreditCard, ChartLine, LogOut, Pill } from '@/components/icons/page';
import { KeyRound, UserRound, type AppIcon } from '@/components/icons';
import { Avatar, avatarKey } from '@/components/AccountLink';
import { DropdownMenu, DropdownMenuContent, DropdownMenuItem, DropdownMenuSeparator, DropdownMenuTrigger } from '@/components/ui/dropdown-menu';
import { isStaff } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import { navigate, usePath } from '@/lib/router';
import { leave } from '@/lib/signout';
import type { Me } from '@/lib/types';

const row = 'min-h-11 gap-3 px-3 font-medium [&_svg]:size-[18px] [&_svg]:text-muted-foreground';

export default function AccountMenu({ me }: { me: Me }) {
  const { t } = useI18n();
  const path = usePath();
  const places: { href: string; label: string; Glyph: AppIcon }[] = [
    { href: '/account', label: t.auth.menu.details, Glyph: UserRound },
    { href: '/account?tab=medicines', label: t.auth.menu.medicines, Glyph: Pill },
    { href: '/account?tab=history', label: t.auth.menu.history, Glyph: ChartLine },
    { href: '/account?tab=billing', label: t.auth.menu.billing, Glyph: CreditCard },
    ...(isStaff(me) ? [{ href: '/admin', label: t.nav.admin, Glyph: KeyRound }] : []),
  ];
  return (
    <DropdownMenu modal={false}>
      <DropdownMenuTrigger className={avatarKey} aria-label={`${t.auth.account}: ${me.name}`} aria-current={path === '/account' ? 'page' : undefined}>
        <Avatar name={me.name} />
      </DropdownMenuTrigger>
      <DropdownMenuContent sideOffset={12} align="end" collisionPadding={12} className="w-72 max-w-[calc(100vw-24px)]">
        <div className="flex items-center gap-3 px-3 pb-3 pt-2.5">
          <Avatar name={me.name} />
          <div className="min-w-0">
            <p className="truncate text-callout font-semibold">{me.name}</p>
            <p className="truncate text-footnote text-muted-foreground">{me.email}</p>
          </div>
        </div>
        <DropdownMenuSeparator className="mx-3" />
        {places.map(({ href, label, Glyph }) => (
          <DropdownMenuItem key={href} className={row} onSelect={() => navigate(href)}>
            <Glyph size={18} /> {label}
          </DropdownMenuItem>
        ))}
        <DropdownMenuSeparator className="mx-3" />
        <DropdownMenuItem className={row} onSelect={() => void leave(t.auth)}>
          <LogOut size={18} /> {t.auth.signOut}
        </DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
