// Holds the place of a part below the first screen until it is wanted (lib/later): when it comes within a screen or so, when the reader first
// moves on the page, or when something jumps to it.
import { useEffect, useRef, useState, type ReactNode } from 'react';
import { waitForReader } from '@/lib/later';

const NEAR = '700px';

/** `place` reserves the part's usual height (a class), so nothing moves when it arrives. */
export function Later({ place, children }: Readonly<{ place: string; children: ReactNode }>) {
  const [shown, setShown] = useState(false);
  const spot = useRef<HTMLSpanElement>(null);
  useEffect(() => {
    if (shown || !spot.current) return undefined;
    const show = () => setShown(true);
    const stop = waitForReader(show);
    const near = new IntersectionObserver((entries) => entries.some((entry) => entry.isIntersecting) && show(), { rootMargin: NEAR });
    near.observe(spot.current);
    return () => {
      stop();
      near.disconnect();
    };
  }, [shown]);
  return shown ? children : <span ref={spot} aria-hidden className={`block ${place}`} />;
}
