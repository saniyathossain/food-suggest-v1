// The kept dishes side by side: the open one on a drop, a key for a new one at the start. Signed in, the account's dishes stand here, and
// those that are in this browser only are named, with a key that takes them along as far as the plan has room.
import { CookingPot, Plus, Upload } from '@/components/icons/page';
import { Heading } from '@/components/kit/heading';
import { toast } from '@/components/kit/toast';
import { ActionButton } from '@/components/ui/action-button';
import { buttonClass } from '@/components/ui/button-styles';
import type { Kitchen } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import { whyRefused } from '@/lib/refusal';
import { onLink } from '@/lib/router';
import { cn } from '@/lib/utils';

function HereOnly({ count, most, room, takeAlong }: Readonly<{ count: number } & Pick<Kitchen, 'most' | 'room' | 'takeAlong'>>) {
  const { translate } = useI18n();
  const onTake = () => takeAlong().catch((error: unknown) => {
    toast(whyRefused(error, translate), 'bad');
    throw error;
  });
  return (
    <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-subhead">
      <p className="min-w-0 max-w-[62ch] text-muted-foreground">{translate(room > 0 ? 'maker.hereOnly' : 'maker.noRoom', { n: count, m: most ?? count })}</p>
      {room > 0 ? (
        <ActionButton variant="outline" icon={Upload} onClick={onTake}>{translate('maker.takeAlong')}</ActionButton>
      ) : (
        <a href="/pricing" onClick={onLink} className={buttonClass('outline', 'default')}>{translate('tiers.upgrade')}</a>
      )}
    </div>
  );
}

export function DishShelf({ dish, shelf, open, startNew, isAccountKnown, isHereOnly, most, room, takeAlong }: Kitchen) {
  const { translate, num } = useI18n();
  // one that is on its way is not worth a word
  const waiting = isAccountKnown ? shelf.filter((item) => isHereOnly(item.id) && item.owedTo === undefined).length : 0;
  return (
    <section className="grid gap-3">
      <Heading icon={CookingPot} as="h2">{translate('maker.mine')}</Heading>
      <ul className="maker-shelf">
        <li>
          <button type="button" onClick={startNew} className="maker-dish press text-primary"><Plus size={18} /> <strong>{translate('maker.fresh')}</strong></button>
        </li>
        {shelf.map((item) => (
          <li key={item.id}>
            <button type="button" aria-pressed={item.id === dish.id} onClick={() => open(item.id)} className={cn('maker-dish press', item.id === dish.id && 'chosen')}>
              <strong>{item.name.trim() || translate('maker.unnamed')}</strong>
              {item.kcal !== null && <small>{translate('maker.eachKcal', { n: num(item.kcal) })}</small>}
            </button>
          </li>
        ))}
      </ul>
      {waiting > 0 && <HereOnly count={waiting} most={most} room={room} takeAlong={takeAlong} />}
    </section>
  );
}
