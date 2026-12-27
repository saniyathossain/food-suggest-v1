// Finds a medicine of the library by name or group, for "check together": open to everybody. ↑ ↓ to move, Enter to take it.
import { useDeferredValue, useId, useState } from 'react';
import { Search } from '@/components/icons';
import { Plus } from '@/components/icons/page';
import { useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { MedicineCard, MedicinePage } from '@/lib/types';
import { cn } from '@/lib/utils';

const MOST = 6;

type Props = Readonly<{ taken: ReadonlySet<string>; onPick: (item: MedicineCard) => void }>;

export function PickMedicine({ taken, onPick }: Props) {
  const { translate, lang } = useI18n();
  const [query, setQuery] = useState('');
  const [active, setActive] = useState(0);
  const listId = useId();
  const words = useDeferredValue(query.trim());
  // before anything is typed: those with the most notes
  const page = useResource<MedicinePage>(`/api/v1/library/medicines?lang=${lang}&sort=conflicts&limit=24&q=${encodeURIComponent(words)}`);
  const shown = ((page.data ?? page.previous)?.items ?? []).filter((item) => !taken.has(item.slug)).slice(0, MOST);
  const pick = (item: MedicineCard | undefined) => {
    if (!item) return;
    onPick(item);
    setQuery('');
    setActive(0);
  };
  const keys: Record<string, () => void> = {
    ArrowDown: () => setActive((at) => Math.min(at + 1, shown.length - 1)),
    ArrowUp: () => setActive((at) => Math.max(at - 1, 0)),
    Enter: () => pick(shown[active]),
    Escape: () => setQuery(''),
  };
  return (
    <div className="grid gap-2.5">
      <label className="field flex h-12 items-center gap-2.5 rounded-full px-4">
        <Search size={18} className="shrink-0 text-muted-foreground" />
        <input
          type="search"
          role="combobox"
          aria-label={translate('library.checkAdd')}
          aria-expanded={shown.length > 0}
          aria-controls={listId}
          aria-activedescendant={shown[active] ? `${listId}-${active}` : undefined}
          autoComplete="off"
          enterKeyHint="done"
          maxLength={80}
          value={query}
          placeholder={translate('library.search')}
          onChange={(event) => {
            setQuery(event.target.value);
            setActive(0);
          }}
          onKeyDown={(event) => {
            const act = keys[event.key];
            if (!act || (event.key === 'Enter' && !query)) return;
            event.preventDefault();
            act();
          }}
          className="min-w-0 flex-1 bg-transparent text-callout outline-none placeholder:text-faint-foreground"
        />
      </label>
      <ul id={listId} role="listbox" aria-label={translate('library.checkAdd')} className="flex flex-wrap gap-2">
        {shown.map((item, at) => (
          <li key={item.slug} role="presentation" className="min-w-0">
            <button type="button" id={`${listId}-${at}`} role="option" aria-selected={query !== '' && at === active} title={item.group} onClick={() => pick(item)} className={cn('chip press max-w-full', query !== '' && at === active && 'chip-on')}>
              <Plus size={14} /> <span className="truncate">{item.name}</span>
            </button>
          </li>
        ))}
        {page.data && shown.length === 0 && <li className="text-subhead text-muted-foreground">{translate('library.emptyTitle')}</li>}
      </ul>
    </div>
  );
}
