// What the first screen says beside today's food: how many foods there are to look up, and what this one is. Two callouts of liquid glass, and
// the same bend for the search capsule that lies over the food. Its own chunk: none of it is needed for the first paint.
import type { RefObject } from 'react';
import { Callout } from '@/components/kit/callout';
import { useBend } from '@/lib/bend';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap } from '@/lib/types';

export default function Callouts({ front, find }: { front: Bootstrap['front']; find: RefObject<HTMLDivElement | null> }) {
  const { t, num } = useI18n();
  const { pick, foods } = front;
  useBend(find, 'blur(5px) saturate(1.6)');
  if (!pick) return null;
  return (
    <>
      <Callout side="start" href="/foods" title={t.front.foods.replace('{n}', num(foods))} note={t.front.foodsNote} />
      <Callout side="end" href={`/food/${pick.slug}`} title={pick.name} note={t.front.helps.replace('{n}', num(pick.helps))} />
    </>
  );
}
