// The dishes somebody puts together. Signed out they stay in this browser. Signed in they are kept in the account: what is changed is written
// here first and goes there when the hand rests, so nothing is lost without a connection; once it has arrived this browser lets go of it.
import { useEffect, useState } from 'react';
import { ApiError, endpoints, refresh, send, useResource } from '@/lib/api';
import { useAuth } from '@/lib/auth';
import { useI18n } from '@/lib/i18n';
import { usePersisted } from '@/lib/persisted';
import type { DishAsk, KeptDish, KeptDishes } from '@/lib/types';

export type Dish = DishAsk & {
  id: string;
  name: string;
  method: string;
  /** of one serving when it was last counted, for the shelf */
  kcal: number | null;
  /** on its way to this account */
  owedTo?: number | undefined;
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
const REST_MS = 900;

export const startGrams = (category: string): number => (category === 'kitchen' ? START_GRAMS_KITCHEN : START_GRAMS);

/** One press on plus or minus: fine where little goes in, larger where much does. */
export const stepFor = (grams: number): number => (grams < 30 ? 1 : grams < 200 ? 10 : 25);

/** The server takes letters, digits and hyphens as a dish's key, eight at the least. */
const newId = (): string => crypto.randomUUID?.() ?? `dish-${Date.now()}`;
const blank = (): Dish => ({ id: newId(), name: '', servings: 2, method: '', kcal: null, parts: [] });
const isBlank = (dish: Dish): boolean => dish.parts.length === 0 && !dish.name.trim() && !dish.method.trim();

const freshShelf = (): Shelf => {
  const dish = blank();
  return { open: dish.id, dishes: [dish] };
};

const fromAccount = ({ key, name, servings, method, kcal, parts }: KeptDish): Dish => ({ id: key, name, servings, method, kcal, parts: parts.map(({ food, form, grams }) => ({ food, form, grams })) });
const words = ({ name, servings, method, parts }: Dish): string => JSON.stringify({ name, servings, method, parts });

export type Kitchen = {
  dish: Dish;
  /** those worth showing: with something in them, the account's and this browser's */
  shelf: Dish[];
  /** whether a dish is in this browser only */
  isHereOnly: (id: string) => boolean;
  isSignedIn: boolean;
  /** the account's own list is here */
  isAccountKnown: boolean;
  /** how many dishes the plan keeps; null = no limit or not known yet */
  most: number | null;
  /** how many more fit in the account, and what takes the ones of this browser there */
  room: number;
  takeAlong: () => Promise<void>;
  change: (next: Partial<Dish>) => void;
  open: (id: string) => void;
  startNew: () => void;
  /** puts a dish made elsewhere on the shelf and opens it */
  add: (made: Omit<Dish, 'id'>) => void;
  remove: (id: string) => Promise<void>;
};

export function useDishes(): Kitchen {
  const { lang } = useI18n();
  const { me } = useAuth();
  const isSignedIn = me !== null;
  const list = endpoints.myDishes(lang);
  const account = useResource<KeptDishes>(isSignedIn ? list : null);
  const [kept, setKept] = usePersisted<Shelf>('pathya.dishes', freshShelf());
  const [spare] = useState(blank);
  const inAccount = account.data?.dishes ?? [];
  const here = new Set(kept.dishes.map((item) => item.id));
  // what is written here is newer than what the account has
  const all = [...kept.dishes, ...inAccount.filter((item) => !here.has(item.key)).map(fromAccount)];
  const dish = all.find((item) => item.id === kept.open) ?? all[0] ?? spare;
  const isHereOnly = (id: string) => here.has(id) && !inAccount.some((item) => item.key === id);
  const most = account.data?.most ?? null;
  const room = !account.data ? 0 : most === null ? MOST_DISHES : Math.max(0, most - inAccount.length);

  const put = (next: Dish) => setKept((now) => ({ open: next.id, dishes: [next, ...now.dishes.filter((item) => item.id !== next.id && !isBlank(item))].slice(0, MOST_DISHES) }));

  /** To the account; what was changed on the way stays here and goes next. */
  const take = async (sent: Dish): Promise<void> => {
    try {
      await send(endpoints.myDish(sent.id, lang), 'PUT', { name: sent.name, method: sent.method, servings: sent.servings, parts: sent.parts });
    } catch (error) {
      // the plan is full: it stays in this browser. Anything else is tried again with the next change or visit
      if (error instanceof ApiError && error.status > 0 && error.status < 500) setKept((now) => ({ ...now, dishes: now.dishes.map((item) => (item.id === sent.id ? { ...item, owedTo: undefined } : item)) }));
      throw error;
    }
    await refresh(list);
    setKept((now) => ({ ...now, dishes: now.dishes.filter((item) => item.id !== sent.id || words(item) !== words(sent)) }));
  };

  const owed = me ? kept.dishes.find((item) => item.owedTo === me.id && !isBlank(item)) : undefined;
  const owedWords = owed && words(owed);
  useEffect(() => {
    if (!owed) return;
    const timer = window.setTimeout(() => void take(owed).catch(() => undefined), REST_MS);
    return () => window.clearTimeout(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps -- the words of the dish say when there is something to send
  }, [owed?.id, owedWords]);

  return {
    dish,
    shelf: all.filter((item) => !isBlank(item)),
    isHereOnly,
    isSignedIn,
    isAccountKnown: account.data !== undefined,
    most,
    room,
    takeAlong: async () => {
      const going = kept.dishes.filter((item) => !isBlank(item) && isHereOnly(item.id)).slice(0, room);
      for (const item of going) await take(item);
    },
    change: (next) => {
      const isInAccount = !here.has(dish.id) && inAccount.some((item) => item.key === dish.id);
      // its calories the account counts by itself
      if (isInAccount && Object.keys(next).every((key) => key === 'kcal')) return;
      // one that was made on this device before stays here until it is taken along
      const isAccounts = dish.owedTo !== undefined || isBlank(dish) || inAccount.some((item) => item.key === dish.id);
      const changed = { ...dish, ...next, owedTo: isAccounts ? me?.id : undefined };
      setKept((now) => ({ open: dish.id, dishes: here.has(dish.id) ? now.dishes.map((item) => (item.id === dish.id ? changed : item)) : [changed, ...now.dishes] }));
    },
    open: (id) => setKept((now) => ({ open: id, dishes: now.dishes.filter((item) => item.id === id || !isBlank(item)) })),
    startNew: () => put(blank()),
    add: (made) => put({ ...blank(), ...made, owedTo: me?.id }),
    remove: async (id) => {
      if (inAccount.some((item) => item.key === id)) {
        await send(endpoints.myDish(id, lang), 'DELETE');
        await refresh(list);
      }
      const next = all.find((item) => item.id !== id && !isBlank(item));
      setKept((now) => {
        const dishes = now.dishes.filter((item) => item.id !== id);
        return next ? { open: next.id, dishes } : freshShelf();
      });
    },
  };
}
