// The dishes somebody puts together, kept in this browser only. One of them is open; what is changed is kept at once.
import { usePersisted } from '@/lib/persisted';
import type { DishAsk } from '@/lib/types';

export type Dish = DishAsk & {
  id: string;
  name: string;
  method: string;
  /** of one serving when it was last counted, for the shelf */
  kcal: number | null;
};
export type Part = Dish['parts'][number];

type Shelf = { open: string; dishes: Dish[] };

export const MOST_PARTS = 40;
export const MOST_SERVINGS = 30;
export const MOST_GRAMS = 5000;
const MOST_DISHES = 50;
const START_GRAMS = 100;
/** Salt, spices and oil go in by the spoon. */
const START_GRAMS_KITCHEN = 5;

export const startGrams = (category: string): number => (category === 'kitchen' ? START_GRAMS_KITCHEN : START_GRAMS);

/** One press on plus or minus: fine where little goes in, larger where much does. */
export const stepFor = (grams: number): number => (grams < 30 ? 1 : grams < 200 ? 10 : 25);

const blank = (): Dish => ({ id: crypto.randomUUID?.() ?? String(Date.now()), name: '', servings: 2, method: '', kcal: null, parts: [] });
const isBlank = (dish: Dish): boolean => dish.parts.length === 0 && !dish.name.trim() && !dish.method.trim();

const freshShelf = (): Shelf => {
  const dish = blank();
  return { open: dish.id, dishes: [dish] };
};

export type Kitchen = {
  dish: Dish;
  /** those worth showing: with something in them */
  shelf: Dish[];
  change: (next: Partial<Dish>) => void;
  open: (id: string) => void;
  startNew: () => void;
  /** puts a dish made elsewhere on the shelf and opens it */
  add: (made: Omit<Dish, 'id'>) => void;
  remove: (id: string) => void;
};

export function useDishes(): Kitchen {
  const [kept, setKept] = usePersisted<Shelf>('pathya.dishes', freshShelf());
  const dish = kept.dishes.find((item) => item.id === kept.open) ?? kept.dishes[0] ?? blank();
  const withDish = (next: Dish): Shelf => ({ open: next.id, dishes: [next, ...kept.dishes.filter((item) => !isBlank(item))].slice(0, MOST_DISHES) });
  return {
    dish,
    shelf: kept.dishes.filter((item) => !isBlank(item)),
    change: (next) => setKept({ open: dish.id, dishes: kept.dishes.map((item) => (item.id === dish.id ? { ...item, ...next } : item)) }),
    open: (id) => setKept({ open: id, dishes: kept.dishes.filter((item) => item.id === id || !isBlank(item)) }),
    startNew: () => setKept(withDish(blank())),
    add: (made) => setKept(withDish({ ...blank(), ...made })),
    remove: (id) => {
      const rest = kept.dishes.filter((item) => item.id !== id);
      const first = rest[0];
      setKept(first ? { open: kept.open === id ? first.id : kept.open, dishes: rest } : freshShelf());
    },
  };
}
