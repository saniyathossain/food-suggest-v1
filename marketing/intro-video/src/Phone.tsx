import { Img, staticFile, useCurrentFrame } from 'remotion';
import { DISPLAY, TEXT } from './look';
import { countdown, startOf, wordAt } from './motion';
import type { View } from './Views';
import { Views } from './Views';

/** The app's pictures are taken at 1170 × 2532. Everything inside the glass is laid out in those pixels and scaled as one. */
const WIDTH = 1170, HEIGHT = 2532;

function CookWords() {
  const frame = useCurrentFrame() - startOf('cook');
  return (
    <>
      <div style={{ position: 'absolute', left: 160, top: 184, width: 960, fontFamily: TEXT, fontWeight: 600, fontSize: 44, lineHeight: '64px', color: 'oklch(0.2 0.012 80)', whiteSpace: 'nowrap' }}>Soft khichuri with potato and cauliflower</div>
      <div style={{ position: 'absolute', left: 166, top: 1328, width: 242, height: 112, background: '#f1f0ec', borderRadius: 14, display: 'grid', placeItems: 'center', fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontSize: 88, letterSpacing: '-0.03em', fontVariantNumeric: 'tabular-nums', color: 'oklch(0.2 0.012 80)' }}>{countdown(frame)}</div>
    </>
  );
}

const views: View[] = [
  { at: 0, picture: 'today-0' },
  { at: wordAt('meet', 3) + 24, picture: 'bangla', enters: 'wipe' },
  { at: startOf('signs'), picture: 'food-0', enters: 'push' },
  { at: startOf('search'), picture: 'foods', enters: 'push' },
  { at: wordAt('search', 1) + 14, picture: 'search', enters: 'fade' },
  { at: startOf('day'), picture: 'plan-1', enters: 'push' },
  { at: startOf('meals'), picture: 'meals-0', enters: 'push' },
  { at: startOf('mood'), picture: 'idea-long', enters: 'push', tall: 4260, scroll: [wordAt('mood', 1) + 26, 74, 1560] },
  { at: startOf('cook'), picture: 'cook', enters: 'push', extra: <CookWords /> },
  { at: wordAt('cook', 1), picture: 'maker-0', enters: 'push' },
  { at: startOf('medicines'), picture: 'check', enters: 'push' },
  { at: startOf('fasting'), picture: 'fasting-dark', enters: 'push' },
  { at: startOf('family'), picture: 'today-long', enters: 'push', tall: 3190, scroll: [startOf('family') + 60, 110, 640] },
  { at: startOf('more'), picture: 'recipes-0', enters: 'push' },
  { at: wordAt('more', 1) + 14, picture: 'dark', enters: 'wipe' },
  { at: startOf('end'), picture: 'today-0', enters: 'fade' },
];

/** A phone with the real app on it. `width` is the width of the glass. */
export function Phone({ width }: { width: number }) {
  const edge = width * 0.026, height = (width * HEIGHT) / WIDTH;
  return (
    <div style={{ width: width + edge * 2, height: height + edge * 2, padding: edge, borderRadius: width * 0.165, background: 'linear-gradient(135deg, #3b3936, #14120f 30%, #14120f 70%, #34322f)', boxShadow: `0 ${width * 0.1}px ${width * 0.2}px -${width * 0.06}px oklch(0.3 0.03 70 / 0.42), 0 ${width * 0.015}px ${width * 0.04}px oklch(0.3 0.03 70 / 0.16), inset 0 0 0 1.5px oklch(1 0 0 / 0.18)` }}>
      <div style={{ position: 'relative', width, height, borderRadius: width * 0.14, overflow: 'hidden', background: '#fcfbf9', isolation: 'isolate' }}>
        <div style={{ position: 'absolute', width: WIDTH, height: HEIGHT, transformOrigin: '0 0', scale: String(width / WIDTH) }}>
          <Views
            views={views}
            size={{ width: WIDTH, height: HEIGHT }}
            folder="screens/"
            bar={({ picture, tall }) => (
              // the clock stays while the page goes by beneath it
              <div style={{ position: 'absolute', inset: '0 0 auto', height: 190, maskImage: 'linear-gradient(#000 65%, transparent)', overflow: 'hidden' }}>
                <Img src={staticFile(`screens/${picture}.webp`)} style={{ width: WIDTH, height: tall, display: 'block' }} />
              </div>
            )}
          />
          <div style={{ position: 'absolute', left: WIDTH / 2 - 175, top: 34, width: 350, height: 102, borderRadius: 60, background: '#000' }} />
        </div>
      </div>
    </div>
  );
}
