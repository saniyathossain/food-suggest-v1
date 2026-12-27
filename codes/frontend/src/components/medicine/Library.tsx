// All medicines: every generic medicine by name or group, with how it is taken, how many food notes and medicine conflicts it has.
// One bar of tools (search, group and when to take it with live counts, any order) and a cursor-paged grid that loads the next page as
// you scroll. Filters are remembered on the device. General information with a pharmacist-first message; it never suggests a dose.
import { MedicineCardView } from '@/components/medicine/MedicineCard';
import { CardsShape } from '@/components/kit/shapes';
import { useDeferredValue, useEffect, useRef } from 'react';
import { LayoutGrid } from '@/components/icons';
import { Clock, Pill } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { ErrorBox } from '@/components/kit/loaderror';
import { FilterBar } from '@/components/kit/filterbar';
import { useCursorList } from '@/lib/cursorlist';
import { useI18n } from '@/lib/i18n';
import { usePersisted } from '@/lib/persisted';
import type { FoodTiming, MedicineCard, MedicinePage } from '@/lib/types';
import { cn } from '@/lib/utils';

const TIMINGS: FoodTiming[] = ['empty_stomach', 'before_food', 'with_food', 'after_food', 'any'];
type Sort = 'az' | 'za' | 'conflicts' | 'food_notes' | 'drug_conflicts' | 'group' | 'timing';
const SORTS: Sort[] = ['az', 'za', 'conflicts', 'food_notes', 'drug_conflicts', 'group', 'timing'];
const SORT_LABEL = { az: 'az', za: 'za', conflicts: 'conflicts', food_notes: 'foodNotes', drug_conflicts: 'drugConflicts', group: 'group', timing: 'timing' } as const;
export function Library() {
  const { translate, lang, num } = useI18n();
  const [query, setQuery] = usePersisted('pathya.meds.q', '');
  const [groups, setGroups] = usePersisted<string[]>('pathya.meds.groups', []);
  const [timings, setTimings] = usePersisted<FoodTiming[]>('pathya.meds.timings', []);
  const [sort, setSort] = usePersisted<Sort>('pathya.meds.sort', 'az');
  const needle = useDeferredValue(query.trim());
  const key = `${lang}|${needle}|${groups.join()}|${timings.join()}|${sort}`;
  const params = `&q=${encodeURIComponent(needle)}&group=${groups.join()}&timing=${timings.join()}&sort=${sort}&limit=24`;
  const list = useCursorList<MedicineCard, MedicinePage>((cursor) => `/api/v1/library/medicines?lang=${lang}${params}${cursor ? `&cursor=${cursor}` : ''}`, key);
  const sentinel = useRef<HTMLDivElement>(null);
  useEffect(() => {
    const node = sentinel.current;
    if (!node || !list.more || !('IntersectionObserver' in window)) return;
    const observer = new IntersectionObserver((entries) => entries.some((entry) => entry.isIntersecting) && list.loadMore(), { rootMargin: '700px 0px' });
    observer.observe(node);
    return () => observer.disconnect();
  }, [list.more, list.items.length, list.loadMore]); // eslint-disable-line react-hooks/exhaustive-deps
  const reset = () => {
    setQuery('');
    setGroups([]);
    setTimings([]);
  };
  const facets = list.first?.groups ?? [];
  return (
    <div className="grid gap-6">
      <FilterBar
        label={translate('library.title')}
        query={query}
        onQuery={setQuery}
        placeholder={translate('library.search')}
        fields={[
          { key: 'group', label: translate('library.groups'), icon: LayoutGrid, picked: groups, onSet: setGroups, options: facets.map((group) => ({ value: group.slug, label: group.name, count: group.count })) },
          { key: 'timing', label: translate('library.when'), icon: Clock, picked: timings, onSet: (values) => setTimings(values as FoodTiming[]), options: TIMINGS.map((value) => ({ value, label: translate(`meds.foodOptions.${value}`), count: list.first?.timings.find((item) => item.value === value)?.count })) },
        ]}
        sort={{ value: sort, onChange: setSort, options: SORTS.map((item) => ({ value: item, label: item === 'conflicts' ? translate('library.mostNotes') : translate(`list.sorts.${SORT_LABEL[item]}`) })) }}
        count={list.first ? translate('list.results', { n: num(list.first.total) }) : ''}
        busy={list.busy}
        onReset={reset}
      />
      {list.error && <ErrorBox />}
      {list.first && list.items.length === 0 && <EmptyState icon={Pill} title={translate('library.emptyTitle')} lead={translate('library.emptyLead')} primary={{ label: translate('list.reset'), onClick: reset }} />}
      {!list.first && !list.error && (
        <CardsShape count={8} className="gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4" />
      )}
      {list.items.length > 0 && (
        <div className={cn('grid gap-5 sm:grid-cols-2 lg:grid-cols-3 xl:grid-cols-4 2xl:gap-6', list.busy && 'opacity-80')}>
          {list.items.map((item) => (
            <MedicineCardView key={item.slug} item={item} />
          ))}
        </div>
      )}
      <div ref={sentinel} aria-hidden className="h-px" />
    </div>
  );
}
