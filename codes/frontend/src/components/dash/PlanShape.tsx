// The whole plan in one drawing: the plate divided into eat more, go easy and avoid, and beside it the same division for each group of food.
// The counts are written in the bars and the verdicts in words, so the colours never carry them alone. Without a plan the bars stand on their own,
// with the foods the catalogue advises.
import type { CSSProperties } from 'react';
import { Plate } from '@/components/charts/Plate';
import { CategoryIcon, Foods, ListChecks } from '@/components/icons';
import { ArrowRight, Pill } from '@/components/icons/page';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { Bootstrap, FoodSearch, PersonalPlan } from '@/lib/types';
import { Pane } from './Pane';

const LISTS = ['recommended', 'limit', 'avoid'] as const;
type List = (typeof LISTS)[number];
type Listed = Record<List, readonly { category: string }[]>;

const NAMED = 3;

function GroupBars({ boot, lists }: { boot: Bootstrap; lists: Listed }) {
  const { translate, num } = useI18n();
  const rows = boot.categories
    .map(({ slug, name }) => {
      const counts = LISTS.map((list) => ({ list, count: lists[list].filter((food) => food.category === slug).length })).filter(({ count }) => count > 0);
      return { slug, name, counts, all: counts.reduce((sum, { count }) => sum + count, 0) };
    })
    .filter((row) => row.all > 0)
    .sort((left, right) => right.all - left.all);
  const most = Math.max(1, ...rows.map((row) => row.all));
  return (
    <ul className="group-bars">
      {rows.map((row, index) => (
        <li key={row.slug} style={{ '--turn': index } as CSSProperties}>
          <CategoryIcon slug={row.slug} size={18} />
          <span>{row.name}</span>
          <span className="group-bar" style={{ width: `${(row.all / most) * 100}%` }}>
            {row.counts.map(({ list, count }) => (
              <span key={list} data-verdict={list} style={{ flexGrow: count }} title={`${translate(`verdict.${list}`)}: ${num(count)}`}>
                <span className="sr-only">{translate(`verdict.${list}`)} </span>
                {num(count)}
              </span>
            ))}
          </span>
        </li>
      ))}
    </ul>
  );
}

export function PlanShape({ boot, plan, className }: { boot: Bootstrap; plan: PersonalPlan; className?: string }) {
  const { translate, num } = useI18n();
  const foods = plan.plan.foods;
  const alerts = (plan.medication?.drugs.length ?? 0) + (plan.medication?.foods.length ?? 0);
  const conditions = plan.plan.profile.conditions.map((condition) => condition.name).join(', ');
  const portions = LISTS.map((list) => ({ value: foods[list].length, color: `var(--${list})` }));
  return (
    <Pane icon={ListChecks} id="shape-title" title={translate('dash.yourPlan')} lead={conditions || translate('plan.noConditions')} className={className}
      aside={<a href="/plan" onClick={onLink} className="dash-more">{translate('dash.openPlan')} <ArrowRight size={16} /></a>}>
      <div className="plan-shape">
        <div className="plan-plate">
          <Plate portions={portions} className="size-48">
            <b className="numeral">{num(portions.reduce((sum, item) => sum + item.value, 0))}</b>
            <small>{translate('dayHeader.foods')}</small>
          </Plate>
          <ul>
            {LISTS.map((list) => (
              <li key={list} data-verdict={list}>
                <i aria-hidden />
                <strong>{translate(`verdict.${list}`)}</strong>
                <b>{num(foods[list].length)}</b>
                <span>{foods[list].slice(0, NAMED).map((food) => food.name).join(', ') || translate('overview.none')}</span>
              </li>
            ))}
          </ul>
        </div>
        <GroupBars boot={boot} lists={foods} />
      </div>
      {alerts > 0 && <p className="flex items-center gap-2 text-footnote font-semibold"><Pill size={16} /> {translate('dash.alerts', { n: num(alerts) })}</p>}
    </Pane>
  );
}

/** For a member who has no plan yet: what the catalogue advises, by group. */
export function GoodGroups({ boot, foods, className }: { boot: Bootstrap; foods: FoodSearch[]; className?: string }) {
  const { translate } = useI18n();
  return (
    <Pane icon={Foods} id="groups-title" title={translate('dash.groups')} lead={translate('dash.groupsLead')} className={className}>
      <GroupBars boot={boot} lists={{ recommended: foods, limit: [], avoid: [] }} />
    </Pane>
  );
}
