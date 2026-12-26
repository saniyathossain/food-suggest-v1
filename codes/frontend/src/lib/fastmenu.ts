// A fasting mode's menus (PlanDto.menu): which one belongs to a fast, and where a dish leads.
import type { DishBrief, FastMenu, MenuMeal, MenuStep } from '@/lib/types';

/** The meal of a fast: the menus come round again, so fast 11 has the first menu. */
export const mealOf = (menu: FastMenu, step: MenuStep): MenuMeal | undefined => menu.sets[(step.number - 1) % menu.sets.length]?.find((meal) => meal.slot === step.slot);

/** The next sehri, iftar or dinner from now. */
export function nextMealOf(menu: FastMenu | null | undefined, slot: string | undefined): MenuMeal | undefined {
  const step = menu?.next.find((item) => item.slot === slot);
  return menu && step ? mealOf(menu, step) : undefined;
}

export const dishHref = (dish: DishBrief): string => (dish.kind === 'recipe' ? `/recipe/${dish.slug}` : `/food/${dish.slug}`);
