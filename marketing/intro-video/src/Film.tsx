import type { CSSProperties, ReactNode } from 'react';
import { Audio } from '@remotion/media';
import { AbsoluteFill, Img, Sequence, interpolate, interpolateColors, staticFile, useCurrentFrame } from 'remotion';
import { COLOR, DISPLAY, TEXT, loadFonts } from './look';
import type { SceneId } from './motion';
import { FPS, land, mix, nightAt, sceneOf, scenes, spokenAt, travel } from './motion';
import { Food, Headline, Lands } from './parts';
import { Browser } from './Browser';
import { Phone } from './Phone';
import { Answers, CookAndMake, Counts, Day, Family, Languages, Medicines, Moods, More, Night, Reminder, Search, Signs, Treat } from './pieces';

loadFonts();

export type FilmProps = { tall: boolean };

const TITLES: Record<SceneId, [string, ReactNode]> = {
  hook: ['Can I eat mango?', <Answers key="hook" />],
  meet: ['Meet Pathya', <Languages key="meet" />],
  signs: ['One clear sign for every food', <Signs key="signs" />],
  search: ['455 foods. Spell it your way.', <Search key="search" />],
  day: ['Your day, meal by meal', <Day key="day" />],
  meals: ['See it all at a glance', <Counts key="meals" />],
  mood: ['How do you feel today?', <Moods key="mood" />],
  cook: ['Cook along, or make your own', <CookAndMake key="cook" />],
  medicines: ['Medicines, checked together', <Medicines key="medicines" />],
  fasting: ['Suhoor and iftar, all year', <Night key="fasting" />],
  family: ['For everyone at your table', <Family key="family" />],
  more: ['The small daily things, too', <More key="more" />],
  end: ['Food that fits your body.', null],
};

/** The light behind each scene, one of the app's own tones. */
const LIGHT: Record<SceneId, string> = {
  hook: '#ffe3a6', meet: '#ffd9c2', signs: '#dcefc4', search: '#cdeedd', day: '#ffe7b0', meals: '#ffd9c2',
  mood: '#d3e6fb', cook: '#ffdcc6', medicines: '#cdeceb', fasting: '#e2e0fa', family: '#e2e0fa', more: '#cfe7f8', end: '#ffe0b8',
};

function Ground({ tall }: FilmProps) {
  const frame = useCurrentFrame();
  const starts = scenes.map((scene) => scene.from), stops = starts.flatMap((start, index) => (index ? [start - 1, start + 40] : [0]));
  const tones = scenes.flatMap((scene, index) => (index ? [LIGHT[scenes[index - 1].id as SceneId], LIGHT[scene.id as SceneId]] : [LIGHT[scene.id as SceneId]]));
  const dark = nightAt(frame);
  const light = interpolateColors(frame, stops, tones);
  const glow: CSSProperties = { position: 'absolute', width: 1700, height: tall ? 1700 : 1500, left: tall ? -310 : 560, top: tall ? 520 : -240 };
  return (
    <AbsoluteFill style={{ background: COLOR.ground }}>
      <div style={{ ...glow, background: `radial-gradient(closest-side, ${light}, transparent)`, opacity: 1 - dark }} />
      <AbsoluteFill style={{ background: COLOR.night, opacity: dark }}>
        <div style={{ ...glow, background: 'radial-gradient(closest-side, oklch(0.27 0.02 75), transparent)' }} />
      </AbsoluteFill>
      {/* a very fine grain, so that the soft light has no steps in it once the film is packed */}
      <AbsoluteFill style={{ flexDirection: 'row', flexWrap: 'wrap', alignContent: 'flex-start', width: tall ? 1280 : 1920, opacity: 0.022 }}>
        {[0, 1, 2, 3, 4, 5].map((tile) => (
          <Img key={tile} src={staticFile('grain.png')} style={{ width: 640, height: 640, flex: 'none' }} />
        ))}
      </AbsoluteFill>
    </AbsoluteFill>
  );
}

type Place = { x: number; y: number; scale: number };
type Stand = { web: Place; phone: Place };

const WIDE_A: Stand = { web: { x: 1290, y: 128, scale: 0.92 }, phone: { x: 1714, y: 292, scale: 0.6 } };
const WIDE_B: Stand = { web: { x: 1366, y: 108, scale: 0.92 }, phone: { x: 938, y: 292, scale: 0.6 } };
const TALL_A: Stand = { web: { x: 505, y: 420, scale: 1.1 }, phone: { x: 850, y: 648, scale: 0.67 } };
const TALL_B: Stand = { web: { x: 575, y: 420, scale: 1.1 }, phone: { x: 230, y: 648, scale: 0.67 } };

/** Where the website and the phone stand in each scene: the middle of the top edge, and the size. They change sides, so that no part of a page stays hidden. */
const STANDS: Record<'wide' | 'tall', Record<SceneId, Stand>> = {
  wide: {
    hook: { web: { x: 1290, y: 1180, scale: 0.92 }, phone: { x: 1714, y: 1500, scale: 0.6 } },
    meet: WIDE_B, signs: WIDE_A, search: WIDE_B, day: WIDE_A, meals: WIDE_B, mood: WIDE_A, cook: WIDE_B, medicines: WIDE_A, fasting: WIDE_B, family: WIDE_A, more: WIDE_B, end: WIDE_A,
  },
  tall: {
    hook: { web: { x: 505, y: 2000, scale: 1.1 }, phone: { x: 842, y: 2300, scale: 0.72 } },
    meet: { web: { x: 575, y: 520, scale: 1.05 }, phone: { x: 220, y: 770, scale: 0.59 } },
    signs: TALL_A, search: { web: TALL_B.web, phone: { x: 215, y: 780, scale: 0.58 } }, day: TALL_A, meals: TALL_B, mood: TALL_A, cook: TALL_B, medicines: TALL_A, fasting: TALL_B, family: TALL_A,
    more: { web: { x: 580, y: 700, scale: 0.92 }, phone: { x: 260, y: 820, scale: 0.55 } },
    end: { web: { x: 430, y: 800, scale: 0.78 }, phone: { x: 830, y: 850, scale: 0.5 } },
  },
};

const between = (from: Place, to: Place, part: number): Place => ({ x: mix(from.x, to.x, part), y: mix(from.y, to.y, part), scale: mix(from.scale, to.scale, part) });

/** The website with the phone in front of it, on the same page at the same time. They turn a little while they travel and stand straight to be read. */
function Screens({ tall }: FilmProps) {
  const frame = useCurrentFrame(), stands = STANDS[tall ? 'tall' : 'wide'], entering = scenes.slice(1);
  if (frame < sceneOf('meet').from - 10) return null;
  const long = (id: string) => (id === 'meet' || id === 'end' ? 70 : 54);
  const place = (kind: keyof Stand, late: number) => entering.reduce((now, { id, from }) => between(now, stands[id as SceneId][kind], travel(frame, from - 8 + late, long(id))), stands.hook[kind]);
  const swing = entering.reduce((sum, { id, from }, index) => sum + Math.sin(Math.PI * travel(frame, from - 8, long(id) + 20)) * (index % 2 ? 1 : -1), 0);
  const held = ({ x, y, scale }: Place, turn: number, children: ReactNode) => (
    <div style={{ position: 'absolute', left: 0, top: 0, translate: `${x}px ${y}px` }}>
      <div style={{ position: 'absolute', width: 'max-content', transformOrigin: '50% 0', transform: `translate(-50%, 0) scale(${scale})${Math.abs(turn) > 0.02 ? ` perspective(2400px) rotateY(${turn}deg)` : ''}` }}>{children}</div>
    </div>
  );
  return (
    <>
      {held(place('web', 0), swing * 9, <Browser tall={tall} />)}
      {held(place('phone', 5), swing * 14, <Phone width={560} />)}
    </>
  );
}

type Drift = { food: string; from: SceneId; to: SceneId; width: number; wide: [number, number]; tall: [number, number]; turn: number };

/** Real food around the screens. Each flies in with its scene, floats, and leaves the way it came. */
const DRIFTS: Drift[] = [
  { food: 'komola', from: 'meet', to: 'meet', width: 230, wide: [1790, 885], tall: [90, 560], turn: -12 },
  { food: 'guava', from: 'signs', to: 'signs', width: 230, wide: [1830, 180], tall: [1000, 480], turn: 14 },
  { food: 'tomato', from: 'search', to: 'search', width: 220, wide: [1790, 890], tall: [960, 1420], turn: -10 },
  { food: 'capsicum', from: 'search', to: 'search', width: 230, wide: [815, 175], tall: [80, 490], turn: 12 },
  { food: 'banana', from: 'day', to: 'day', width: 280, wide: [1835, 175], tall: [1000, 480], turn: 8 },
  { food: 'pomegranate', from: 'meals', to: 'meals', width: 240, wide: [815, 175], tall: [80, 480], turn: 10 },
  { food: 'strawberry', from: 'meals', to: 'meals', width: 180, wide: [1790, 880], tall: [960, 1420], turn: -14 },
  { food: 'carrot', from: 'mood', to: 'mood', width: 270, wide: [850, 905], tall: [140, 1430], turn: 16 },
  { food: 'begun', from: 'cook', to: 'cook', width: 260, wide: [1790, 885], tall: [950, 1430], turn: -8 },
  { food: 'papaya', from: 'family', to: 'family', width: 270, wide: [1830, 180], tall: [150, 1430], turn: 10 },
  { food: 'lemon', from: 'more', to: 'more', width: 210, wide: [1790, 875], tall: [980, 1540], turn: 12 },
  { food: 'watermelon', from: 'end', to: 'end', width: 310, wide: [850, 920], tall: [150, 1450], turn: -10 },
  { food: 'orange', from: 'end', to: 'end', width: 210, wide: [1840, 170], tall: [1000, 830], turn: 14 },
];

function Drifting({ tall }: FilmProps) {
  const frame = useCurrentFrame();
  return DRIFTS.map(({ food, from, to, width, wide, tall: high, turn }, index) => {
    const start = sceneOf(from).from + 14 + (index % 2) * 8, last = sceneOf(to), end = to === 'end' ? Infinity : last.from + last.frames - 14;
    if (frame < start || frame > end + 40) return null;
    const here = land(frame, start), gone = end === Infinity ? 0 : travel(frame, end, 36), [x, y] = tall ? high : wide;
    // in the wide film the words stand on the left, so nothing may come in from there
    const away = (1 - here + gone) * 420 * ((tall ? x < 540 : y < 540) ? -1 : 1), float = Math.sin(frame / 62 + index * 1.7);
    return (
      <div key={food} style={{ position: 'absolute', left: x - width / 2, top: y - width / 2, translate: tall ? `${away}px ${float * 11}px` : `0 ${away + float * 11}px`, rotate: `${turn + float * 3 + away * 0.06}deg`, filter: 'drop-shadow(0 26px 26px oklch(0.35 0.03 70 / 0.22))' }}>
        <Food name={food} width={width} />
      </div>
    );
  });
}

/** The mango of the question. It is still there, smaller, when the app comes in with the answer. */
function Mango({ tall }: FilmProps) {
  const frame = useCurrentFrame(), meet = sceneOf('meet'), signs = sceneOf('signs');
  if (frame > signs.from + 30) return null;
  const here = land(frame, 0), aside = travel(frame, meet.from - 10, 62), gone = travel(frame, signs.from - 16, 40);
  const [x, y, width] = tall ? [mix(540, 975, aside), mix(1190, 560, aside), mix(860, 290, aside)] : [mix(1430, 1822, aside), mix(560, 190, aside), mix(860, 300, aside)];
  return (
    <div style={{ position: 'absolute', left: x, top: y, translate: `${gone * 500}px ${Math.sin(frame / 60) * 14}px`, scale: String(0.7 + here * 0.3), opacity: Math.min(1, frame / 10), rotate: `${-14 * (1 - here) + Math.sin(frame / 75) * 2.5 + aside * 12}deg`, filter: 'drop-shadow(0 50px 44px oklch(0.4 0.06 60 / 0.3))' }}>
      <Food name="ripe-mango" width={width} style={{ translate: '-50% -50%' }} />
    </div>
  );
}

/** What stands beside the screens in the tall film, where there is little room: only what the pages do not say themselves. */
const SMALL: Partial<Record<SceneId, { piece: ReactNode; style: CSSProperties }>> = {
  hook: { piece: TITLES.hook[1], style: { left: 90, top: 478 } },
  meet: { piece: TITLES.meet[1], style: { right: 60, top: 1672, zoom: 0.84 } },
  day: { piece: <Treat />, style: { left: 60, top: 1370 } },
  medicines: { piece: <Reminder />, style: { left: 50, top: 1330, zoom: 0.9 } },
  more: { piece: TITLES.more[1], style: { left: 100, top: 308, width: 1000, zoom: 0.9 } },
};

function Words({ id, tall }: { id: SceneId; tall: boolean }) {
  const frame = useCurrentFrame(), [title, piece] = TITLES[id], length = sceneOf(id).frames, isHook = id === 'hook';
  const leave = interpolate(frame, [length - 14, length], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const look: CSSProperties = { opacity: 1 - leave, translate: `0 ${-leave * 26}px`, color: id === 'fasting' ? COLOR.paper : COLOR.ink };
  const logo = id === 'meet' ? <Lands at={2} style={{ marginBottom: 26, width: 'fit-content' }}><Img src={staticFile('logo.svg')} style={{ width: 112, height: 112, display: 'block' }} /></Lands> : null;
  if (tall) {
    const small = SMALL[id], size = isHook ? 132 : id === 'meet' ? 128 : id === 'more' ? 78 : 96;
    return (
      <div style={look}>
        <div style={{ position: 'absolute', left: 90, top: 150, width: 900 }}>{logo}<Headline text={title} size={size} at={isHook ? 8 : 4} /></div>
        {small ? <div style={{ position: 'absolute', ...small.style }}>{small.piece}</div> : null}
      </div>
    );
  }
  return (
    <div style={{ position: 'absolute', left: 110, top: 60, height: 820, width: isHook ? 880 : 610, display: 'flex', flexDirection: 'column', justifyContent: 'center', ...look }}>
      {logo}
      <Headline text={title} size={isHook ? 148 : id === 'meet' ? 108 : 80} at={isHook ? 8 : 4} />
      <div style={{ marginTop: 44, width: 880, zoom: isHook ? 1 : 0.69 }}>{piece}</div>
    </div>
  );
}

function End({ tall }: FilmProps) {
  const said = spokenAt('end', 0);
  return (
    <div style={{ position: 'absolute', left: tall ? 90 : 110, top: tall ? 150 : 190, width: tall ? 900 : 610, color: COLOR.ink }}>
      <Lands at={said - 14} style={{ display: 'flex', alignItems: 'center', gap: 26, marginBottom: 40 }}>
        <Img src={staticFile('logo.svg')} style={{ width: 116, height: 116 }} />
        <div style={{ fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontSize: 84, letterSpacing: '-0.03em' }}>Pathya</div>
      </Lands>
      <Headline text="Food that fits your body." size={tall ? 116 : 100} at={spokenAt('end', 1) - 8} />
      <Lands at={spokenAt('end', 1) + 40}><div style={{ marginTop: 34, fontFamily: TEXT, fontSize: tall ? 32 : 29, lineHeight: 1.4, color: COLOR.quiet, textWrap: 'balance' }}>General guidance. It does not replace your doctor.</div></Lands>
    </div>
  );
}

const PHRASES = scenes.flatMap((scene) => scene.phrases.map((phrase) => ({ ...phrase, isNight: scene.id === 'fasting' })));

/** Two lines of about the same length where one would be too long for a narrow picture. */
function inLines(text: string, most: number): string[] {
  if (text.length <= most) return [text];
  const words = text.split(' '), cuts = words.slice(1).map((_, index) => index + 1);
  const longest = (cut: number) => Math.max(words.slice(0, cut).join(' ').length, words.slice(cut).join(' ').length);
  const best = cuts.reduce((one, other) => (longest(other) < longest(one) ? other : one));
  return [words.slice(0, best).join(' '), words.slice(best).join(' ')];
}

/** What the voice says, phrase by phrase, always in the same place. */
function Subtitles({ tall }: FilmProps) {
  const time = useCurrentFrame() / FPS, now = PHRASES.find((phrase) => time >= phrase.from - 0.05 && time < phrase.to);
  if (!now) return null;
  const show = Math.min(1, (time - now.from + 0.1) / 0.1);
  return (
    <div style={{ position: 'absolute', left: tall ? 0 : 110, right: tall ? 0 : undefined, bottom: tall ? 286 : 62, display: 'flex', justifyContent: tall ? 'center' : 'flex-start' }}>
      <div style={{ maxWidth: tall ? 900 : 1000, padding: tall ? '18px 34px 20px' : '14px 28px 16px', borderRadius: 30, background: now.isNight ? COLOR.paper : 'oklch(0.2 0.012 80 / 0.94)', color: now.isNight ? COLOR.ink : COLOR.paper, fontFamily: TEXT, fontWeight: 500, fontSize: tall ? 46 : 33, lineHeight: 1.28, textAlign: tall ? 'center' : 'left', whiteSpace: 'nowrap', opacity: show }}>{inLines(now.text, tall ? 36 : 32).map((line) => <div key={line}>{line}</div>)}</div>
    </div>
  );
}

export function Film({ tall }: FilmProps) {
  return (
    <AbsoluteFill style={{ overflow: 'hidden' }}>
      <Ground tall={tall} />
      <Drifting tall={tall} />
      <Mango tall={tall} />
      <Sequence from={sceneOf('end').from} name="end" layout="none"><End tall={tall} /></Sequence>
      <Screens tall={tall} />
      {scenes.filter((scene) => scene.id !== 'end').map((scene) => (
        <Sequence key={scene.id} from={scene.from} durationInFrames={scene.frames} name={scene.id} layout="none">
          <Words id={scene.id as SceneId} tall={tall} />
        </Sequence>
      ))}
      <Subtitles tall={tall} />
      <Audio src={staticFile('sound/film.wav')} />
    </AbsoluteFill>
  );
}
