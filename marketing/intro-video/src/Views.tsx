import type { CSSProperties, ReactNode } from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { arrive, mix, travel } from './motion';

/** One picture on a screen, and the frame at which it comes in. */
export type View = {
  at: number;
  picture: string;
  enters?: 'push' | 'fade' | 'wipe';
  /** its height, where it is longer than the screen */
  tall?: number;
  /** from which frame, for how many frames, how far down */
  scroll?: [number, number, number];
  extra?: ReactNode;
};

type Size = { width: number; height: number };
const TURN = 44;

function OneView({ view, next, size, folder, bar }: { view: View; next?: View; size: Size; folder: string; bar: (view: View) => ReactNode }) {
  const frame = useCurrentFrame(), { width, height } = size;
  const isPush = view.enters === 'push', isFade = view.enters === 'fade';
  const enter = view.enters ? (isPush ? arrive(frame, view.at, TURN) : travel(frame, view.at, 26)) : 1;
  const leave = next?.enters === 'push' ? arrive(frame, next.at, TURN) : 0;
  const scroll = view.scroll ? mix(0, view.scroll[2], travel(frame, view.scroll[0], view.scroll[1])) : 0;
  const box: CSSProperties = {
    position: 'absolute', inset: 0, overflow: 'hidden', opacity: isFade ? enter : 1,
    clipPath: view.enters === 'wipe' ? `inset(0 ${(1 - enter) * 100}% 0 0)` : undefined,
    translate: `${isPush ? (1 - enter) * width : -leave * width * 0.3}px 0`,
    boxShadow: isPush ? `-20px 0 ${width * 0.08}px oklch(0.2 0.01 80 / 0.16)` : undefined,
  };
  return (
    <div style={box}>
      <Img src={staticFile(`${folder}${view.picture}.webp`)} style={{ position: 'absolute', left: 0, top: 0, width, height: view.tall ?? height, translate: `0 ${-scroll}px` }} />
      {view.scroll ? bar(view) : null}
      {view.extra}
    </div>
  );
}

/** What a screen shows over the whole film. `bar` draws what stays in place while the page goes by beneath it. */
export function Views({ views, ...rest }: { views: View[]; size: Size; folder: string; bar: (view: View) => ReactNode }) {
  const frame = useCurrentFrame();
  return views.map((view, index) => {
    const next = views[index + 1];
    if (frame < view.at || (next && frame > next.at + TURN + 2)) return null;
    return <OneView key={`${view.picture}${view.at}`} view={view} next={next} {...rest} />;
  });
}
