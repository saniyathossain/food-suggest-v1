// One condition: the opening band (a food it is advised to eat, the name and what it is on clear glass), sticky segmented tabs (foods ·
// when to eat · habits) that stay under the top bar while the page scrolls, verdict lanes as colour-coded columns (one at a time on a phone),
// then sources.
import { useState } from 'react';
import { Icon, Utensils } from '@/components/icons';
import { Clock, HeartHandshake } from '@/components/icons/page';
import { Crumbs } from '@/components/journey/Crumbs';
import { PlanNext } from '@/components/journey/NextStep';
import { ConditionFacts } from '@/components/condition/ConditionFacts';
import { LinkedWith } from '@/components/links/LinkedWith';
import { FoodRow } from '@/components/FoodRow';
import { Insight } from '@/components/Insight';
import { Lanes } from '@/components/Lanes';
import { ConditionBones } from '@/components/kit/routeskeleton';
import { ErrorBox } from '@/components/kit/loaderror';
import { PageDock } from '@/components/kit/dock';
import { Band, fruitOf } from '@/components/kit/band';
import { FadeIn, MotionRoot } from '@/components/motion';
import { Fineprint } from '@/components/Sources';
import { HabitGrid, TimingList } from '@/components/Timing';
import { Segmented } from '@/components/ui/segmented';
import { VerdictCounts, VERDICTS, verdictColor } from '@/components/Verdict';
import { endpoints, useResource } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import type { ConditionDetail } from '@/lib/types';
import { QUIET } from '@/lib/utils';
import NotFound from '@/pages/NotFound';

type Tab = 'foods' | 'timing' | 'habits';

function Cover({ data }: { data: ConditionDetail }) {
  const picture = data.pick ? { src: data.pick.cutout, transparent: true } : data.image ? { src: data.image, transparent: false } : null;
  return (
    <Band
      fruit={fruitOf(data.pick?.category)}
      title={data.name}
      picture={picture}
      alt={data.pick?.name ?? ''}
      category={data.pick?.category}
      before={
        <span aria-hidden className="tile size-12 rounded-md" style={QUIET}>
          <Icon name={data.icon} size={26} />
        </span>
      }
    >
      <p className="max-w-[58ch] text-callout">{data.summary}</p>
      <VerdictCounts words verdicts={VERDICTS.flatMap((verdict) => data.foods[verdict].map(() => verdict))} />
    </Band>
  );
}

function Body({ data }: { data: ConditionDetail }) {
  const { t, num } = useI18n();
  const [tab, setTab] = useState<Tab>('foods');
  return (
    <div className="grid gap-8">
      <Cover data={data} />
      <ConditionFacts details={data.details} />
      <div className="sticky top-[78px] z-20 -my-2 py-2">
        <Segmented<Tab>
          size="lg"
          label={data.name}
          value={tab}
          onChange={setTab}
          className="seg-solid"
          options={[
            { value: 'foods', label: <><Utensils size={18} /> {t.condition.foods}</> },
            { value: 'timing', label: <><Clock size={18} /> {t.condition.timing} · {num(data.timing.length)}</> },
            { value: 'habits', label: <><HeartHandshake size={18} /> {t.condition.habits} · {num(data.habits.length)}</> },
          ]}
        />
      </div>
      <div id="condition-plan">
        <FadeIn id={tab}>
          {tab === 'foods' && (
            <div className="grid gap-5">
              <Insight portions={VERDICTS.map((verdict) => ({ value: data.foods[verdict].length, color: verdictColor[verdict] }))}>
                {t.insight.condition
                  .replace('{0}', data.name)
                  .replace('{1}', num(data.foods.avoid.length))
                  .replace('{2}', num(data.foods.limit.length))
                  .replace('{3}', num(data.foods.recommended.length))
                  .replace('{4}', data.foods.recommended.slice(0, 3).map((food) => food.name).join(', '))}
              </Insight>
              <Lanes
                lanes={VERDICTS.map((verdict) => ({
                  verdict,
                  count: data.foods[verdict].length,
                  body: (
                    <>
                      {data.foods[verdict].length === 0 && <li className="py-3 text-subhead text-muted-foreground">—</li>}
                      {data.foods[verdict].map((food) => (
                        <FoodRow key={food.slug} slug={food.slug} name={food.name} image={food.image} cutout={food.cutout} category={food.category}>
                          <small className="text-footnote text-muted-foreground">{food.reason}</small>
                        </FoodRow>
                      ))}
                    </>
                  ),
                }))}
              />
            </div>
          )}
          {tab === 'timing' && <TimingList items={data.timing} />}
          {tab === 'habits' && <HabitGrid items={data.habits} />}
        </FadeIn>
      </div>
      <LinkedWith from={`condition:${data.slug}`} />
      <PlanNext kind="condition" condition={data.slug} />
      <Fineprint items={data.sources} />
      <PageDock
        parts={[
          { id: 'condition-facts', label: t.dock.about },
          { id: 'condition-plan', label: t.nav.foods },
          { id: 'linked-title', label: t.dock.linked },
          { id: 'sources-title', label: t.dock.sources },
        ]}
      />
    </div>
  );
}

export default function Condition({ slug }: { slug: string }) {
  const { t, lang } = useI18n();
  const { data, error } = useResource<ConditionDetail>(endpoints.condition(slug, lang));
  if (error?.status === 404) return <NotFound />;
  return (
    <MotionRoot>
      <main className="page">
        <Crumbs trail={[{ href: '/#conditions-title', label: t.nav.conditions }]} here={data?.name} />
        {error && <ErrorBox />}
        {!data && !error && <ConditionBones />}
        {data && <Body data={data} />}
      </main>
    </MotionRoot>
  );
}
