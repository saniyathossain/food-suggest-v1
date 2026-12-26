// A tile in the soft colour of a fruit: the food stands in it, and a plate of clear glass across its foot holds the words, with the food
// showing through (styles/fruit.css). The title carries the link and the whole tile answers to it; `care` is a line of caution, always
// shown whole; `aside` is what stands at the plate's right end: a figure, or a key of its own above that link.
import { useRef, type ReactNode } from 'react';
import { Cutout } from '@/components/kit/cutout';
import { Photo } from '@/components/kit/photo';
import { useBend } from '@/lib/bend';
import { onLink } from '@/lib/router';

export type Fruit = 'mango' | 'papaya' | 'lime' | 'water' | 'melon' | 'almond';
export type TileName = 'meal' | 'season' | 'recipes' | 'water' | 'conditions' | 'day';

type Props = Readonly<{ name: TileName; fruit: Fruit; title: string; href?: string | undefined; note?: ReactNode; care?: string | undefined; aside?: ReactNode; picture?: ReactNode }>;

export function FruitTile({ name, fruit, title, href, note, care, aside, picture }: Props) {
  const plate = useRef<HTMLDivElement>(null);
  useBend(plate, 'blur(5px) saturate(1.35)');
  return (
    <div className="fruit-tile juice" data-tile={name} data-fruit={fruit}>
      {picture}
      <div ref={plate} className="fruit-glass">
        <h2 id={`tile-${name}`} className="truncate">{href ? <a href={href} onClick={onLink}>{title}</a> : title}</h2>
        {note && <p className="line-clamp-2">{note}</p>}
        {aside}
        {care && <p className="fruit-care">{care}</p>}
      </div>
    </div>
  );
}

type PictureProps = Readonly<{ cutout: string | null | undefined; photo?: string | null | undefined; sizes: string; category?: string | undefined; eager?: boolean | undefined }>;

/** The tile's food; a dish that only has a photo stands there as a round plate. */
export function FruitPicture({ cutout, photo, sizes, category, eager }: PictureProps) {
  if (cutout) return <div className="fruit-picture" aria-hidden><Cutout src={cutout} sizes={sizes} shadow={false} ratio="auto" category={category} eager={eager} /></div>;
  if (!photo) return null;
  return <div className="fruit-picture" data-plate aria-hidden><div><Photo src={photo} sizes={sizes} ratio="1 / 1" category={category} eager={eager} className="size-full" /></div></div>;
}
