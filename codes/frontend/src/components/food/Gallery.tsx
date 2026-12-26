// A food's pictures: which one is in view (the cut-out first; choosing a way of cooking on the page, an omelette or a poached egg, brings
// its own picture up when there is one), and the strip of keys that change it when there are two or more.
import { useEffect, useState } from 'react';
import { Cutout } from '@/components/kit/cutout';
import { Photo } from '@/components/kit/photo';
import { useI18n } from '@/lib/i18n';
import type { FoodPhoto } from '@/lib/types';

export function usePictures(photos: FoodPhoto[], variant: string) {
  const ordered = [...photos].sort((first, second) => Number(second.transparent) - Number(first.transparent));
  const [shown, setShown] = useState(ordered[0]?.url ?? '');
  useEffect(() => {
    const match = ordered.find((photo) => photo.variant === variant);
    if (match) setShown(match.url);
    // only a new choice of variant moves the gallery; the list itself is stable per food
  }, [variant]);
  return { ordered, current: ordered.find((photo) => photo.url === shown) ?? ordered[0] ?? null, show: setShown };
}

type Props = { photos: FoodPhoto[]; current: string; name: string; category: string; onShow: (url: string) => void };

export function PictureStrip({ photos, current, name, category, onShow }: Props) {
  const { num } = useI18n();
  if (photos.length < 2) return null;
  return (
    <div className="band-shots" role="group" aria-label={name}>
      {photos.map((photo, index) => (
        <button key={photo.url} type="button" aria-pressed={photo.url === current} aria-label={`${name} ${num(index + 1)}`} onClick={() => onShow(photo.url)} className="press cursor-pointer">
          {photo.transparent ? (
            <Cutout src={photo.url} alt="" category={category} ratio="1 / 1" sizes="52px" shadow={false} className="size-full" />
          ) : (
            <Photo src={photo.url} alt="" category={category} small ratio="1 / 1" sizes="52px" className="size-full" />
          )}
        </button>
      ))}
    </div>
  );
}
