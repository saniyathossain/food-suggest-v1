// Articles: short, sourced explainers. The newest leads as a large card; the rest follow as a grid; topics narrow the list.
import { useDeferredValue } from 'react';
import { BookOpen, Hash } from '@/components/icons/page';
import { EmptyState } from '@/components/journey/EmptyState';
import { RevealMore, useReveal } from '@/components/kit/reveal';
import { FilterBar } from '@/components/kit/filterbar';
import { ofToday, PlateOfPhoto, Stage } from '@/components/kit/stage';
import { POST_SORTS, postOrder, type PostSort } from '@/lib/sorts';
import { ArticleListBones } from '@/components/kit/bones';
import { ArticleCard } from '@/components/ArticleCard';
import { ErrorBox } from '@/components/kit/loaderror';
import { endpoints, useResource } from '@/lib/api';
import { useShuffle } from '@/lib/shuffle';
import { useI18n } from '@/lib/i18n';
import { topicName } from '@/lib/tags';
import { usePersisted } from '@/lib/persisted';
import type { PostCard } from '@/lib/types';

/** a read this short fits a tea break */
const QUICK = 2;

export default function Read() {
  const { translate, words, lang, num } = useI18n();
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
  const list = useShuffle<HTMLDivElement>();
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
        title={translate('stage.read')}
        soft={translate('stage.readSoft')}
        lead={translate('blog.lead')}
        caption={translate('stage.readQuick', { n: num(QUICK) })}
        part={data?.filter((post) => post.reading_minutes <= QUICK).length}
        total={data?.length ?? 0}
        rows={[...topics].map((topic) => ({ label: topicName(topic, words), part: data?.filter((post) => post.tags.includes(topic)).length ?? 0 })).sort((first, second) => second.part - first.part).slice(0, 3)}
        plate={<PlateOfPhoto dish={pictured && { href: `/read/${pictured.slug}`, name: pictured.title, src: pictured.image ?? '' }} />}
      />
      <FilterBar
        label={translate('blog.title')}
        query={query}
        onQuery={setQuery}
        placeholder={translate('list.articleSearch')}
        fields={[{ key: 'topic', label: translate('list.topics'), icon: Hash, picked: tags, onSet: setTags, options: topics.map((item) => ({ value: item, label: topicName(item, words), count: counts.get(item) ?? 0 })) }]}
        sort={{ value: sort, onChange: setSort, options: POST_SORTS.map((item) => ({ value: item, label: translate(`list.sorts.${item}`) })) }}
        count={shown ? translate('list.results', { n: num(shown.length) }) : ''}
        busy={!data}
        onReset={reset}
      />
      <div className="grid gap-5">
        {error && <ErrorBox />}
        {!data && !error && <ArticleListBones />}
        {shown?.length === 0 && <EmptyState icon={BookOpen} title={translate('journey.empty.articlesTitle')} lead={translate('journey.empty.articlesLead')} primary={{ label: translate('list.reset'), onClick: reset }} />}
        {lead && <ArticleCard post={lead} lead />}
        {grid.length > 0 && (
          <div ref={list} className="grid gap-5 sm:grid-cols-2 lg:grid-cols-3">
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
