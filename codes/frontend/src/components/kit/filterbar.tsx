// The tools of a list, one capsule of glass: search, the Filters menu, the order, how many are shown and how they
// are laid out. What is chosen stands under it as pills: press one to open its filter, press its cross to take it away. Every list page
// uses this one, so the tools look and work alike everywhere.
import { useEffect, useRef, useState } from 'react';
import { LayoutGrid, Search } from '@/components/icons';
import { ListRows, X } from '@/components/icons/page';
import { FilterMenu, type FilterField } from '@/components/kit/filtermenu';
import { Rolling } from '@/components/kit/rolling';
import { SortSelect } from '@/components/kit/sortselect';
import { Segmented } from '@/components/ui/segmented';
import { useI18n } from '@/lib/i18n';

export type ListView = 'grid' | 'list';
const NAMED = 2;

type Props<Sort extends string> = Readonly<{
  label: string;
  query: string;
  onQuery: (query: string) => void;
  placeholder: string;
  fields: FilterField[];
  sort: { value: Sort; options: { value: Sort; label: string }[]; onChange: (value: Sort) => void };
  /** how many are shown, in words; empty while the list loads */
  count: string;
  busy?: boolean | undefined;
  view?: { value: ListView; onChange: (value: ListView) => void } | undefined;
  onReset: () => void;
}>;

/** Whether the capsule stands under the top bar with the list passing behind it: only then it needs a live blur. */
function useStuck() {
  const bar = useRef<HTMLDivElement>(null);
  const [stuck, setStuck] = useState(false);
  useEffect(() => {
    const node = bar.current;
    if (!node || !('IntersectionObserver' in window)) return undefined;
    // the capsule stops 76 px from the top: a root that begins one pixel lower cuts it exactly while it is held there
    const observer = new IntersectionObserver(([entry]) => setStuck(Boolean(entry && entry.intersectionRatio < 1 && entry.boundingClientRect.top <= 77)), { rootMargin: '-77px 0px 0px', threshold: 1 });
    observer.observe(node);
    return () => observer.disconnect();
  }, []);
  return { bar, stuck };
}

export function AskedPill({ field, onOpen }: { field: FilterField; onOpen: () => void }) {
  const { translate, num } = useI18n();
  const names = field.picked.map((value) => field.options.find((option) => option.value === value)?.label ?? value);
  const rest = names.length - NAMED;
  return (
    <li className="asked-pill">
      <button type="button" onClick={onOpen} title={names.join(', ')} className="cursor-pointer">
        <field.icon size={14} />
        <span>{field.label}</span>
        <b>{names.slice(0, NAMED).join(', ')}</b>
        {rest > 0 && <small>+{num(rest)}</small>}
      </button>
      <button type="button" aria-label={`${translate('list.remove')}: ${field.label}`} onClick={() => field.onSet([])} className="cursor-pointer">
        <X size={13} />
      </button>
    </li>
  );
}

export function FilterBar<Sort extends string>({ label, query, onQuery, placeholder, fields, sort, count, busy = false, view, onReset }: Props<Sort>) {
  const { translate } = useI18n();
  const [opened, setOpened] = useState<string | null>(null);
  const { bar, stuck } = useStuck();
  // while the list is on its way its choices are not known yet: the key holds its place, so the line does not grow when they arrive
  const offered = busy ? fields : fields.filter((field) => field.options.length > 0);
  const asked = offered.filter((field) => field.picked.length > 0);
  return (
    <div ref={bar} className="filter-bar no-print" data-stuck={stuck ? '' : undefined}>
      <div className="filtering" role="search" aria-label={label} aria-busy={busy}>
        <div className="filter-line">
          <label className="search-lens">
            <Search size={17} />
            <span className="sr-only">{label}</span>
            <input type="search" value={query} maxLength={80} placeholder={placeholder} onChange={(event) => onQuery(event.target.value)} />
            {query && (
              <button type="button" aria-label={translate('list.clearSearch')} onClick={() => onQuery('')} className="cursor-pointer">
                <X size={14} />
              </button>
            )}
          </label>
          <FilterMenu fields={offered} opened={opened} onOpen={setOpened} count={count} />
          <SortSelect label={translate('list.sort')} {...sort} />
          <span className="line-count" aria-live="polite">
            <Rolling text={count} />
          </span>
          {view && (
            <Segmented<ListView>
              label={translate('list.view')}
              value={view.value}
              onChange={view.onChange}
              className="view-switch"
              options={[
                { value: 'grid', name: translate('list.cards'), label: <LayoutGrid size={17} /> },
                { value: 'list', name: translate('list.rows'), label: <ListRows size={17} /> },
              ]}
            />
          )}
        </div>
        {(asked.length > 0 || query.trim() !== '') && (
          <div className="asked-line">
            {asked.length > 0 && (
              <ul className="asked-pills" aria-label={translate('list.now')}>
                {asked.map((field) => (
                  <AskedPill key={field.key} field={field} onOpen={() => setOpened(field.key)} />
                ))}
              </ul>
            )}
            <button type="button" className="quiet-btn cursor-pointer" onClick={onReset}>
              {translate('list.reset')}
            </button>
          </div>
        )}
      </div>
    </div>
  );
}
