// The web app's colours (codes/frontend/src/styles/tokens.css) as two Dart palettes, light and dark.

/** The colours the app uses: name in tokens.css. A new one is added here, never typed into Dart. */
export const COLOURS = ['background', 'foreground', 'card', 'popover', 'primary', 'primary-foreground', 'primary-soft', 'main-key', 'main-key-ink', 'secondary',
  'muted-foreground', 'faint-foreground', 'border', 'edge-near', 'avoid', 'limit', 'ok', 'recommended', 'avoid-ink', 'limit-ink', 'ok-ink', 'recommended-ink', 'tone-leaf',
  'tone-sun', 'tone-sky', 'tone-rose', 'tone-iris', 'tone-teal', 'fruit-mango', 'fruit-papaya', 'fruit-lime', 'fruit-water', 'fruit-melon', 'fruit-almond', 'pane', 'track',
  'bone', 'bone-hi', 'coral', 'mango', 'aubergine', 'chart-1', 'chart-2', 'chart-3', 'chart-4', 'chart-5', 'chart-6'];

const byte = (part) => Math.round(Math.min(1, Math.max(0, part)) * 255);

function fromOklch(light, chroma, hue) {
  const [a, b] = [chroma * Math.cos((hue * Math.PI) / 180), chroma * Math.sin((hue * Math.PI) / 180)];
  const [l, m, s] = [light + 0.3963377774 * a + 0.2158037573 * b, light - 0.1055613458 * a - 0.0638541728 * b, light - 0.0894841775 * a - 1.291485548 * b].map((part) => part ** 3);
  return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s]
    .map((part) => byte(part <= 0.0031308 ? 12.92 * part : 1.055 * part ** (1 / 2.4) - 0.055));
}

/** "#rrggbb", "rgb(r g b / a)", "oklch(l c h / a)" or "transparent" as 0xAARRGGBB. */
export function argb(css) {
  if (css === 'transparent') return '0x00000000';
  const hex = /^#([0-9a-f]{6})$/i.exec(css)?.[1];
  if (hex) return `0xFF${hex.toUpperCase()}`;
  const [, kind, inside] = /^(oklch|rgb)\(([\d.\s/]+)\)$/.exec(css) ?? [];
  if (!kind) throw new Error(`a colour written in a way that is not known: ${css}`);
  const [parts, alpha = '1'] = inside.split('/');
  const [first, second = 0, third = 0] = parts.trim().split(/\s+/).map(Number);
  const colour = kind === 'rgb' ? [first, second, third] : fromOklch(first, second, third);
  return `0x${[byte(Number(alpha)), ...colour].map((part) => part.toString(16).padStart(2, '0')).join('').toUpperCase()}`;
}

/** [light, dark] of one name; a name that points to another is followed. */
export function pairOf(css, name) {
  const value = new RegExp(`^  --${name}: ([^;]+);`, 'm').exec(css)?.[1].trim();
  if (!value) throw new Error(`tokens.css has no --${name}`);
  const other = /^var\(--([\w-]+)\)$/.exec(value)?.[1];
  if (other) return pairOf(css, other);
  const pair = /^light-dark\((.+?\)|[^,]+), (.+)\)$/.exec(value);
  return pair ? [argb(pair[1].trim()), argb(pair[2].trim())] : [argb(value), argb(value)];
}

export function paletteOf(css) {
  const rows = COLOURS.map((name) => ({ word: name.replace(/-(\w)/g, (_, letter) => letter.toUpperCase()), pair: pairOf(css, name) }));
  const palette = (name, at) => `const Palette ${name} = Palette(\n${rows.map(({ word, pair }) => `  ${word}: Color(${pair[at]}),`).join('\n')}\n);`;
  return `/// every colour of the app, by the name it has on the web
class Palette {
  const Palette({${rows.map(({ word }) => `required this.${word}`).join(', ')}});

${rows.map(({ word }) => `  final Color ${word};`).join('\n')}

  /// between two palettes, for the change from light to dark
  static Palette lerp(Palette from, Palette to, double at) => Palette(
${rows.map(({ word }) => `    ${word}: Color.lerp(from.${word}, to.${word}, at)!,`).join('\n')}
  );
}

${palette('lightPalette', 0)}

${palette('darkPalette', 1)}
`;
}
