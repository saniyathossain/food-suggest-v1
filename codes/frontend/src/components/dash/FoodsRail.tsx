// Eight foods to eat more of today, as they look: a row of pictures, each a link to its food.
import { RailShape } from '@/components/kit/shapes';
import { FoodThumb } from '@/components/FoodRow';
import { ArrowRight, ThumbsUp } from '@/components/icons/page';
import { useI18n } from '@/lib/i18n';
import { pickForToday } from '@/lib/plan';
import { onLink } from '@/lib/router';
import { Pane } from './Pane';

export type RailFood = { slug: string; name: string; image: string | null; cutout: string | null; category: string };

const PLACES = [0, 1, 2, 3, 4, 5, 6, 7];

export function FoodsRail({ foods, className }: { foods: readonly RailFood[] | undefined; className?: string }) {
  const { translate } = useI18n();
  // foods with a cut-out first: they sit on the pane like the ones in the tiles
  const pictured = (foods ?? []).filter((food) => food.cutout !== null);
  const pool = pictured.length >= PLACES.length ? pictured : [...(foods ?? [])];
  const shown = PLACES.map((salt) => pickForToday(pool, salt * 7)).filter((food, index, all): food is RailFood => food !== undefined && all.indexOf(food) === index);
  return (
    <Pane icon={ThumbsUp} id="eatmore-title" title={translate('home.eatMore')} className={className} aside={<a href="/foods" onClick={onLink} className="dash-more">{translate('dash.seeFoods')} <ArrowRight size={16} /></a>}>
      {foods ? <ul className="food-rail">
        {shown.map((food) => (
          <li key={food.slug}>
            <a href={`/food/${food.slug}`} onClick={onLink}>
              <FoodThumb image={food.image} cutout={food.cutout} name="" category={food.category} size="size-20" />
              <span>{food.name}</span>
            </a>
          </li>
        ))}
      </ul> : <RailShape />}
    </Pane>
  );
}
