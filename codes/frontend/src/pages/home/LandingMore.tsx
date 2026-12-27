// More of the front page for a visitor: a shelf of articles, the sources it is
// built on, and common questions. Its own chunk, loaded after the first paint.
import { Heading } from '@/components/kit/heading';
import { ArrowRight, BookOpen, Check, ShieldKey, Info } from '@/components/icons/page';
import { Carousel } from '@/components/kit/carousel';
import { SectionTitle } from '@/components/kit/section';
import { ArticleCard } from '@/components/ArticleCard';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { PostCard } from '@/lib/types';
import { tone } from '@/lib/utils';

const SOURCES = ['NHS', 'WHO', 'NIH · MedlinePlus', 'Harvard T.H. Chan', 'British Heart Foundation', 'Diabetes UK', 'USDA FoodData Central', 'Bangladesh Dietary Guidelines'];

function Articles() {
  const { translate, lang } = useI18n();
  const { data, error } = useResource<PostCard[]>(endpoints.posts(lang));
  // its place is held while the list is on its way, so what stands below does not jump
  if (!data && !error) return <span aria-hidden className="block h-[588px] min-[375px]:h-[575px] md:h-[520px]" />;
  if (!data || data.length === 0) return null;
  return (
    <section aria-labelledby="articles-title">
      <SectionTitle icon={BookOpen} id="articles-title" title={translate('more.readTitle')} lead={translate('more.readLead')}>
        <a href="/read" onClick={onLink} className="press inline-flex h-10 items-center gap-1.5 rounded-full border bg-card px-4 text-subhead font-semibold hover:bg-muted">
          {translate('more.allArticles')} <ArrowRight size={16} />
        </a>
      </SectionTitle>
      <Carousel label={translate('more.readTitle')} previous={translate('common.previous')} next={translate('common.next')}>
        {data.slice(0, 8).map((post) => (
          <div key={post.slug} className="flex w-[min(82vw,340px)] flex-col *:flex-1">
            <ArticleCard post={post} />
          </div>
        ))}
      </Carousel>
    </section>
  );
}

function Trust() {
  const { translate } = useI18n();
  return (
    <section aria-labelledby="trust-title" data-fruit="water" className="juice grid content-start gap-5 p-5 sm:p-6">
      <div className="grid gap-3">
        <span aria-hidden className="tile size-11 rounded-lg" style={tone('var(--river)')}><ShieldKey size={22} /></span>
        <Heading icon={ShieldKey} as="h2" id="trust-title" className="text-title-2">{translate('more.trustTitle')}</Heading>
        <p className="text-subhead text-muted-foreground">{translate('more.trustLead')}</p>
      </div>
      <ul className="flex flex-wrap gap-2">
        {SOURCES.map((source) => (
          <li key={source} className="inline-flex items-center surface gap-1.5 rounded-full px-3 py-1.5 text-footnote font-semibold">
            <Check size={15} className="text-recommended-ink" /> {source}
          </li>
        ))}
      </ul>
    </section>
  );
}

function Questions() {
  const { translate } = useI18n();
  const items = translate('more.faq').split(';;').map((pair) => pair.split('||') as [string, string]);
  return (
    <section aria-labelledby="faq-title" className="surface grid content-start gap-3 rounded-xl p-5 sm:p-6">
      <div className="grid gap-1">
        <Heading icon={Info} as="h2" id="faq-title" className="text-title-2">{translate('more.faqTitle')}</Heading>
        <p className="text-subhead text-muted-foreground">{translate('more.faqLead')}</p>
      </div>
      <div className="divide-y">
        {items.map(([question, answer]) => (
          <details key={question} className="group py-3.5">
            <summary className="flex cursor-pointer list-none items-center justify-between gap-4 text-callout font-semibold [&::-webkit-details-marker]:hidden">
              {question}
              <span aria-hidden className="grid size-8 shrink-0 place-items-center rounded-full bg-accent transition-transform duration-200 group-open:rotate-45">+</span>
            </summary>
            <p className="mt-3 text-subhead text-muted-foreground">{answer}</p>
          </details>
        ))}
      </div>
    </section>
  );
}

export default function LandingMore() {
  return (
    <>
      <Articles />
      <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_minmax(0,1.5fr)]">
        <Trust />
        <Questions />
      </div>
    </>
  );
}
