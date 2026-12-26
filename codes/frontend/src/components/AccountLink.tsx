// The round picture in the top bar, and its plain link to the account page: what stands there until the menu's chunk (AccountMenu) arrives.
import { UserRound } from '@/components/icons';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';

export const avatarKey = 'press grid shrink-0 cursor-pointer place-items-center rounded-full';

export function Avatar({ name }: { name: string }) {
  return (
    <span aria-hidden className="main-key grid size-10 shrink-0 place-items-center rounded-full text-subhead font-bold">
      {name.trim().charAt(0).toUpperCase() || <UserRound size={18} />}
    </span>
  );
}

export function AccountLink({ name }: { name: string }) {
  const { translate } = useI18n();
  return (
    <a href="/account" onClick={onLink} aria-label={`${translate('auth.account')}: ${name}`} className={avatarKey}>
      <Avatar name={name} />
    </a>
  );
}
