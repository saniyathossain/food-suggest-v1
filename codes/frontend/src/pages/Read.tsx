// Articles: short, sourced explainers. The newest leads as a large card; the rest follow as a grid; topics narrow the list.
import { useDeferredValue } from 'react';
import { BookOpen, Hash } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { RevealMore, useReveal } from '@/components/kit/reveal';
import { FilterBar } from '@/components/kit/filterbar';
import { ofToday, PlateOfPhoto, Stage } from '@/components/kit/stage';
import { POST_SORTS, postOrder, type PostSort } from '@/lib/sorts';
import { ArticleListBones } from '@/components/kit/bones';
import { ErrorBox } from '@/components/kit/loaderror';
import { Photo } from '@/components/kit/photo';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { usePersisted } from '@/lib/persisted';
import { onLink } from '@/lib/router';
import type { PostCard } from '@/lib/types';
import { cn } from '@/lib/utils';

/** a read this short fits a tea break */
const QUICK = 2;

const label = (tag: string) => tag.replace(/-/g, ' ');

export function ArticleCard({ post, lead = false }: { post: PostCard; lead?: boolean }) {
  const { t, num } = useI18n();
  return (
    <a href={`/read/${post.slug}`} onClick={onLink} className={cn('surface group grid h-full overflow-hidden rounded-2xl', lead ? 'md:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]' : 'grid-rows-[auto_1fr]')}>
      <Photo src={post.image} alt="" ratio={lead ? '16 / 10' : '16 / 9'} sizes={lead ? '(max-width: 768px) 100vw, 720px' : '(max-width: 640px) 100vw, 440px'} zoom tone="#7458c4" eager={lead} />
      <div className={cn('gap-2 p-5', lead ? 'grid content-start md:content-center md:p-8' : 'flex flex-col')}>
        <p className="flex flex-wrap gap-1.5">
          {post.tags.slice(0, 2).map((tag) => (
            <span key={tag} className="rounded-full bg-muted px-2 py-0.5 text-caption font-semibold capitalize text-muted-foreground">
              {label(tag)}
            </span>
          ))}
        </p>
        <h2 className={cn('font-bold leading-tight transition-colors group-hover:text-primary', lead ? 'text-title-1' : 'text-title-3')}>{post.title}</h2>
        <p className={cn('text-muted-foreground', lead ? 'text-body' : 'line-clamp-3 text-subhead')}>{post.excerpt}</p>
        <div className="mt-auto flex items-center gap-1.5 pt-1 text-footnote text-muted-foreground">
          <BookOpen size={14} /> {num(post.reading_minutes)} {t.blog.read}
        </div>
      </div>
    </a>
  );
}

export default function Read() {
  const { t, lang, num } = useI18n();
  const { data, error } = useResource<PostCard[]>(endpoints.posts(lang));
  const [query, setQuery] = usePersisted('pathya.read.q', '');
  const [tags, setTags] = usePersisted<string[]>('pathya.read.tags', []);
  const [sort, setSort] = usePersisted<PostSort>('pathya.read.sort', 'newest');
  const needle = useDeferredValue(query.trim().toLowerCase());
  const matches = (post: PostCard) => !needle || `${post.title} ${post.excerpt}`.toLowerCase().includes(needle);
  // a topic's count is what choosing it would show now (the search words kept), and only topics two articles share are offered
  const counts = new Map<string, number>();
  data?.filter(matches).forEach((post) => post.tags.forEach((item) => counts.set(item, (counts.get(item) ?? 0) + 1)));
  const topics = [...new Set(data?.flatMap((post) => post.tags).filter((item) => (data?.filter((post) => post.tags.includes(item)).length ?? 0) > 1))];
  const shown = data?.filter((post) => matches(post) && (tags.length === 0 || post.tags.some((item) => tags.includes(item)))).sort(postOrder[sort]);
  const filtering = needle !== '' || tags.length > 0;
  const reveal = useReveal(shown, `${needle}${tags.join()}${sort}`, 9);
  const reset = () => {
    setQuery('');
    setTags([]);
  };
  const [first, ...rest] = reveal.visible ?? [];
  const lead = !filtering && sort === 'newest' && first?.image ? first : undefined;
  const grid = lead ? rest : reveal.visible ?? [];
  const pictured = ofToday(data?.filter((post) => post.image) ?? []);
  return (
    <main className="page grid gap-6">
      <Stage
        color="var(--tone-iris)"
        title={t.stage.read}
        soft={t.stage.readSoft}
        lead={t.blog.lead}
        caption={t.stage.readQuick.replace('{n}', num(QUICK))}
        part={data?.filter((post) => post.reading_minutes <= QUICK).length}
        total={data?.length ?? 0}
        rows={[...topics].map((topic) => ({ label: label(topic), part: data?.filter((post) => post.tags.includes(topic)).length ?? 0 })).sort((first, second) => second.part - first.part).slice(0, 3)}
        plate={<PlateOfPhoto dish={pictured && { href: `/read/${pictured.slug}`, name: pictured.title, src: pictured.image ?? '' }} />}
      />
      <FilterBar
        label={t.blog.title}
        query={query}
        onQuery={setQuery}
        placeholder={t.list.articleSearch}
        fields={[{ key: 'topic', label: t.list.topics, icon: Hash, picked: tags, onSet: setTags, options: topics.map((item) => ({ value: item, label: label(item), count: counts.get(item) ?? 0 })) }]}
        sort={{ value: sort, onChange: setSort, options: POST_SORTS.map((item) => ({ value: item, label: t.list.sorts[item] })) }}
        count={shown ? t.list.results.replace('{n}', num(shown.length)) : ''}
        busy={!data}
        onReset={reset}
      />
      <div className="grid gap-5">
        {error && <ErrorBox />}
        {!data && !error && <ArticleListBones />}
        {shown?.length === 0 && <EmptyState icon={BookOpen} title={t.journey.empty.articlesTitle} lead={t.journey.empty.articlesLead} primary={{ label: t.list.reset, onClick: reset }} />}
        {lead && <ArticleCard post={lead} lead />}
        {grid.length > 0 && (
          <div className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
            {grid.map((post) => (
              <ArticleCard key={post.slug} post={post} />
            ))}
          </div>
        )}
        <RevealMore {...reveal} />
      </div>
    </main>
  );
}
