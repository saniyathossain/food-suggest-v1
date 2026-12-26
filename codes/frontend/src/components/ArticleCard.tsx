// An article as a card: its photo, topics, title, the first lines and how long it takes to read. `lead` is the wide one that opens the list.
import { BookOpen } from '@/components/icons/page';
import { Photo } from '@/components/kit/photo';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import { topicName } from '@/lib/tags';
import type { PostCard } from '@/lib/types';
import { cn } from '@/lib/utils';

export function ArticleCard({ post, lead = false }: { post: PostCard; lead?: boolean }) {
  const { translate, words, num } = useI18n();
  return (
    <a href={`/read/${post.slug}`} onClick={onLink} className={cn('surface press group grid h-full overflow-hidden rounded-2xl', lead ? 'md:grid-cols-[minmax(0,1.2fr)_minmax(0,1fr)]' : 'grid-rows-[auto_1fr]')}>
      <Photo src={post.image} alt="" ratio={lead ? '16 / 10' : '16 / 9'} sizes={lead ? '(max-width: 768px) 100vw, 720px' : '(max-width: 640px) 100vw, 440px'} zoom tone="#7458c4" eager={lead} />
      <div className={cn('gap-2 p-5', lead ? 'grid content-start md:content-center md:p-8' : 'flex flex-col')}>
        <p className="flex flex-wrap gap-1.5">
          {post.tags.slice(0, 2).map((tag) => (
            <span key={tag} className="rounded-full bg-muted px-2 py-0.5 text-caption font-semibold text-muted-foreground">
              {topicName(tag, words)}
            </span>
          ))}
        </p>
        <h2 className={cn('font-bold leading-tight transition-colors group-hover:text-primary', lead ? 'text-title-1' : 'text-title-3')}>{post.title}</h2>
        <p className={cn('text-muted-foreground', lead ? 'text-body' : 'line-clamp-3 text-subhead')}>{post.excerpt}</p>
        <div className="mt-auto flex items-center gap-1.5 pt-1 text-footnote text-muted-foreground">
          <BookOpen size={14} /> {num(post.reading_minutes)} {translate('blog.read')}
        </div>
      </div>
    </a>
  );
}
