// The dishes of a meal: what each was, how many servings were eaten and what they brought.
import { FoodThumb } from '@/components/FoodRow';
import { Close } from '@/components/icons';
import { useI18n } from '@/lib/i18n';
import { shareInWords } from '@/lib/meals';
import { onLink } from '@/lib/router';
import type { DishMeal } from '@/lib/types';

export function DishLines({ dishes, onRemove }: Readonly<{ dishes: DishMeal[]; onRemove: (id: number) => Promise<unknown> }>) {
  const { translate, num } = useI18n();
  return dishes.map((dish) => (
    <li key={`dish-${dish.id}`} className="flex items-center gap-3 border-b py-2.5 last:border-0">
      <FoodThumb image={dish.image} cutout={null} name={dish.name} category="" size="size-11" />
      <span className="grid min-w-0 flex-1 leading-tight">
        {dish.recipe ? <a href={`/recipe/${dish.recipe}`} onClick={onLink} className="truncate text-subhead font-bold">{dish.name}</a> : <strong className="truncate text-subhead">{dish.name}</strong>}
        <span className="text-caption text-muted-foreground tabular-nums">{shareInWords(dish.eaten, translate)}</span>
      </span>
      <span className="text-subhead font-semibold tabular-nums">{dish.nutrients.kcal === null ? '—' : num(Math.round(dish.nutrients.kcal))}</span>
      <button type="button" onClick={() => void onRemove(dish.id)} aria-label={`${translate('planner.remove')}: ${dish.name}`} className="press grid size-9 place-items-center rounded-full text-muted-foreground hover:bg-danger-soft hover:text-avoid-ink">
        <Close size={16} />
      </button>
    </li>
  ));
}
