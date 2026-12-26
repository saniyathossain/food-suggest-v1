// The medicine library: every generic medicine by name or group, with how it is taken, how many food notes and medicine conflicts it has.
// One bar of tools (search, group and when to take it with live counts, any order) and a cursor-paged grid that loads the next page as
// you scroll. Filters are remembered on the device. General information with a pharmacist-first message; it never suggests a dose.
import { CardsShape } from '@/components/kit/shapes';
import { useDeferredValue, useEffect, useRef } from 'react';
import { LayoutGrid } from '@/components/icons';
import { Clock, Pill } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { ErrorBox } from '@/components/kit/loaderror';
import { FilterBar } from '@/components/kit/filterbar';
import { PageHead } from '@/components/kit/pagehead';
import { Thumb } from '@/components/kit/thumb';
import { Disclaimer } from '@/components/Sources';
import { useCursorList } from '@/lib/cursorlist';
import { useI18n } from '@/lib/i18n';
import { usePersisted } from '@/lib/persisted';
import { onLink } from '@/lib/router';
import type { FoodTiming, MedicineCard, MedicinePage } from '@/lib/types';
import { cn } from '@/lib/utils';

const TIMINGS: FoodTiming[] = ['empty_stomach', 'before_food', 'with_food', 'after_food', 'any'];
type Sort = 'az' | 'za' | 'conflicts' | 'food_notes' | 'drug_conflicts' | 'group' | 'timing';
const SORTS: Sort[] = ['az', 'za', 'conflicts', 'food_notes', 'drug_conflicts', 'group', 'timing'];
const SORT_LABEL = { az: 'az', za: 'za', conflicts: 'conflicts', food_notes: 'foodNotes', drug_conflicts: 'drugConflicts', group: 'group', timing: 'timing' } as const;
const TONES = ['var(--tone-sky)', 'var(--river)', 'var(--aubergine)', 'var(--coral)', 'var(--saffron)', 'var(--leaf)', 'var(--tone-rose)', 'var(--tone-iris)'];
const toneOf = (slug: string): string => TONES[[...slug].reduce((sum, char) => sum + char.charCodeAt(0), 0) % TONES.length] ?? TONES[0] ?? 'var(--primary)';

export function MedicineCardView({ item }: { item: MedicineCard }) {
  const { translate, num } = useI18n();
  return (
    <a href={`/medicines/${item.slug}`} onClick={onLink} className="surface group grid content-start gap-3 rounded-xl p-5">
      <div className="flex items-start gap-3">
        {(() => {
          const tile = (
            <span className="tile size-11 rounded-2xl" style={{ ['--tone' as string]: toneOf(item.group_slug) }}>
              <Pill size={20} />
            </span>
          );
          return item.image ? <Thumb src={`${item.image}?w=96`} className="size-11 shrink-0 rounded-2xl object-cover" fallback={tile} /> : tile;
        })()}
        <div className="grid min-w-0 gap-0.5">
          <strong className="truncate text-callout leading-tight transition-colors group-hover:text-primary">{item.name}</strong>
          <span className="truncate text-footnote text-muted-foreground">{item.group}</span>
        </div>
      </div>
      <p className="line-clamp-2 min-h-[2.6em] text-footnote text-muted-foreground">{item.how_to_take || translate('library.noLabel')}</p>
      <p className="flex flex-wrap gap-1.5 text-caption font-semibold">
        <span className="rounded-full bg-primary-soft px-2.5 py-1 text-primary">{translate(`meds.foodOptions.${item.food_timing}`)}</span>
        {item.food_notes > 0 && <span className="rounded-full bg-[var(--tint-butter)] px-2.5 py-1 text-[var(--tint-ink)]">{translate('library.foodNotes', { n: num(item.food_notes) })}</span>}
        {item.drug_conflicts > 0 && <span className="rounded-full bg-[var(--tint-blush)] px-2.5 py-1 text-[var(--tint-ink)]">{translate('library.drugConflicts', { n: num(item.drug_conflicts) })}</span>}
      </p>
    </a>
  );
}

export default function Medicines() {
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
    <main className="page grid gap-6">
      <PageHead icon={Pill} color="var(--tone-teal)" title={translate('library.title')} lead={translate('library.lead')} />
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
      <Disclaimer />
    </main>
  );
}
