// Shapes for the inside of a pane while its own data is on the way: the pane and its name are already there (Shell Console's rule), and what
// comes has this form. A whole page's shapes are in routebones.tsx and routeskeleton.tsx.
import { Bone, Bones, HillBone, Say } from '@/components/kit/ink';
import { cn } from '@/lib/utils';

const times = (count: number) => Array.from({ length: count }, (_, index) => index);
/** One of a row of different sizes, the same at every visit. */
const uneven = (index: number, least: number, most: number) => least + ((index * 37 + 11) % (most - least + 1));

/** Rows of a list: a round picture, a name and a line, a figure at the end. */
export function RowsShape({ rows = 4, className }: Readonly<{ rows?: number; className?: string | undefined }>) {
  return (
    <Bones className={cn('grid content-evenly gap-3', className)}>
      {times(rows).map((row) => (
        <div key={row} className="flex items-center gap-3">
          <Bone className="size-9 shrink-0 rounded-full" />
          <div className="grid min-w-0 flex-1 gap-0.5">
            <Say size={uneven(row, 12, 26)} className="truncate text-subhead" />
            <Say size={uneven(row + 3, 18, 44)} className="truncate text-footnote" />
          </div>
          <Say size={4} className="text-subhead" />
        </div>
      ))}
    </Bones>
  );
}

/** A chart: its figure over it when it has one, the hill, and the names under it. */
export function ChartShape({ figure = false, className }: Readonly<{ figure?: boolean; className?: string | undefined }>) {
  return (
    <Bones className={cn('flex flex-col gap-3', className)}>
      {figure && (
        <div className="flex flex-wrap items-end justify-between gap-3">
          <span className="grid gap-1"><Say size={6} className="text-large-title" /><Say size={24} className="text-subhead" /></span>
          <Bone className="h-9 w-56 max-w-full rounded-full" />
        </div>
      )}
      <HillBone className="min-h-24 flex-1" />
      <div className="flex justify-between">{times(4).map((tick) => <Say key={tick} size={4} className="text-caption" />)}</div>
    </Bones>
  );
}

/** Cards of words: a name and a few lines in each. */
export function CardsShape({ count = 3, lines = 60, className, card = 'min-h-44' }: Readonly<{ count?: number; lines?: number; className?: string | undefined; card?: string | undefined }>) {
  return (
    <Bones className={cn('grid gap-4', className)}>
      {times(count).map((index) => (
        <div key={index} className={cn('surface grid content-start gap-3 rounded-xl p-5', card)}>
          <Bone className="size-10 rounded-xl" />
          <Say size={uneven(index, 10, 20)} className="text-headline" />
          <Say size={uneven(index, lines - 20, lines + 20)} className="text-subhead" />
        </div>
      ))}
    </Bones>
  );
}

/** Small charts beside each other, each under its name and figure. */
export function ReadingsShape() {
  return (
    <Bones className="readings">
      {times(3).map((index) => (
        <div key={index} className="grid content-start gap-1.5">
          <Say size={uneven(index, 8, 14)} className="text-subhead" />
          <Say size={7} className="text-title-2" />
          <HillBone className="h-16" />
        </div>
      ))}
    </Bones>
  );
}

/** A row of foods: round pictures with their names. */
export function RailShape({ count = 8 }: Readonly<{ count?: number }>) {
  return (
    <Bones className="food-rail">
      {times(count).map((index) => (
        <span key={index} className="grid justify-items-center gap-2 px-1 py-2 text-center text-subhead">
          <Bone className="size-20 rounded-full" />
          <Say size={uneven(index, 5, 10)} />
        </span>
      ))}
    </Bones>
  );
}
