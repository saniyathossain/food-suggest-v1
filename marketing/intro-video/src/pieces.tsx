import type { ReactNode } from 'react';
import { Img, interpolate, staticFile, useCurrentFrame } from 'remotion';
import { COLOR, SIGN, TEXT } from './look';
import { arrive, countdown, land, spokenAt, travel } from './motion';
import type { IconName } from './parts';
import { Card, Food, Icon, Lands, NUMBER, Ring, Sign } from './parts';

/** The piece beside the screens in each scene. All are laid out for a column of 880 px and count frames from the start of their scene. */

const ANSWERS: [string, number, number][] = [
  ['Yes, it is only fruit.', 0, 0],
  ['No, never.', 500, 30],
  ['Only in the morning.', 60, 124],
  ['My uncle has two a day.', 330, 226],
];

export function Answers() {
  const at = spokenAt('hook', 1) - 6;
  return (
    <div style={{ position: 'relative', height: 310, fontFamily: TEXT, fontSize: 36, fontWeight: 500 }}>
      {ANSWERS.map(([text, left, top], index) => (
        <Lands key={text} at={at + index * 13} style={{ position: 'absolute', left, top }}>
          <div style={{ padding: '18px 30px', borderRadius: index % 2 ? '34px 34px 10px 34px' : '34px 34px 34px 10px', background: index % 2 ? COLOR.ink : COLOR.card, color: index % 2 ? COLOR.paper : COLOR.ink, whiteSpace: 'nowrap', boxShadow: '0 18px 44px -20px oklch(0.35 0.03 70 / 0.4)' }}>{text}</div>
        </Lands>
      ))}
    </div>
  );
}

export function Languages() {
  const frame = useCurrentFrame(), said = spokenAt('meet', 3);
  const slide = travel(frame, said + 26, 26);
  return (
    <Lands at={said - 8} style={{ width: 'fit-content' }}>
      <div style={{ position: 'relative', display: 'flex', padding: 10, borderRadius: 60, background: COLOR.track, fontFamily: TEXT, fontSize: 42, fontWeight: 600 }}>
        <div style={{ position: 'absolute', left: 10, top: 10, bottom: 10, width: 240, borderRadius: 50, background: COLOR.card, boxShadow: '0 8px 24px -8px oklch(0.35 0.03 70 / 0.35)', translate: `${slide * 240}px 0` }} />
        {['English', 'বাংলা'].map((name) => (
          <div key={name} style={{ position: 'relative', width: 240, height: 84, display: 'grid', placeItems: 'center' }}>{name}</div>
        ))}
      </div>
    </Lands>
  );
}

const SIGNED: { food: string; name: string; kind: keyof typeof SIGN; wait: number }[] = [
  { food: 'dherosh', name: 'Okra (dherosh)', kind: 'recommended', wait: 0 },
  { food: 'ripe-mango', name: 'Ripe mango', kind: 'limit', wait: 44 },
  { food: 'chomchom', name: 'Mishti', kind: 'avoid', wait: 84 },
];

export function Signs() {
  const frame = useCurrentFrame(), said = spokenAt('signs', 2);
  return (
    <div style={{ display: 'grid', gap: 18, fontFamily: TEXT, fontSize: 34 }}>
      {SIGNED.map(({ food, name, kind, wait }, index) => (
        <Lands key={food} at={36 + index * 9}>
          <Card style={{ display: 'flex', alignItems: 'center', gap: 28, padding: '14px 30px 14px 22px', height: 118 }}>
            <div style={{ width: 120, height: 92, display: 'grid', placeItems: 'center' }}><Food name={food} width={food === 'dherosh' ? 122 : 106} /></div>
            <div style={{ flex: 1, fontSize: 38, fontWeight: 600 }}>{name}</div>
            <div style={{ opacity: Math.min(1, Math.max(0, (frame - said - wait) / 8)), scale: String(0.7 + land(frame, said + wait) * 0.3), transformOrigin: 'right center' }}><Sign kind={kind} /></div>
          </Card>
        </Lands>
      ))}
      <Lands at={70}><div style={{ color: COLOR.quiet, fontSize: 30 }}>What each means with diabetes</div></Lands>
    </div>
  );
}

const TYPED = 'brocolli';

export function Search() {
  const frame = useCurrentFrame(), said = spokenAt('search', 1);
  const letters = Math.round(interpolate(frame, [said - 44, said + 14], [0, TYPED.length], { extrapolateLeft: 'clamp', extrapolateRight: 'clamp' }));
  const isBlinkOn = Math.floor(frame / 30) % 2 === 0 || letters < TYPED.length;
  return (
    <div style={{ display: 'grid', gap: 22, fontFamily: TEXT }}>
      <Lands at={20}>
        <Card style={{ display: 'flex', alignItems: 'center', gap: 24, padding: '0 36px', height: 120, borderRadius: 60, fontSize: 48 }}>
          <Icon name="search" size={46} />
          <span style={{ color: letters ? COLOR.ink : COLOR.quiet }}>{letters ? TYPED.slice(0, letters) : 'Search a food'}</span>
          <span style={{ width: 4, height: 56, marginLeft: -20, background: COLOR.accent, opacity: letters && isBlinkOn ? 1 : 0 }} />
        </Card>
      </Lands>
      <Lands at={said + 26}>
        <Card style={{ display: 'flex', alignItems: 'center', gap: 32, padding: '22px 36px', background: COLOR.accentSoft, height: 184 }}>
          <Food name="broccoli" width={150} />
          <div>
            <div style={{ fontSize: 30, color: COLOR.quiet }}>Best match</div>
            <div style={{ fontSize: 50, fontWeight: 600 }}>Broccoli</div>
          </div>
        </Card>
      </Lands>
    </div>
  );
}

export function Treat() {
  return (
    <Lands at={spokenAt('day', 1)}>
      <Card style={{ display: 'flex', alignItems: 'center', gap: 24, padding: '14px 40px 14px 30px', background: '#fbe3e6', height: 128 }}>
        <Food name="ice-cream" width={66} />
        <div style={{ fontSize: 40, fontWeight: 600, whiteSpace: 'nowrap' }}>One treat a week</div>
      </Card>
    </Lands>
  );
}

const MEALS: [string, string][] = [['egg', 'Breakfast'], ['guava', 'Mid-morning'], ['rui-fish', 'Lunch'], ['nuts', 'Snack'], ['broccoli', 'Dinner']];
/** The day as a low hill: the middle of the plate of each meal. */
const hill = (index: number): [number, number] => [76 + index * 182, 176 - 118 * (1 - ((index - 2) / 2) ** 2)];

export function Day() {
  const frame = useCurrentFrame();
  const line = travel(frame, 14, 88), round = 1100;
  return (
    <div style={{ fontFamily: TEXT }}>
      <div style={{ position: 'relative', width: 880, height: 290 }}>
        <svg width={880} height={290} style={{ position: 'absolute', overflow: 'visible' }}>
          <path d="M 76 176 Q 440 -60 804 176" pathLength={round} fill="none" stroke={COLOR.sun} strokeWidth={9} strokeLinecap="round" strokeDasharray={`${line * round} ${round * 2}`} opacity={Math.min(1, line * 12)} />
        </svg>
        {MEALS.map(([food, name], index) => {
          const [x, y] = hill(index);
          return (
            <Lands key={name} at={18 + index * 17} style={{ position: 'absolute', left: x - 90, top: y - 58, width: 180, display: 'grid', justifyItems: 'center', gap: 10 }}>
              <div style={{ width: 116, height: 116, borderRadius: 60, background: COLOR.card, display: 'grid', placeItems: 'center', boxShadow: '0 14px 34px -14px oklch(0.35 0.03 70 / 0.4)' }}><Food name={food} width={food === 'rui-fish' ? 98 : 78} /></div>
              <div style={{ fontSize: 28, fontWeight: 600 }}>{name}</div>
            </Lands>
          );
        })}
      </div>
      <div style={{ width: 'fit-content', margin: '18px auto 0' }}><Treat /></div>
    </div>
  );
}

const PLATE = [{ share: 0.226, color: '#e0a93a' }, { share: 0.054, color: '#2eabab' }];
const GAUGES = [
  { name: 'Sugar', most: 'of 50 g', value: 18.9, share: 0.378, digits: 1 },
  { name: 'Salt (sodium)', most: 'of 2000 mg', value: 433, share: 0.217, digits: 0 },
];

export function Counts() {
  const frame = useCurrentFrame(), said = spokenAt('meals', 1), part = arrive(frame, said - 24, 80);
  return (
    <Lands at={14}>
      <Card style={{ display: 'flex', alignItems: 'center', gap: 52, padding: '40px 48px' }}>
        <Ring size={300} parts={PLATE} part={part}>
          <div style={{ ...NUMBER, fontSize: 88 }}>{Math.round(559 * part)}</div>
          <div style={{ fontSize: 30, color: COLOR.quiet, marginTop: 8 }}>kcal</div>
        </Ring>
        <div style={{ flex: 1, display: 'grid', gap: 40 }}>
          {GAUGES.map(({ name, most, value, share, digits }, index) => {
            const full = arrive(frame, said + 26 + index * 16, 70);
            return (
              <div key={name}>
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'baseline', fontSize: 32, whiteSpace: 'nowrap' }}>
                  <span style={{ fontWeight: 600 }}>{name}</span>
                  <span style={{ color: COLOR.quiet, fontSize: 28 }}><b style={{ color: COLOR.ink, fontWeight: 600, fontVariantNumeric: 'tabular-nums' }}>{(value * full).toFixed(digits)}</b> {most}</span>
                </div>
                <div style={{ height: 16, borderRadius: 8, background: COLOR.track, marginTop: 16, overflow: 'hidden' }}><div style={{ width: `${share * 100}%`, height: '100%', borderRadius: 8, background: '#d97706', scale: `${full} 1`, transformOrigin: 'left' }} /></div>
              </div>
            );
          })}
        </div>
      </Card>
    </Lands>
  );
}

const MOODS: [IconName, string][] = [['moon', 'Tired'], ['flash', 'In a hurry'], ['drop', 'A rainy day'], ['heart', 'Something homely'], ['sun', 'A hot day'], ['bowl', 'Very hungry']];

export function Moods() {
  const frame = useCurrentFrame(), said = spokenAt('mood', 1), chosen = land(frame, said + 16);
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 20, fontFamily: TEXT, fontSize: 40, fontWeight: 600 }}>
      {MOODS.map(([icon, name], index) => {
        const isChosen = name === 'A rainy day', isOn = isChosen && frame >= said + 16;
        const press = isChosen ? 1 - 0.07 * Math.sin(Math.PI * Math.min(1, Math.max(0, (frame - said - 6) / 16))) : 1;
        return (
          <Lands key={name} at={14 + index * 6}>
            <div style={{ position: 'relative', display: 'flex', alignItems: 'center', gap: 18, height: 96, padding: '0 38px 0 30px', borderRadius: 50, overflow: 'hidden', background: COLOR.card, scale: String(press), color: isOn ? '#fff' : COLOR.ink, boxShadow: '0 16px 36px -20px oklch(0.35 0.03 70 / 0.45)' }}>
              {isChosen ? <div style={{ position: 'absolute', inset: 0, borderRadius: 50, background: COLOR.accent, opacity: Math.min(1, chosen), scale: String(0.6 + Math.min(1, chosen) * 0.4) }} /> : null}
              <span style={{ position: 'relative', display: 'flex' }}><Icon name={isOn ? 'check' : icon} size={42} /></span>
              <span style={{ position: 'relative' }}>{name}</span>
            </div>
          </Lands>
        );
      })}
    </div>
  );
}

const POT = [{ share: 0.37, color: '#ee8050' }, { share: 0.3, color: '#2eabab' }, { share: 0.09, color: '#e0a93a' }, { share: 0.07, color: '#5f8be0' }, { share: 0.07, color: '#ec7396' }, { share: 0.1, color: '#4a4741' }];

export function CookAndMake() {
  const frame = useCurrentFrame(), said = spokenAt('cook', 1);
  const turn = travel(frame, said - 10, 44), count = arrive(frame, said + 24, 90);
  const face = (place: number, children: ReactNode) => (
    <div style={{ position: 'absolute', inset: 0, opacity: 1 - Math.abs(place), translate: `${place * 160}px 0` }}>{children}</div>
  );
  const ran = Math.max(0, frame) / 60;
  return (
    <Lands at={14} style={{ position: 'relative', height: 380 }}>
      {face(-turn, (
        <Card style={{ height: '100%', display: 'flex', alignItems: 'center', gap: 52, padding: '0 48px' }}>
          <Ring size={284} parts={[{ share: 1 - (3 + ran) / 1200, color: COLOR.accent }]} part={arrive(frame, 20, 60)} width={0.06}>
            <div style={{ ...NUMBER, fontSize: 78 }}>{countdown(frame)}</div>
          </Ring>
          <div style={{ display: 'grid', gap: 12 }}>
            <div style={{ fontSize: 30, color: COLOR.quiet }}>Step 4 of 5</div>
            <div style={{ fontSize: 42, fontWeight: 600, lineHeight: 1.2 }}>Cover, and cook on low heat for 20 minutes.</div>
          </div>
        </Card>
      ))}
      {face(1 - turn, (
        <Card style={{ height: '100%', display: 'flex', alignItems: 'center', gap: 52, padding: '0 48px' }}>
          <Ring size={284} parts={POT} part={count}>
            <div style={{ ...NUMBER, fontSize: 84 }}>{Math.round(415 * count)}</div>
            <div style={{ fontSize: 30, color: COLOR.quiet, marginTop: 8 }}>kcal</div>
          </Ring>
          <div style={{ display: 'grid', gap: 12 }}>
            <div style={{ fontSize: 42, fontWeight: 600 }}>In one serving</div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 14 }}>{['carrot', 'turmeric', 'tomato'].map((food, index) => <Lands key={food} at={said + 30 + index * 12}><Food name={food} width={116} /></Lands>)}</div>
          </div>
        </Card>
      ))}
    </Lands>
  );
}

function Pill({ from, to }: { from: string; to: string }) {
  return (
    <div style={{ width: 172, height: 72, borderRadius: 40, rotate: '-24deg', background: `linear-gradient(90deg, ${from} 50%, ${to} 50%)`, boxShadow: 'inset 0 14px 14px -8px oklch(1 0 0 / 0.55), inset 0 -12px 14px -8px oklch(0.3 0.03 70 / 0.22), 0 20px 34px -16px oklch(0.35 0.03 70 / 0.5)' }} />
  );
}

export function Reminder() {
  const frame = useCurrentFrame(), said = spokenAt('medicines', 1);
  return (
    <Lands at={said + 4} from={-60}>
      <div style={{ fontFamily: TEXT, display: 'flex', alignItems: 'center', gap: 26, height: 144, padding: '0 38px 0 28px', borderRadius: 44, background: 'oklch(1 0 0 / 0.82)', backdropFilter: 'blur(24px)', boxShadow: '0 24px 60px -24px oklch(0.35 0.03 70 / 0.45), inset 0 0 0 1.5px oklch(1 0 0 / 0.8)' }}>
        <Img src={staticFile('logo.svg')} style={{ width: 88, height: 88 }} />
        <div style={{ flex: 1 }}>
          <div style={{ fontSize: 38, fontWeight: 600 }}>Pathya</div>
          <div style={{ fontSize: 34, color: COLOR.quiet, whiteSpace: 'nowrap' }}>A reminder you set</div>
        </div>
        <span style={{ color: COLOR.accent, display: 'flex', rotate: `${Math.sin(Math.max(0, frame - said - 18) / 4) * 16 * Math.exp(-Math.max(0, frame - said - 18) / 26)}deg` }}><Icon name="bell" size={56} /></span>
      </div>
    </Lands>
  );
}

export function Medicines() {
  const frame = useCurrentFrame();
  const near = arrive(frame, 16, 60), link = arrive(frame, 56, 40);
  return (
    <div style={{ display: 'grid', gap: 26, fontFamily: TEXT }}>
      <Lands at={10}>
        <Card style={{ height: 224, display: 'flex', alignItems: 'center', justifyContent: 'center', gap: 44 }}>
          <div style={{ translate: `${(1 - near) * -70}px 0` }}><Pill from="#2eabab" to="#f4f2ec" /></div>
          <div style={{ width: 96, height: 96, borderRadius: 50, background: '#d8efee', color: '#0f6060', display: 'grid', placeItems: 'center', scale: String(0.5 + link * 0.5), opacity: link }}><Icon name="search" size={48} weight={2} /></div>
          <div style={{ translate: `${(1 - near) * 70}px 0` }}><Pill from="#ee8050" to="#fbd9c8" /></div>
        </Card>
      </Lands>
      <Reminder />
    </div>
  );
}

export function Night() {
  const frame = useCurrentFrame(), line = travel(frame, 12, 110), round = 1100;
  const angle = Math.PI * (1 - line), x = 430 + Math.cos(angle) * 370, y = 200 - Math.sin(angle) * 170;
  return (
    <div style={{ fontFamily: TEXT, color: COLOR.paper, width: 860 }}>
      <svg width={860} height={236} style={{ overflow: 'visible', display: 'block' }}>
        <path d="M 60 200 A 370 170 0 0 1 800 200" fill="none" stroke="oklch(1 0 0 / 0.14)" strokeWidth={8} strokeLinecap="round" />
        <path d="M 60 200 A 370 170 0 0 1 800 200" pathLength={round} fill="none" stroke={COLOR.sun} strokeWidth={8} strokeLinecap="round" strokeDasharray={`${line * round} ${round * 2}`} opacity={Math.min(1, line * 14)} />
        <g opacity={Math.min(1, Math.max(0, (frame - 8) / 14))}>
          <circle cx={x} cy={y} r={42} fill="oklch(0.78 0.13 80 / 0.22)" />
          <circle cx={x} cy={y} r={24} fill={COLOR.sun} />
        </g>
      </svg>
      <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 12 }}>
        {[['Suhoor ends', '5:14 am', 'moon', 24], ['Iftar', '5:24 pm', 'sun', 84]].map(([name, time, icon, at]) => (
          <Lands key={name} at={Number(at)}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 14, fontSize: 36, color: 'oklch(0.82 0.006 80)' }}><Icon name={icon as IconName} size={38} />{name}</div>
            <div style={{ ...NUMBER, fontSize: 92, marginTop: 12 }}>{time}</div>
          </Lands>
        ))}
      </div>
    </div>
  );
}

const PEOPLE: [string, string, string, string][] = [['You', 'Diabetes', '#fbdcc9', '#a03a10'], ['Mother', 'High blood pressure', '#d8efee', '#0f6060'], ['Father', 'Fatty liver', '#e3e2f8', '#3f3b94']];
const LABS = [[0, 26], [150, 44], [300, 38], [450, 78], [600, 96], [750, 118]];

export function Family() {
  const frame = useCurrentFrame(), said = spokenAt('family', 1), draw = travel(frame, said, 70);
  const path = LABS.map(([x, y], index) => `${index ? 'L' : 'M'} ${x} ${y}`).join(' ');
  return (
    <div style={{ display: 'grid', gap: 22, fontFamily: TEXT }}>
      <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: 20 }}>
        {PEOPLE.map(([name, condition, soft, ink], index) => (
          <Lands key={name} at={14 + index * 9}>
            <Card style={{ height: 206, display: 'grid', justifyItems: 'center', alignContent: 'center', gap: 6 }}>
              <div style={{ width: 84, height: 84, borderRadius: 50, background: soft, color: ink, display: 'grid', placeItems: 'center', fontSize: 42, fontWeight: 600 }}>{name[0]}</div>
              <div style={{ fontSize: 34, fontWeight: 600 }}>{name}</div>
              <div style={{ fontSize: 26, color: COLOR.quiet, whiteSpace: 'nowrap' }}>{condition}</div>
            </Card>
          </Lands>
        ))}
      </div>
      <Lands at={said - 6}>
        <Card style={{ height: 212, padding: '24px 40px', position: 'relative' }}>
          <div style={{ fontSize: 32, fontWeight: 600 }}>HbA1c</div>
          <svg width={780} height={130} viewBox="-10 0 780 130" style={{ position: 'absolute', left: 40, bottom: 22, overflow: 'visible' }}>
            <path d={path} pathLength={1000} fill="none" stroke="#2eabab" strokeWidth={8} strokeLinecap="round" strokeLinejoin="round" strokeDasharray={`${draw * 1000} 2000`} opacity={Math.min(1, draw * 12)} />
            {LABS.map(([x, y], index) => <circle key={x} cx={x} cy={y} r={11 * Math.min(1, land(frame, said + index * 13))} fill="#fff" stroke="#2eabab" strokeWidth={6} />)}
          </svg>
          <Lands at={said + 74} style={{ position: 'absolute', right: 34, top: 22 }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 12, padding: '10px 24px 10px 18px', borderRadius: 40, background: SIGN.recommended.soft, color: SIGN.recommended.ink, fontSize: 30, fontWeight: 600 }}><Icon name="check" size={32} weight={2.4} />Sleep 7–8 hours</div>
          </Lands>
        </Card>
      </Lands>
    </div>
  );
}

const EXTRAS: [IconName, string][] = [
  ['drop', 'Water'], ['scale', 'BMI'], ['leaf', 'In season'], ['book', 'Short reads'], ['cook', '56 recipes'], ['chart', 'Weekly graphs'], ['printer', 'Print for the doctor'], ['moon', 'Dark mode'], ['offline', 'Works offline'],
];

/** Everything else that the app and the website do, named one by one. */
export function More() {
  const later = spokenAt('more', 1);
  return (
    <div style={{ display: 'flex', flexWrap: 'wrap', gap: 18, fontFamily: TEXT, fontSize: 38, fontWeight: 600 }}>
      {EXTRAS.map(([icon, name], index) => (
        <Lands key={name} at={index < 7 ? 20 + index * 20 : later + 4 + (index - 7) * 44}>
          <div style={{ display: 'flex', alignItems: 'center', gap: 16, height: 88, padding: '0 34px 0 26px', borderRadius: 50, background: COLOR.card, boxShadow: '0 16px 36px -20px oklch(0.35 0.03 70 / 0.45)' }}><Icon name={icon} size={40} />{name}</div>
        </Lands>
      ))}
    </div>
  );
}
