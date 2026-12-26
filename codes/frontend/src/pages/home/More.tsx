// The rest of Today, in its own chunk (after first paint): conditions (feature + shelf), swaps that help (river band), today's tip.
import { Conditions } from './Conditions';
import { Swaps } from './Swaps';
import { Tip } from './Tip';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { Bootstrap, FoodSearch } from '@/lib/types';

export default function HomeMore({ boot }: { boot: Bootstrap }) {
  const { lang } = useI18n();
  const { data: foods } = useResource<FoodSearch[]>(endpoints.foods(lang, '', ''));
  return (
    <>
      <Conditions boot={boot} />
      <div className="grid gap-4 lg:grid-cols-[minmax(0,1fr)_20rem] lg:has-[>:only-child]:grid-cols-1">
        {foods ? <Swaps foods={foods} /> : <span aria-hidden className="shimmer block h-[560px] rounded-xl md:h-[275px]" />}
        <Tip />
      </div>
    </>
  );
}
