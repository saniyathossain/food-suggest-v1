// An address that is no page: says so, offers the search and the way home, and three foods to start with. The server answers these
// addresses with 404 (backend services/shell.rs); a food or an article that no longer exists shows this page too.
import { Search } from '@/components/icons';
import { FoodCard } from '@/components/FoodCard';
import { Band } from '@/components/kit/band';
import { buttonClass } from '@/components/ui/button-styles';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { pickForToday } from '@/lib/plan';
import { onLink } from '@/lib/router';
import { useTitle } from '@/lib/title';
import type { FoodSearch } from '@/lib/types';

const OFFERED = 3;

function offered(foods: FoodSearch[]): FoodSearch[] {
  const worthy = foods.filter((food) => food.cutout !== null && food.verdicts.some((entry) => entry.verdict === 'recommended') && !food.verdicts.some((entry) => entry.verdict === 'avoid'));
  const picked: FoodSearch[] = [];
  for (let salt = 0; picked.length < Math.min(OFFERED, worthy.length); salt += 1) {
    const food = pickForToday(worthy.filter((item) => !picked.includes(item)), salt);
    if (!food) break;
    picked.push(food);
  }
  return picked;
}

export default function NotFound() {
  const { translate, lang } = useI18n();
  useTitle(translate('missing.title'));
  const { data, error } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const water = data?.find((food) => food.slug === 'water');
  return (
    <main className="page grid gap-6">
      <Band fruit="water" title={translate('missing.title')} alt="" picture={water?.cutout ? { src: water.cutout, transparent: true } : null} category="drinks" pending={!data && !error}>
        <p className="max-w-[52ch] text-callout">{translate('missing.lead')}</p>
        <div className="mt-1 flex flex-wrap gap-2.5">
          <button type="button" className={buttonClass('default', 'lg')} onClick={() => window.dispatchEvent(new Event('spotlight:open'))}>
            <Search /> {translate('missing.search')}
          </button>
          <a href="/" onClick={onLink} className={buttonClass('outline', 'lg')}>
            {translate('missing.home')}
          </a>
        </div>
      </Band>
      <div className="grid gap-4 sm:grid-cols-3">
        {offered(data ?? []).map((food) => (
          <FoodCard key={food.slug} food={food} sizes="(max-width: 640px) 90vw, 400px" />
        ))}
      </div>
    </main>
  );
}
