// What Pathya holds, as six big tiles under the first screen of the visitor's page. Its own chunk, after the first paint.
import { endpoints, useResource } from '@/lib/api';
import { useFasting } from '@/lib/fasting';
import { useI18n } from '@/lib/i18n';
import { useLean } from '@/lib/lean';
import { usePrefs } from '@/lib/prefs';
import type { Bootstrap, FoodSearch } from '@/lib/types';
import { ConditionsTile, DayTile, MealTile, picturesOfToday, RecipesTile, SeasonTile, WaterTile } from './tiles';

export default function Bento({ boot }: { boot: Bootstrap }) {
  const { translate, lang } = useI18n();
  const group = useLean<HTMLDivElement>('.fruit-tile');
  const { data: foods } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  const { profile, fasting: saved } = usePrefs();
  const fasts = boot.modes.some((mode) => mode.slug === profile?.mode && mode.kind === 'religious_fast');
  const ask = profile?.place ? { place: profile.place, method: profile.time_method ?? null, night: profile.night ?? null } : { place: saved.place ?? '', method: saved.method, night: saved.night };
  const { data: fasting } = useFasting(ask, fasts);
  const pictures = picturesOfToday(foods ?? [], boot.front.pick?.slug);
  return (
    <div ref={group} className="fruit-grid" role="group" aria-label={translate('more.insideTitle')}>
      <MealTile boot={boot} />
      <SeasonTile boot={boot} foods={foods} food={pictures.season} />
      <RecipesTile boot={boot} food={pictures.recipes} />
      <WaterTile food={pictures.water} fasting={fasts ? fasting : null} />
      <ConditionsTile boot={boot} food={pictures.conditions} />
      <DayTile food={pictures.day} />
    </div>
  );
}
