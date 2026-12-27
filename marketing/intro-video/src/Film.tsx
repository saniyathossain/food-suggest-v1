import type { CSSProperties, ReactNode } from 'react';
import { Audio } from '@remotion/media';
import { AbsoluteFill, Img, Sequence, interpolate, interpolateColors, staticFile, useCurrentFrame } from 'remotion';
import { COLOR, DISPLAY, TEXT, loadFonts } from './look';
import type { SceneId } from './motion';
import { FPS, arrive, land, mix, sceneOf, scenes, spokenAt, travel } from './motion';
import { Food, Headline, Lands } from './parts';
import { Phone } from './Phone';
import { Answers, CookAndMake, Counts, Day, Family, Languages, Medicines, Moods, Night, Search, Signs, Window } from './pieces';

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
  end: ['Food that fits your body.', null],
};

/** The light behind each scene, one of the app's own tones. */
const LIGHT: Record<SceneId, string> = {
  hook: '#ffe3a6', meet: '#ffd9c2', signs: '#dcefc4', search: '#cdeedd', day: '#ffe7b0', meals: '#ffd9c2',
  mood: '#d3e6fb', cook: '#ffdcc6', medicines: '#cdeceb', fasting: '#e2e0fa', family: '#e2e0fa', end: '#ffe0b8',
};

function Ground({ tall }: FilmProps) {
  const frame = useCurrentFrame();
  const starts = scenes.map((scene) => scene.from), stops = starts.flatMap((start, index) => (index ? [start - 1, start + 40] : [0]));
  const tones = scenes.flatMap((scene, index) => (index ? [LIGHT[scenes[index - 1].id as SceneId], LIGHT[scene.id as SceneId]] : [LIGHT[scene.id as SceneId]]));
  const night = sceneOf('fasting'), dark = travel(frame, night.from, 26) - travel(frame, night.from + night.frames - 18, 26);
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

type Place = { x: number; y: number; scale: number; tilt: number };

/** Where the phone stands in each scene: the middle of its top edge, its size and how far it leans. */
const STANDS: Record<'wide' | 'tall', Record<SceneId, Place>> = {
  wide: {
    hook: { x: 1420, y: 1240, scale: 1, tilt: 8 }, meet: { x: 1420, y: 120, scale: 1, tilt: 0 }, signs: { x: 1440, y: 84, scale: 1.04, tilt: 2.5 }, search: { x: 1420, y: 110, scale: 1, tilt: 0 },
    day: { x: 1430, y: 84, scale: 1.04, tilt: -2.5 }, meals: { x: 1420, y: 110, scale: 1, tilt: 0 }, mood: { x: 1440, y: 90, scale: 1.02, tilt: 2.5 }, cook: { x: 1420, y: 110, scale: 1, tilt: 0 },
    medicines: { x: 1430, y: 90, scale: 1.03, tilt: -2.5 }, fasting: { x: 1420, y: 110, scale: 1, tilt: 0 }, family: { x: 1440, y: 90, scale: 1.02, tilt: 2 }, end: { x: 1690, y: 400, scale: 0.5, tilt: 0 },
  },
  tall: {
    hook: { x: 540, y: 2100, scale: 1.1, tilt: 6 }, meet: { x: 540, y: 640, scale: 1.12, tilt: 0 }, signs: { x: 540, y: 900, scale: 1.12, tilt: 0 }, search: { x: 540, y: 850, scale: 1.12, tilt: 0 },
    day: { x: 540, y: 890, scale: 1.12, tilt: -2 }, meals: { x: 540, y: 760, scale: 1.12, tilt: 0 }, mood: { x: 540, y: 800, scale: 1.12, tilt: 2 }, cook: { x: 540, y: 850, scale: 1.12, tilt: 0 },
    medicines: { x: 540, y: 860, scale: 1.12, tilt: -2 }, fasting: { x: 540, y: 850, scale: 1.12, tilt: 0 }, family: { x: 540, y: 900, scale: 1.12, tilt: 2 }, end: { x: 830, y: 1010, scale: 0.62, tilt: 0 },
  },
};

function MovingPhone({ tall }: FilmProps) {
  const frame = useCurrentFrame(), stands = STANDS[tall ? 'tall' : 'wide'];
  const place = scenes.reduce<Place>((now, scene, index) => {
    if (index === 0) return stands.hook;
    const to = stands[scene.id as SceneId], part = travel(frame, scene.from - 8, scene.id === 'meet' || scene.id === 'end' ? 64 : 52);
    return { x: mix(now.x, to.x, part), y: mix(now.y, to.y, part), scale: mix(now.scale, to.scale, part), tilt: mix(now.tilt, to.tilt, part) };
  }, stands.hook);
  if (frame < sceneOf('meet').from - 10) return null;
  return (
    <div style={{ position: 'absolute', left: 0, top: 0, translate: `${place.x}px ${place.y}px` }}>
      <div style={{ position: 'absolute', transformOrigin: '50% 0', translate: '-50% 0', scale: String(place.scale), rotate: `${place.tilt}deg` }}><Phone width={560} /></div>
    </div>
  );
}

type Drift = { food: string; from: SceneId; to: SceneId; width: number; wide: [number, number]; tall: [number, number]; turn: number };

/** Real food around the phone. Each flies in with its scene, floats, and leaves the way it came. */
const DRIFTS: Drift[] = [
  { food: 'komola', from: 'meet', to: 'meet', width: 250, wide: [1070, 800], tall: [70, 1180], turn: -12 },
  { food: 'broccoli', from: 'meet', to: 'meet', width: 260, wide: [1800, 860], tall: [1010, 1420], turn: 10 },
  { food: 'guava', from: 'signs', to: 'signs', width: 240, wide: [1812, 830], tall: [1020, 1330], turn: 14 },
  { food: 'tomato', from: 'search', to: 'search', width: 230, wide: [1090, 880], tall: [60, 1420], turn: -10 },
  { food: 'capsicum', from: 'search', to: 'search', width: 230, wide: [1800, 300], tall: [1015, 1040], turn: 12 },
  { food: 'banana', from: 'day', to: 'day', width: 290, wide: [1800, 860], tall: [1010, 1400], turn: 8 },
  { food: 'pomegranate', from: 'meals', to: 'meals', width: 250, wide: [1800, 260], tall: [1020, 1120], turn: 10 },
  { food: 'strawberry', from: 'meals', to: 'meals', width: 190, wide: [1085, 890], tall: [50, 1430], turn: -14 },
  { food: 'carrot', from: 'mood', to: 'cook', width: 290, wide: [1808, 880], tall: [1010, 1400], turn: 16 },
  { food: 'begun', from: 'cook', to: 'cook', width: 260, wide: [1810, 270], tall: [60, 1180], turn: -8 },
  { food: 'papaya', from: 'family', to: 'family', width: 280, wide: [1810, 840], tall: [1015, 1400], turn: 10 },
  { food: 'watermelon', from: 'end', to: 'end', width: 330, wide: [1080, 955], tall: [130, 1730], turn: -10 },
  { food: 'orange', from: 'end', to: 'end', width: 200, wide: [1830, 150], tall: [960, 860], turn: 14 },
];

function Drifting({ tall }: FilmProps) {
  const frame = useCurrentFrame(), center = tall ? 540 : 1430;
  return DRIFTS.map(({ food, from, to, width, wide, tall: high, turn }, index) => {
    const start = sceneOf(from).from + 14 + (index % 2) * 8, last = sceneOf(to), end = to === 'end' ? Infinity : last.from + last.frames - 14;
    if (frame < start || frame > end + 40) return null;
    const here = land(frame, start), gone = end === Infinity ? 0 : travel(frame, end, 36), [x, y] = tall ? high : wide;
    const away = (1 - here + gone) * (x < center ? -1 : 1) * 420, float = Math.sin(frame / 62 + index * 1.7);
    return (
      <div key={food} style={{ position: 'absolute', left: x - width / 2, top: y - width / 2, translate: `${away}px ${float * 11}px`, rotate: `${turn + float * 3 + away * 0.06}deg`, filter: 'drop-shadow(0 26px 26px oklch(0.35 0.03 70 / 0.22))' }}>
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
  const [x, y, width] = tall ? [mix(540, 960, aside), mix(1190, 700, aside), mix(860, 300, aside)] : [mix(1430, 1782, aside), mix(560, 250, aside), mix(860, 330, aside)];
  return (
    <div style={{ position: 'absolute', left: x, top: y, translate: `${gone * 500}px ${Math.sin(frame / 60) * 14}px`, scale: String(0.7 + here * 0.3), opacity: Math.min(1, frame / 10), rotate: `${-14 * (1 - here) + Math.sin(frame / 75) * 2.5 + aside * 12}deg`, filter: 'drop-shadow(0 50px 44px oklch(0.4 0.06 60 / 0.3))' }}>
      <Food name="ripe-mango" width={width} style={{ translate: '-50% -50%' }} />
    </div>
  );
}

function Words({ id, tall }: { id: SceneId; tall: boolean }) {
  const frame = useCurrentFrame(), [title, piece] = TITLES[id], length = sceneOf(id).frames;
  const leave = id === 'end' ? 0 : interpolate(frame, [length - 14, length], [0, 1], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' });
  const isBig = id === 'hook' || id === 'meet', size = tall ? (isBig ? 132 : 104) : isBig ? 148 : 100;
  return (
    <div style={{ position: 'absolute', left: tall ? 90 : 130, top: tall ? 150 : 70, height: tall ? undefined : 860, display: 'flex', flexDirection: 'column', justifyContent: tall ? 'flex-start' : 'center', width: tall ? 900 : 880, opacity: 1 - leave, translate: `0 ${-leave * 26}px`, color: id === 'fasting' ? COLOR.paper : COLOR.ink }}>
      {id === 'meet' ? <Lands at={2} style={{ marginBottom: 34, width: 'fit-content' }}><Img src={staticFile('logo.svg')} style={{ width: 128, height: 128, display: 'block' }} /></Lands> : null}
      <Headline text={title} size={size} at={id === 'hook' || id === 'family' ? 8 : 4} />
      <div style={{ marginTop: tall ? 44 : 52, width: 880 }}>{piece}</div>
    </div>
  );
}

function End({ tall }: FilmProps) {
  const frame = useCurrentFrame(), said = spokenAt('end', 0), slide = arrive(frame, 6, 70);
  return (
    <>
      <div style={{ position: 'absolute', left: tall ? 60 : 930, top: tall ? 960 : 250, translate: `${(1 - slide) * (tall ? -300 : 500)}px 0`, opacity: Math.min(1, slide * 2) }}><Window width={tall ? 800 : 880} /></div>
      <div style={{ position: 'absolute', left: tall ? 90 : 130, top: tall ? 190 : 210, width: tall ? 900 : 760, color: COLOR.ink }}>
        <Lands at={said - 14} style={{ display: 'flex', alignItems: 'center', gap: 30, marginBottom: 46 }}>
          <Img src={staticFile('logo.svg')} style={{ width: 132, height: 132 }} />
          <div style={{ fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontSize: 92, letterSpacing: '-0.03em' }}>Pathya</div>
        </Lands>
        <Headline text="Food that fits your body." size={tall ? 124 : 116} at={spokenAt('end', 1) - 8} />
        <Lands at={spokenAt('end', 1) + 40}><div style={{ marginTop: 44, fontFamily: TEXT, fontSize: 32, lineHeight: 1.4, color: COLOR.quiet, textWrap: 'balance' }}>General guidance. It does not replace your doctor.</div></Lands>
      </div>
    </>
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
    <div style={{ position: 'absolute', left: tall ? 0 : 130, right: tall ? 0 : undefined, bottom: tall ? 330 : 72, display: 'flex', justifyContent: tall ? 'center' : 'flex-start' }}>
      <div style={{ maxWidth: tall ? 900 : 1000, padding: tall ? '18px 34px 20px' : '14px 28px 16px', borderRadius: 30, background: now.isNight ? COLOR.paper : 'oklch(0.2 0.012 80 / 0.94)', color: now.isNight ? COLOR.ink : COLOR.paper, fontFamily: TEXT, fontWeight: 500, fontSize: tall ? 46 : 38, lineHeight: 1.28, textAlign: 'center', whiteSpace: 'nowrap', opacity: show }}>{inLines(now.text, tall ? 36 : 60).map((line) => <div key={line}>{line}</div>)}</div>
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
      <MovingPhone tall={tall} />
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
