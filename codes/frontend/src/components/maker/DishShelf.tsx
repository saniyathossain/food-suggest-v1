// The dishes kept in this browser, side by side: the open one on a drop, a key for a new one at the start.
import { CookingPot, Plus } from '@/components/icons/page';
import { Heading } from '@/components/kit/heading';
import type { Kitchen } from '@/lib/dishes';
import { useI18n } from '@/lib/i18n';
import { cn } from '@/lib/utils';

export function DishShelf({ dish, shelf, open, startNew }: Kitchen) {
  const { translate, num } = useI18n();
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
    </section>
  );
}
