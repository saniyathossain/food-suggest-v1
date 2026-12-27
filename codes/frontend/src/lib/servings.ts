// For how many people a recipe is shown. It stands in the address (`?servings=6`), so cook mode, a reload and a shared link keep it.
import { useState } from 'react';
import { asked, setAsked } from '@/lib/address';

export const MOST_SERVINGS = 20;

const NAME = 'servings';

function askedPeople(): number | null {
  const people = Number(asked(NAME));
  return Number.isInteger(people) && people >= 1 && people <= MOST_SERVINGS ? people : null;
}

/** null = as many as the recipe itself says. */
export function useServings(): [number | null, (people: number | null) => void] {
  const [people, setPeople] = useState(askedPeople);
  const choose = (next: number | null) => {
    setAsked(NAME, next === null ? '' : String(next));
    setPeople(next);
  };
  return [people, choose];
}

export const withServings = (path: string, people: number | null): string => (people === null ? path : `${path}?${NAME}=${people}`);
