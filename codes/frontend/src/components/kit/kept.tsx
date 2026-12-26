// Keeps a part's place while its answer is on the way: this device remembers how tall the part stood last time (nothing but the height),
// and a quiet block of that height stands there until then, so what follows does not jump. A part that turned out empty keeps no place.
import { useLayoutEffect, useRef, type ReactNode } from 'react';

const keyOf = (name: string) => `pathya.kept.${name}`;

function lastHeight(name: string): number {
  try {
    return Number(localStorage.getItem(keyOf(name))) || 0;
  } catch {
    return 0;
  }
}

function remember(name: string, height: number): void {
  try {
    localStorage.setItem(keyOf(name), String(Math.round(height)));
  } catch {
    // private mode: no place is kept next time
  }
}

export function Kept({ name, ready, children }: Readonly<{ name: string; ready: boolean; children: ReactNode }>) {
  const box = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    if (ready && box.current) remember(name, box.current.offsetHeight);
  }, [name, ready]);
  if (ready) return <div ref={box} className="empty:hidden">{children}</div>;
  const height = lastHeight(name);
  return height > 0 ? <span aria-hidden className="shimmer block rounded-xl" style={{ height }} /> : null;
}
