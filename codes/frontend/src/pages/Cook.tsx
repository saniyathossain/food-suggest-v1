// Cook mode of a recipe that has a page (components/cook/Kitchen draws it).
import { Kitchen } from '@/components/cook/Kitchen';
import { ErrorBox } from '@/components/kit/loaderror';
import { RouteBones } from '@/components/kit/routebones';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { whyMissing } from '@/lib/refusal';
import { useServings, withServings } from '@/lib/servings';
import type { Recipe } from '@/lib/types';
import NotFound from '@/pages/NotFound';

export default function Cook({ slug }: { slug: string }) {
  const { translate, lang } = useI18n();
  const [people] = useServings();
  const { data, error } = useResource<Recipe>(endpoints.recipe(slug, lang, people));
  if (error?.status === 404) return <NotFound />;
  if (error && !data) return <main className="page"><ErrorBox message={whyMissing(error, translate)} /></main>;
  if (!data) return <RouteBones path={`/recipe/${slug}/cook`} />;
  return <Kitchen recipe={data} back={withServings(`/recipe/${slug}`, people)} eaten={data.figures ? { recipe: slug } : null} />;
}
