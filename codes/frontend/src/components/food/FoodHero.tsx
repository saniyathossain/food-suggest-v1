// A food's head: the band in its group's colour with the food in it (its other pictures in the corner, following the chosen way of
// cooking), and on the plate its group, name, season, the age it suits from, and how it sits with the conditions: the reader's own by
// name when they have some, otherwise how many have each verdict. Every condition is listed with its reason further down.
import { CalendarDays, CategoryIcon } from '@/components/icons';
import { PictureStrip, usePictures } from '@/components/food/Gallery';
import { Band, fruitOf } from '@/components/kit/band';
import { VerdictBadge, VerdictCounts } from '@/components/Verdict';
import { useI18n } from '@/lib/i18n';
import { usePrefs } from '@/lib/prefs';
import { onLink } from '@/lib/router';
import { seasonText, yearRound } from '@/lib/season';
import type { FoodDetail } from '@/lib/types';

function Season({ data }: { data: FoodDetail }) {
  const { translate } = useI18n();
  if (data.season.length === 0) return null;
  const months = yearRound(data.season) ? translate('food.yearRound') : seasonText(data.season, translate('season.months'));
  return (
    <span className="band-fact">
      <CalendarDays size={16} className="shrink-0" />
      <span className="min-w-0">
        {translate('food.season')}: {months}
        {data.in_season && <b className="font-semibold text-recommended-ink"> · {translate('food.inSeason')}</b>}
      </span>
    </span>
  );
}

function Advice({ data }: { data: FoodDetail }) {
  const { translate } = useI18n();
  const mine = usePrefs().profile?.conditions ?? [];
  if (data.verdicts.length === 0) return <p className="text-subhead">{translate('foods.neutral')}</p>;
  const own = data.verdicts.filter((entry) => mine.includes(entry.condition.slug));
  if (own.length === 0) {
    return (
      <a href="#food-conditions" onClick={onLink} className="press w-fit rounded-md py-1">
        <VerdictCounts words verdicts={data.verdicts.map((entry) => entry.verdict)} />
      </a>
    );
  }
  return (
    <ul className="flex flex-wrap gap-2">
      {own.map((entry) => (
        <li key={entry.condition.slug} className="max-w-full">
          <a href={`/condition/${entry.condition.slug}`} onClick={onLink} className="band-fact press pr-1.5">
            <span className="min-w-0 truncate">{entry.condition.name}</span> <VerdictBadge verdict={entry.verdict} />
          </a>
        </li>
      ))}
    </ul>
  );
}

export function FoodHero({ data, variant }: { data: FoodDetail; variant: string }) {
  const { translate, num } = useI18n();
  const { ordered, current, show } = usePictures(data.photos, variant);
  const group = data.category.slug;
  return (
    <Band
      fruit={fruitOf(group)}
      title={data.name}
      category={group}
      picture={current && { src: current.url, transparent: current.transparent }}
      before={
        <>
          <CategoryIcon slug={group} size={18} /> {data.category.name}
          {data.subcategory && <span>· {data.subcategory.name}</span>}
          {data.origin === 'imported' && <span>· {translate('food.imported')}</span>}
        </>
      }
      corner={ordered.length > 1 && <PictureStrip photos={ordered} current={current?.url ?? ''} name={data.name} category={group} onShow={show} />}
    >
      <div className="flex flex-wrap gap-2 empty:hidden">
        <Season data={data} />
        {data.age_from_months !== null && (
          <span className="band-fact">{data.age_from_months === 0 ? translate('baby.fromBirth') : translate('baby.fromMonths', { n: num(data.age_from_months) })}</span>
        )}
      </div>
      <Advice data={data} />
    </Band>
  );
}
