// The opening band of a page about one thing (a condition, a food, a recipe, an article): a pane in the soft colour of a fruit with the food
// itself in it, or a photo that fills the pane, and across it a plate of clear glass with the page's name and first facts. The food runs
// in behind the plate and bends in its rim (lib/bend). Styles: styles/band.css. The server preloads the picture with exactly the sizes
// below (backend services/home.rs), so they are changed in both places or in neither.
import { useRef, type ReactNode } from 'react';
import { Artwork } from '@/components/kit/artwork';
import { Cutout } from '@/components/kit/cutout';
import type { Fruit } from '@/components/kit/fruittile';
import { Photo } from '@/components/kit/photo';
import { useBend } from '@/lib/bend';

const CUTOUT_SIZES = '(max-width: 767px) 270px, 560px';
const PHOTO_SIZES = '(max-width: 767px) 270px, 1380px';

const FRUIT_OF: Record<string, Fruit> = {
  grains: 'almond',
  proteins: 'melon',
  lentils: 'mango',
  vegetables: 'lime',
  fruits: 'papaya',
  dairy: 'water',
  snacks: 'mango',
  sweets: 'papaya',
  drinks: 'water',
  kitchen: 'almond',
  processed: 'almond',
  baby: 'melon',
  functional: 'lime',
};

/** The colour a food group stands in. */
export const fruitOf = (category: string | undefined): Fruit => FRUIT_OF[category ?? ''] ?? 'almond';

export type BandPicture = { src: string; transparent: boolean };

type Props = Readonly<{
  fruit: Fruit;
  title: string;
  picture: BandPicture | null;
  /** what the picture shows, when the title does not say it */
  alt?: string | undefined;
  category?: string | undefined;
  /** 2 when the band stands inside a page: a lower heading, and a picture that waits until it is near */
  level?: 1 | 2 | undefined;
  /** the picture's address is still on its way: its place is kept */
  pending?: boolean;
  /** a small line over the name: the group, the reading time */
  before?: ReactNode;
  children?: ReactNode;
  /** stands in the band's far corner: more pictures, a key */
  corner?: ReactNode;
}>;

export function Band({ fruit, title, picture, alt, category, pending = false, level = 1, before, children, corner }: Props) {
  const Heading = level === 1 ? 'h1' : 'h2';
  const eager = level === 1;
  const plate = useRef<HTMLDivElement>(null);
  useBend(plate, 'blur(6px) saturate(1.45)');
  const kind = picture ? (picture.transparent ? 'cutout' : 'photo') : pending ? 'cutout' : 'none';
  return (
    <header className="band juice" data-fruit={fruit} data-picture={kind}>
      <div key={picture?.src} className={eager ? 'band-picture hero-shot' : 'band-picture'}>
        {picture?.transparent && <Cutout src={picture.src} alt={alt ?? title} category={category} eager={eager} ratio="auto" shadow={false} sizes={CUTOUT_SIZES} className="size-full" />}
        {picture && !picture.transparent && <Photo src={picture.src} alt={alt ?? title} category={category} eager={eager} ratio="auto" sizes={PHOTO_SIZES} className="size-full" />}
        {!picture && !pending && category && <Artwork category={category} name={title} />}
      </div>
      <div ref={plate} className="band-plate">
        {before && <div className="band-before">{before}</div>}
        <Heading>{title}</Heading>
        {children}
      </div>
      {corner && <div className="band-corner">{corner}</div>}
    </header>
  );
}

/** The band while its page is on the way: the same pane, with the plate's words as bones. */
export function BandBones() {
  return (
    <div className="band juice" data-fruit="almond" data-picture="none" aria-busy="true">
      <div className="band-plate">
        <span className="shimmer block h-4 w-28 rounded-full" />
        <span className="shimmer block h-10 w-3/4 rounded-full" />
        <span className="shimmer block h-4 w-full rounded-full" />
        <span className="shimmer block h-4 w-2/3 rounded-full" />
      </div>
    </div>
  );
}
