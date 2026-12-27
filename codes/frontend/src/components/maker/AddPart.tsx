// The search for the next ingredient: the names in this browser answer at the letter; when none fits, the server is asked, which knows
// the other names of a food and forgives a slip. ↑ ↓ to move, Enter to add; the field stays open for the one after it.
import { useDeferredValue, useId, useState } from 'react';
import { FoodThumb } from '@/components/FoodRow';
import { Search } from '@/components/icons';
import { Plus } from '@/components/icons/page';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { FoodSearch } from '@/lib/types';
import { cn } from '@/lib/utils';

const MOST = 8;
const LEAST_LETTERS = 2;

/** Those with the words in their name, first the ones that begin with them. */
function byName(foods: FoodSearch[], words: string): FoodSearch[] {
  const about = foods.filter((food) => food.name.toLowerCase().includes(words) || food.slug.includes(words));
  const begins = (food: FoodSearch) => food.name.toLowerCase().startsWith(words);
  return [...about.filter(begins), ...about.filter((food) => !begins(food))].slice(0, MOST);
}

type Props = Readonly<{ foods: FoodSearch[]; taken: Set<string>; onAdd: (food: FoodSearch) => void; label?: string; hint?: string }>;

export function AddPart({ foods, taken, onAdd, label, hint }: Props) {
  const { translate, lang } = useI18n();
  const name = label ?? translate('maker.add');
  const [query, setQuery] = useState('');
  const [active, setActive] = useState(0);
  const listId = useId();
  const words = useDeferredValue(query.trim().toLowerCase());
  const open = foods.filter((food) => !taken.has(food.slug));
  const near = words ? byName(open, words) : [];
  const askServer = words.length >= LEAST_LETTERS && near.length === 0;
  const { data: far, loading } = useResource<FoodSearch[]>(askServer ? endpoints.foods(lang, words, '') : null);
  const shown = near.length > 0 ? near : (far ?? []).filter((food) => !taken.has(food.slug)).slice(0, MOST);
  const add = (food: FoodSearch | undefined) => {
    if (!food) return;
    onAdd(food);
    setQuery('');
    setActive(0);
  };
  const keys: Record<string, () => void> = {
    ArrowDown: () => setActive((at) => Math.min(at + 1, shown.length - 1)),
    ArrowUp: () => setActive((at) => Math.max(at - 1, 0)),
    Enter: () => add(shown[active]),
    Escape: () => setQuery(''),
  };
  return (
    <div className="grid gap-1.5">
      <label className="field flex h-12 items-center gap-2.5 rounded-full px-4">
        <Search size={18} className="shrink-0 text-muted-foreground" />
        <input
          type="search"
          role="combobox"
          aria-label={name}
          aria-expanded={shown.length > 0}
          aria-controls={listId}
          aria-activedescendant={shown[active] ? `${listId}-${active}` : undefined}
          autoComplete="off"
          enterKeyHint="done"
          value={query}
          placeholder={hint ?? translate('maker.addHint')}
          onChange={(event) => {
            setQuery(event.target.value);
            setActive(0);
          }}
          onKeyDown={(event) => {
            const act = keys[event.key];
            if (!act || !query) return;
            event.preventDefault();
            act();
          }}
          className="min-w-0 flex-1 bg-transparent text-callout outline-none placeholder:text-faint-foreground"
        />
      </label>
      <ul id={listId} role="listbox" aria-label={name} className="grid gap-0.5 sm:grid-cols-2">
        {shown.map((food, index) => (
          <li key={food.slug} role="presentation">
            <button
              type="button"
              id={`${listId}-${index}`}
              role="option"
              aria-selected={index === active}
              tabIndex={-1}
              onMouseMove={() => setActive(index)}
              onClick={() => add(food)}
              className={cn('press flex w-full cursor-pointer items-center gap-3 rounded-xl p-2 text-start transition-colors', index === active && 'bg-accent')}
            >
              <FoodThumb image={food.image} cutout={food.cutout} name={food.name} category={food.category} size="size-10" />
              <span className="min-w-0 flex-1 text-subhead font-semibold">{food.name}</span>
              <Plus size={17} className="shrink-0 text-muted-foreground" />
            </button>
          </li>
        ))}
      </ul>
      {askServer && !loading && shown.length === 0 && <p role="status" className="px-4 py-2 text-subhead text-muted-foreground">{translate('maker.none')}</p>}
    </div>
  );
}
