// A food as a card: the dish cut out on a soft tile, lifting under the pointer (else its photo, zooming a touch), its name, its group, the season and imported badges, and
// its energy and macros per 100 g, and how it sits with each condition. The whole card links to /food/:slug.
import type { ReactNode } from 'react';
import { CategoryIcon } from '@/components/icons';
import { MacroStrip } from '@/components/food/MacroStrip';
import { Cutout } from '@/components/kit/cutout';
import { Artwork } from '@/components/kit/artwork';
import { Photo } from '@/components/kit/photo';
import { FoodThumb } from '@/components/FoodRow';
import { VerdictCounts } from '@/components/Verdict';
import { endpoints, prefetch } from '@/lib/api';
import { useI18n } from '@/lib/i18n';
import { onLink } from '@/lib/router';
import type { FoodSearch } from '@/lib/types';
import { cn } from '@/lib/utils';

type Props = { food: FoodSearch; category?: string | undefined; sizes: string; ratio?: string | undefined; /** one of the first pictures of its page */ eager?: boolean; className?: string | undefined; children?: ReactNode };

/** Badges laid over a photo: frosted pills that stay readable on any picture, each with a coloured dot for what it says. */
export function FoodBadges({ inSeason, imported, gi = null, age = null }: { inSeason: boolean; imported: boolean; gi?: number | null | undefined; age?: number | null | undefined }) {
  const { translate, num } = useI18n();
  return (
    <>
      {inSeason && (
        <span className="photo-badge">
          <i aria-hidden style={{ background: 'var(--mango)' }} /> {translate('foods.inSeason')}
        </span>
      )}
      {imported && (
        <span className="photo-badge">
          <i aria-hidden style={{ background: 'var(--tone-sky)' }} /> {translate('foods.imported')}
        </span>
      )}
      {age !== null && (
        <span className="photo-badge">
          <i aria-hidden style={{ background: 'var(--tone-rose)' }} />
          {age === 0 ? translate('baby.fromBirth') : translate('baby.fromMonths', { n: num(age) })}
        </span>
      )}
      {gi !== null && (
        <span className="photo-badge">
          <i aria-hidden style={{ background: gi <= 55 ? 'var(--recommended)' : gi < 70 ? 'var(--limit)' : 'var(--avoid)' }} />
          GI {num(gi)}
        </span>
      )}
    </>
  );
}

/** The same food as one row of a list: thumbnail, name and group, macros, and how many conditions have which verdict on it. */
export function FoodLine({ food, category }: { food: FoodSearch; category?: string | undefined }) {
  return (
    <li>
      <a href={`/food/${food.slug}`} onClick={onLink} className="group grid grid-cols-[auto_minmax(0,1fr)_auto] items-center gap-x-4 rounded-lg px-3 py-2.5 transition-colors hover:bg-accent md:grid-cols-[auto_minmax(0,1.1fr)_minmax(0,1.2fr)_9.5rem]">
        <FoodThumb image={food.image} cutout={food.cutout} name={food.name} category={food.category} size="size-14" />
        <span className="grid min-w-0 gap-0.5">
          <strong className="truncate text-callout font-semibold transition-colors group-hover:text-primary">{food.name}</strong>
          <span className="flex items-center gap-1.5 truncate text-footnote text-muted-foreground"><CategoryIcon slug={food.category} size={15} /> {category}</span>
        </span>
        <span className="max-md:hidden">{food.macros && <MacroStrip macros={food.macros} />}</span>
        <VerdictCounts verdicts={food.verdicts.map((entry) => entry.verdict)} />
      </a>
    </li>
  );
}

export function FoodCard({ food, category, sizes, ratio = '4 / 3', eager = false, className, children }: Props) {
  const { lang } = useI18n();
  const warm = () => prefetch(endpoints.food(food.slug, lang));
  return (
    <a href={`/food/${food.slug}`} onClick={onLink} onPointerEnter={warm} onFocus={warm} className={cn('surface press group flex flex-col gap-1 rounded-xl p-2.5', className)}>
      <div className="relative overflow-hidden rounded-lg bg-[color-mix(in_srgb,var(--foreground)_3%,transparent)]">
        {/* the picture itself, no backdrop: a transparent dish sits on the card and lifts under the pointer; a photo fills the top */}
        <div data-shot className="relative grid" style={{ aspectRatio: ratio }}>
          {food.cutout ? (
            <span className="absolute inset-x-[9%] bottom-[4%] top-[12%]">
              <Cutout src={food.cutout} alt={food.name} category={food.category} ratio="auto" sizes={sizes} zoom eager={eager} className="size-full" />
            </span>
          ) : food.image ? (
            <span className="absolute inset-0">
              <Photo src={food.image} alt={food.name} category={food.category} ratio="auto" sizes={sizes} zoom eager={eager} className="size-full" />
            </span>
          ) : (
            <Artwork category={food.category} name={food.name} />
          )}
        </div>
        <span className="absolute left-2.5 top-2.5 flex flex-wrap gap-1.5">
          <FoodBadges inSeason={food.in_season} imported={food.origin === 'imported'} gi={food.gi} age={food.age_from_months} />
        </span>
      </div>
      <div className="grid flex-1 content-start gap-1 px-2 pb-2 pt-2">
        <h3 className="text-headline font-semibold">{food.name}</h3>
        {category && <p className="flex items-center gap-1.5 text-footnote text-muted-foreground"><CategoryIcon slug={food.category} size={15} /> {category}</p>}
        {food.macros && <MacroStrip macros={food.macros} />}
        {children}
      </div>
    </a>
  );
}
