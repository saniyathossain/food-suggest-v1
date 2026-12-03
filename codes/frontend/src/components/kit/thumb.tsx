// A small picture that never shows the browser's broken-image icon: when the file is missing or fails to load, the `fallback` (a tile with
// an icon, or Artwork) takes its place. The same rule as Photo and Cutout, for the plain thumbnails (medicine icons, media pickers).
import { useState, type ReactNode } from 'react';

type Props = { src: string; fallback: ReactNode; className?: string | undefined; lazy?: boolean | undefined };

export function Thumb({ src, fallback, className, lazy = true }: Props) {
  const [failedSrc, setFailedSrc] = useState<string | null>(null);
  if (failedSrc === src) return <>{fallback}</>;
  return <img src={src} alt="" loading={lazy ? 'lazy' : 'eager'} decoding="async" className={className} onError={() => setFailedSrc(src)} />;
}
