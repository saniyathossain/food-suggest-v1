import { continueRender, delayRender, staticFile } from 'remotion';

/** Pathya's own colours, from codes/frontend/src/styles/tokens.css. */
export const COLOR = {
  ground: 'oklch(0.987 0.003 85)',
  night: 'oklch(0.165 0.006 75)',
  ink: 'oklch(0.2 0.012 80)',
  paper: 'oklch(0.955 0.003 80)',
  quiet: 'oklch(0.4 0.012 80)',
  card: '#ffffff',
  line: 'oklch(0.35 0.012 80 / 0.1)',
  track: 'oklch(0.38 0.025 80 / 0.1)',
  accent: 'oklch(0.535 0.186 38)',
  accentSoft: 'oklch(0.945 0.036 52)',
  sun: '#e0a93a',
} as const;

export const SIGN = {
  recommended: { ink: '#166534', soft: '#dcf3e2', icon: 'like', word: 'Eat more' },
  limit: { ink: '#854d0e', soft: '#fbead0', icon: 'easy', word: 'Go easy' },
  avoid: { ink: '#991b1b', soft: '#fbdedb', icon: 'avoid', word: 'Avoid' },
} as const;

export const TEXT = "Allo, 'Potro Sans Bangla', sans-serif";
export const DISPLAY = "'Allo Display', 'Potro Sans Bangla', sans-serif";

const FACES: [string, string, string][] = [
  ['Allo', 'allo-text-latin', '400 700'],
  ['Allo Display', 'allo-display-latin', '400 700'],
  ['Potro Sans Bangla', 'potro-sans-bangla-400-bengali', '400'],
  ['Potro Sans Bangla', 'potro-sans-bangla-600-bengali', '600'],
];

/** No picture is taken before every letter can be drawn in its own font. */
export function loadFonts(): void {
  const wait = delayRender('fonts');
  Promise.all(
    FACES.map(async ([family, file, weight]) => {
      const face = new FontFace(family, `url(${staticFile(`fonts/${file}.woff2`)}) format('woff2')`, { weight });
      document.fonts.add(await face.load());
    }),
  ).then(() => continueRender(wait));
}
