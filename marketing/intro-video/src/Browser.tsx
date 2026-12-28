import { Img, interpolateColors, staticFile, useCurrentFrame } from 'remotion';
import { TEXT } from './look';
import { nightAt, startOf, wordAt } from './motion';
import type { View } from './Views';
import { Views } from './Views';

/** The website's pictures are taken at two widths: 1120 for the wide film, and 820, where its letters are larger, for the tall one. */
const SIZE = { wide: { width: 1120, height: 690 }, tall: { width: 820, height: 760 } };
const BAR = 74, FRAME = 10, TOP = 46;

function viewsOf(tall: boolean): View[] {
  const cook = startOf('cook'), more = startOf('more'), light = wordAt('more', 1), full = tall ? 760 : 900;
  return [
    { at: 0, picture: 'hero', tall: full },
    { at: wordAt('meet', 3) + 24, picture: 'hero-bn', enters: 'wipe', tall: full },
    { at: startOf('signs'), picture: 'food', enters: 'push', tall: full },
    { at: startOf('search'), picture: 'foods', enters: 'push', tall: full },
    { at: wordAt('search', 1) + 14, picture: 'search', enters: 'fade', tall: full },
    { at: startOf('day'), picture: 'plan', enters: 'push', tall: 1300, scroll: [startOf('day') + 56, 130, tall ? 400 : 330] },
    { at: startOf('meals'), picture: 'meals', enters: 'push', tall: 1300, scroll: [wordAt('meals', 1) + 70, 110, 90] },
    { at: startOf('mood'), picture: 'idea', enters: 'push', tall: 1700, scroll: [wordAt('mood', 1) + 26, 74, tall ? 590 : 480] },
    { at: cook, picture: 'cook-0', enters: 'push', tall: full },
    ...[1, 2, 3].map((second): View => ({ at: cook + second * 60, picture: `cook-${second}`, tall: full })),
    { at: wordAt('cook', 1), picture: 'maker', enters: 'push', tall: 1300, scroll: [wordAt('cook', 1) + 70, 120, tall ? 160 : 130] },
    { at: startOf('medicines'), picture: 'check', enters: 'push', tall: 1700, scroll: [startOf('medicines') + 60, 80, tall ? 660 : 540] },
    { at: startOf('fasting'), picture: 'fasting', enters: 'push', tall: full },
    { at: startOf('family'), picture: 'readings', enters: 'push', tall: 1300, scroll: [wordAt('family', 1) - 30, 80, 440] },
    { at: more, picture: 'weeks', enters: 'push', tall: 1500, scroll: [more + 300, 1, 0] },
    { at: more + 58, picture: 'bmi', enters: 'fade', tall: full },
    { at: more + 96, picture: 'weeks', enters: 'fade', tall: 1500, scroll: [more + 60, 70, 500] },
    { at: more + 150, picture: 'read', enters: 'fade', tall: full },
    { at: light + 14, picture: 'dark', enters: 'wipe', tall: full },
    { at: startOf('end'), picture: 'hero', enters: 'fade', tall: full },
  ];
}

/** The real website in a window of glass. */
export function Browser({ tall }: { tall: boolean }) {
  const size = SIZE[tall ? 'tall' : 'wide'], folder = `web/${tall ? 'n' : 'w'}-`, night = nightAt(useCurrentFrame());
  const shade = (day: string, dark: string) => interpolateColors(night, [0, 1], [day, dark]);
  return (
    <div style={{ width: size.width + FRAME * 2, padding: FRAME, paddingTop: 0, borderRadius: 36, background: shade('rgba(250, 249, 246, 0.95)', 'rgba(44, 41, 36, 0.95)'), boxShadow: `0 60px 110px -46px oklch(0.3 0.03 70 / 0.42), 0 8px 26px oklch(0.3 0.03 70 / 0.08), inset 0 0 0 1.5px ${shade('rgba(255, 255, 255, 1)', 'rgba(255, 255, 255, 0.12)')}` }}>
      <div style={{ height: TOP + FRAME, display: 'flex', alignItems: 'center', padding: '0 14px', fontFamily: TEXT }}>
        <div style={{ display: 'flex', gap: 9, width: 90 }}>
          {['#f0645a', '#f2b93b', '#4fbf5b'].map((color) => <div key={color} style={{ width: 13, height: 13, borderRadius: 13, background: color }} />)}
        </div>
        <div style={{ flex: 1, maxWidth: 420, height: 34, margin: '0 auto', borderRadius: 20, background: shade('rgba(233, 231, 226, 0.8)', 'rgba(255, 255, 255, 0.1)'), display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 9, fontSize: 17, fontWeight: 600, color: shade('rgb(48, 45, 40)', 'rgb(236, 234, 230)') }}>
          <Img src={staticFile('logo.svg')} style={{ width: 19, height: 19 }} />Pathya
        </div>
        <div style={{ width: 90 }} />
      </div>
      <div style={{ position: 'relative', ...size, borderRadius: 26, overflow: 'hidden', background: '#fcfbf9', isolation: 'isolate' }}>
        <Views
          views={viewsOf(tall)}
          size={size}
          folder={folder}
          bar={() => <Img src={staticFile(`${folder}bar.webp`)} style={{ position: 'absolute', left: 0, top: 0, width: size.width, height: BAR, maskImage: 'linear-gradient(#000 82%, transparent)' }} />}
        />
      </div>
    </div>
  );
}
