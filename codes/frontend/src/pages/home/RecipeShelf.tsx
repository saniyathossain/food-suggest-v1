// Recipes on the front page: a shelf of the dishes with cooking videos, and the way to all of them.
import { ArrowRight, ChefHat } from '@/components/icons/page';
import { Carousel } from '@/components/kit/carousel';
import { SectionTitle } from '@/components/kit/section';
import { RecipeCard } from '@/components/recipe/RecipeCard';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { RecipeCard as Card } from '@/lib/types';

export default function RecipeShelf() {
  const { translate, lang } = useI18n();
  const { data, error } = useResource<Card[]>(endpoints.recipes(lang));
  if (!data && !error) return <span aria-hidden className="block h-[500px] md:h-[435px] lg:h-[410px]" />;
  if (!data || data.length === 0) return null;
  return (
    <section aria-labelledby="shelf-title">
      <SectionTitle icon={ChefHat} id="shelf-title" title={translate('landing.recipesTitle')} lead={translate('landing.recipesLead')}>
        <a href="/recipes" onClick={onLink} className="press inline-flex h-10 items-center gap-1.5 rounded-full border bg-card px-4 text-subhead font-semibold hover:bg-muted">
          {translate('landing.allRecipes')} <ArrowRight size={16} />
        </a>
      </SectionTitle>
      <Carousel label={translate('landing.recipesTitle')} previous={translate('common.previous')} next={translate('common.next')}>
        {data.slice(0, 10).map((recipe) => (
          <RecipeCard key={recipe.slug} recipe={recipe} sizes="(max-width: 640px) 78vw, 300px" className="w-[min(78vw,290px)]" />
        ))}
      </Carousel>
    </section>
  );
}
