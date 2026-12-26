// Keeps a part's place while its answer is on the way: this device remembers how tall the part stood last time (nothing but the height),
// and a shape of that height stands there until then, so what follows does not jump. A part that turned out empty keeps no place.
import { Bones, Say } from '@/components/kit/ink';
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

type Props = Readonly<{ name: string; ready: boolean; /** what stands there meanwhile; a plain pane without it */ shape?: ReactNode; children: ReactNode }>;

export function Kept({ name, ready, shape, children }: Props) {
  const box = useRef<HTMLDivElement>(null);
  useLayoutEffect(() => {
    if (ready && box.current) remember(name, box.current.offsetHeight);
  }, [name, ready]);
  if (ready) return <div ref={box} className="empty:hidden">{children}</div>;
  const height = lastHeight(name);
  if (shape) return <div style={{ minHeight: height }}>{shape}</div>;
  return height > 0 ? <Bones><div className="surface grid content-center gap-2 overflow-hidden rounded-xl p-5" style={{ height }}><Say size={22} className="text-callout" /><Say size={60} className="text-subhead" /></div></Bones> : null;
}
