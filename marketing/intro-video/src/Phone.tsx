import type { CSSProperties } from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import { DISPLAY, TEXT } from './look';
import { arrive, countdown, mix, sceneOf, spokenAt, travel } from './motion';

/** The app's pictures are taken at 1170 × 2532. Everything inside the glass is laid out in those pixels and scaled as one. */
const WIDTH = 1170, HEIGHT = 2532;

type Screen = { at: number; picture: string; enters?: 'push' | 'fade' | 'wipe'; tall?: number; scroll?: [number, number, number]; extra?: 'cook' };

const start = (id: Parameters<typeof sceneOf>[0]) => sceneOf(id).from;
const word = (id: Parameters<typeof sceneOf>[0], phrase: number) => start(id) + spokenAt(id, phrase);

const SCREENS: Screen[] = [
  { at: 0, picture: 'today-0' },
  { at: word('meet', 2) + 34, picture: 'bangla', enters: 'wipe' },
  { at: start('signs'), picture: 'food-0', enters: 'push' },
  { at: start('search'), picture: 'foods', enters: 'push' },
  { at: word('search', 1) + 24, picture: 'search', enters: 'fade' },
  { at: start('day'), picture: 'plan-1', enters: 'push' },
  { at: start('meals'), picture: 'meals-0', enters: 'push' },
  { at: start('mood'), picture: 'idea-long', enters: 'push', tall: 4260, scroll: [word('mood', 1) + 48, 80, 1560] },
  { at: start('cook'), picture: 'cook', enters: 'push', extra: 'cook' },
  { at: word('cook', 1), picture: 'maker-0', enters: 'push' },
  { at: start('medicines'), picture: 'check', enters: 'push' },
  { at: start('fasting'), picture: 'fasting-dark', enters: 'push' },
  { at: start('family'), picture: 'today-long', enters: 'push', tall: 3190, scroll: [start('family') + 60, 110, 640] },
];

function CookWords({ frame }: { frame: number }) {
  return (
    <>
      <div style={{ position: 'absolute', left: 160, top: 184, width: 960, fontFamily: TEXT, fontWeight: 600, fontSize: 44, lineHeight: '64px', color: 'oklch(0.2 0.012 80)', whiteSpace: 'nowrap' }}>Soft khichuri with potato and cauliflower</div>
      <div style={{ position: 'absolute', left: 166, top: 1328, width: 242, height: 112, background: '#f1f0ec', borderRadius: 14, display: 'grid', placeItems: 'center', fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontSize: 88, letterSpacing: '-0.03em', fontVariantNumeric: 'tabular-nums', color: 'oklch(0.2 0.012 80)' }}>{countdown(frame)}</div>
    </>
  );
}

function ScreenView({ screen, next }: { screen: Screen; next?: Screen }) {
  const frame = useCurrentFrame();
  const isPush = screen.enters === 'push', isFade = screen.enters === 'fade';
  const enter = screen.enters ? (isPush ? arrive(frame, screen.at, 44) : travel(frame, screen.at, 26)) : 1;
  const leave = next?.enters === 'push' ? arrive(frame, next.at, 44) : 0;
  const scroll = screen.scroll ? mix(0, screen.scroll[2], travel(frame, screen.scroll[0], screen.scroll[1])) : 0;
  const box: CSSProperties = { position: 'absolute', inset: 0, overflow: 'hidden', opacity: isFade ? enter : 1, clipPath: screen.enters === 'wipe' ? `inset(0 ${(1 - enter) * 100}% 0 0)` : undefined, translate: `${isPush ? (1 - enter) * WIDTH : -leave * WIDTH * 0.3}px 0`, boxShadow: isPush ? '-20px 0 90px oklch(0.2 0.01 80 / 0.16)' : undefined };
  return (
    <div style={box}>
      <Img src={staticFile(`screens/${screen.picture}.webp`)} style={{ position: 'absolute', left: 0, top: 0, width: WIDTH, height: screen.tall ?? HEIGHT, translate: `0 ${-scroll}px` }} />
      {screen.scroll ? (
        // the clock stays while the page goes by beneath it
        <div style={{ position: 'absolute', inset: '0 0 auto', height: 190, maskImage: 'linear-gradient(#000 65%, transparent)', overflow: 'hidden' }}>
          <Img src={staticFile(`screens/${screen.picture}.webp`)} style={{ width: WIDTH, height: screen.tall, display: 'block' }} />
        </div>
      ) : null}
      {screen.extra === 'cook' ? <CookWords frame={frame - screen.at} /> : null}
    </div>
  );
}

/** A phone with the real app on it. `width` is the width of the glass. */
export function Phone({ width }: { width: number }) {
  const frame = useCurrentFrame();
  const edge = width * 0.026, height = (width * HEIGHT) / WIDTH;
  const shown = SCREENS.map((screen, index) => ({ screen, next: SCREENS[index + 1] })).filter(({ screen, next }) => frame >= screen.at && (!next || frame <= next.at + 46));
  return (
    <div style={{ width: width + edge * 2, height: height + edge * 2, padding: edge, borderRadius: width * 0.165, background: 'linear-gradient(135deg, #3b3936, #14120f 30%, #14120f 70%, #34322f)', boxShadow: `0 ${width * 0.1}px ${width * 0.2}px -${width * 0.06}px oklch(0.3 0.03 70 / 0.42), 0 ${width * 0.015}px ${width * 0.04}px oklch(0.3 0.03 70 / 0.16), inset 0 0 0 1.5px oklch(1 0 0 / 0.18)` }}>
      <div style={{ position: 'relative', width, height, borderRadius: width * 0.14, overflow: 'hidden', background: '#fcfbf9', isolation: 'isolate' }}>
        <div style={{ position: 'absolute', width: WIDTH, height: HEIGHT, transformOrigin: '0 0', scale: String(width / WIDTH) }}>
          {shown.map(({ screen, next }) => (
            <ScreenView key={screen.picture} screen={screen} next={next} />
          ))}
          <div style={{ position: 'absolute', left: WIDTH / 2 - 175, top: 34, width: 350, height: 102, borderRadius: 60, background: '#000' }} />
        </div>
      </div>
    </div>
  );
}
