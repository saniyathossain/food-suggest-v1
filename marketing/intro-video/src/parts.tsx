import type { CSSProperties, ReactNode } from 'react';
import { createElement } from 'react';
import { Img, staticFile, useCurrentFrame } from 'remotion';
import icons from './icons.json';
import { COLOR, DISPLAY, SIGN, TEXT } from './look';
import { arrive, land } from './motion';

export type IconName = keyof typeof icons;

/** One icon of the app, drawn as a line in the colour of the text around it. */
export function Icon({ name, size, weight = 1.7 }: { name: IconName; size: number; weight?: number }) {
  const shapes = icons[name] as unknown as [string, Record<string, string>][];
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={weight} strokeLinecap="round" strokeLinejoin="round" style={{ flex: 'none' }}>
      {shapes.map(([tag, drawn], index) => createElement(tag, { ...drawn, key: index, strokeWidth: weight }))}
    </svg>
  );
}

export function Food({ name, width, style }: { name: string; width: number; style?: CSSProperties }) {
  return <Img src={staticFile(`food/${name}.webp`)} style={{ width, height: 'auto', display: 'block', ...style }} />;
}

/** A headline whose words come up one after another. */
export function Headline({ text, size, at = 0, color, align = 'left' }: { text: string; size: number; at?: number; color?: string; align?: 'left' | 'center' }) {
  const frame = useCurrentFrame();
  return (
    <div style={{ fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontSize: size, lineHeight: 1.06, letterSpacing: '-0.03em', color, textAlign: align, textWrap: 'balance' }}>
      {text.split(' ').map((word, index) => {
        const part = arrive(frame, at + index * 4, 50);
        return (
          <span key={index} style={{ display: 'inline-block', opacity: Math.min(1, part * 1.6), translate: `0 ${(1 - part) * 0.55}em`, marginRight: '0.24em' }}>
            {word}
          </span>
        );
      })}
    </div>
  );
}

export function Card({ children, style }: { children: ReactNode; style?: CSSProperties }) {
  return (
    <div style={{ background: COLOR.card, borderRadius: 44, boxShadow: '0 28px 64px -28px oklch(0.35 0.03 70 / 0.3), 0 3px 10px oklch(0.35 0.03 70 / 0.06)', fontFamily: TEXT, color: COLOR.ink, ...style }}>
      {children}
    </div>
  );
}

/** The app's sign for a food: its icon, its word and its colour together. */
export function Sign({ kind }: { kind: keyof typeof SIGN }) {
  const { ink, soft, icon, word } = SIGN[kind];
  return (
    <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4em', padding: '0.4em 0.85em 0.4em 0.65em', borderRadius: 99, background: soft, color: ink, fontWeight: 600, whiteSpace: 'nowrap' }}>
      <Icon name={icon} size={28} weight={2} />
      {word}
    </span>
  );
}

/** Something small that lands in its place. */
export function Lands({ at, children, style, from = 40 }: { at: number; children: ReactNode; style?: CSSProperties; from?: number }) {
  const frame = useCurrentFrame();
  const part = land(frame, at);
  return <div style={{ opacity: Math.min(1, Math.max(0, (frame - at) / 10)), translate: `0 ${(1 - part) * from}px`, scale: String(0.92 + part * 0.08), ...style }}>{children}</div>;
}

/** A ring in parts, like the app's: each part has a round end and a small gap. */
export function Ring({ size, parts, part, children, width = 0.1 }: { size: number; parts: { share: number; color: string }[]; part: number; children?: ReactNode; width?: number }) {
  const line = size * width, radius = (size - line) / 2, round = 2 * Math.PI * radius;
  const gap = line * 1.25;
  return (
    <div style={{ position: 'relative', width: size, height: size, flex: 'none' }}>
      <svg width={size} height={size} style={{ rotate: '-90deg' }}>
        <circle cx={size / 2} cy={size / 2} r={radius} fill="none" stroke={COLOR.track} strokeWidth={line} />
        {parts.map(({ share, color }, index) => {
          const start = parts.slice(0, index).reduce((sum, one) => sum + one.share, 0) * round * part;
          const length = Math.max(0.01, share * round * part - gap);
          return <circle key={index} cx={size / 2} cy={size / 2} r={radius} fill="none" stroke={color} strokeWidth={line} strokeLinecap="round" strokeDasharray={`${length} ${round}`} strokeDashoffset={-start - gap / 2} opacity={Math.min(1, part * 6)} />;
        })}
      </svg>
      <div style={{ position: 'absolute', inset: 0, display: 'flex', flexDirection: 'column', alignItems: 'center', justifyContent: 'center' }}>{children}</div>
    </div>
  );
}

export const NUMBER: CSSProperties = { fontFamily: DISPLAY, fontVariationSettings: "'ROND' 100", fontWeight: 600, fontVariantNumeric: 'tabular-nums', letterSpacing: '-0.03em', lineHeight: 1 };
