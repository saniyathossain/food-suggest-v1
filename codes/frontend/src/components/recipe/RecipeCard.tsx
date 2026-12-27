// A recipe card: the dish fills the card and melts into its own colours at the foot, where the name stands, with the time, the servings, the
// difficulty, the calories of one serving and how the dish fits the reader's own conditions (every condition when they have none) as counts per verdict.
import { Photo } from '@/components/kit/photo';
import { Clock, People, Youtube } from '@/components/icons/page';
import { VerdictCounts } from '@/components/Verdict';
import { endpoints, prefetch } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { RecipeCard as Card } from '@/lib/types';
import { cn } from '@/lib/utils';

export function RecipeCard({ recipe, mine = [], sizes, eager = false, className }: { recipe: Card; mine?: string[]; sizes: string; /** one of the first pictures of its page */ eager?: boolean; className?: string | undefined }) {
  const { translate, lang, num } = useI18n();
  const fit = mine.length > 0 ? recipe.fit.filter((entry) => mine.includes(entry.condition.slug)) : recipe.fit;
  const warm = () => prefetch(endpoints.recipe(recipe.slug, lang));
  return (
    <a href={`/recipe/${recipe.slug}`} onClick={onLink} onPointerEnter={warm} onFocus={warm} title={recipe.summary} className={cn('shot-card press group', className)}>
      <span data-shot className="shot-picture">
        <Photo src={recipe.image} alt="" ratio="auto" sizes={sizes} zoom melt eager={eager} tone="#e8a33d" className="size-full" />
      </span>
      {recipe.has_video && (
        <span className="shot-mark" title={translate('video.label')}>
          <Youtube size={17} />
          <span className="sr-only">{translate('video.label')}</span>
        </span>
      )}
      <span className="shot-words">
        <strong className="text-title-3 line-clamp-2 font-semibold">{recipe.title}</strong>
        <span className="shot-line">
          <span className="inline-flex items-center gap-1"><Clock size={14} /> {num(recipe.minutes)} {translate('recipes.minutes')}</span>
          <span className="inline-flex items-center gap-1"><People size={14} /> {num(recipe.servings)}</span>
          <span>{translate(`recipes.difficulty.${recipe.difficulty}`)}</span>
          {recipe.kcal !== null && <span>{num(recipe.kcal)} {translate('food.kcal')}</span>}
        </span>
        {fit.length > 0 && <span className="text-foreground"><VerdictCounts words verdicts={fit.map((entry) => entry.verdict)} /></span>}
      </span>
    </a>
  );
}
