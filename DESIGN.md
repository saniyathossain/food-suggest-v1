# Pathya design system

Written 2026-12-25 from the code (`codes/frontend/src/styles/`). Product truth stays in `PRODUCT.md`. This file describes what ships; when the
two disagree, fix one of them in the same change.

## World

A calm kitchen table by a window. A cool grey canvas with a still pastel mesh behind it (lilac top left, sea glass right, amber low), white
panes with one hairline, and food photography as the only strong colour. The chrome that floats (top bar, phone dock, sheets, popovers) is
frosted glass. Everything in the page is flat.

## Rules

- **One edge per thing.** A card has a hairline or a tint, never both, and never a box inside a box. `flow.css` drops the frame of a card in a card.
- **Flat controls.** No gloss, no glow, no sweep, no lift on hover. Only a part that moves (a segment's plate, a switch or slider thumb) has a
  shadow.
- **Chosen = tint.** A chosen tab, chip or row is a soft tint of its colour with deep ink of the same hue. No border and no shadow on top.
- **Shadows fall.** Every shadow is offset and low. Coloured shadows are not used.
- **Blur belongs to chrome.** `glass` only on what floats over the page. Cards never use `backdrop-filter`; the mesh is still, so a
  translucent fill looks the same and costs nothing.

## Colour (`tokens.css`, light and dark in one `light-dark()` each)

| Role | Token | Use |
|---|---|---|
| Canvas | `--background`, `--mesh-lilac/sea/amber` | page ground, painted once on `body::before` |
| Pane | `--pane`, `--pane-rim` | `.surface`, chips, plain bordered boxes |
| Accent | `--primary` (violet) | links, focus, chosen state |
| Call to action | `--sun`, ink `--sun-ink` | the main button of a view |
| Verdicts | `--avoid`, `--limit`, `--ok`, `--recommended` and `-ink` twins | chips, meters, lane heads; always beside the word |
| Section tones | `--saffron`, `--mango`, `--coral`, `--aubergine`, `--river`, `--leaf` | icon tiles and tinted bands |

Text on a tint uses the tint's own ink (`tone-soft`, `tile`: 62 to 72 % tone mixed into the text colour), at 4.5:1 or more in both themes.

## Type

Plus Jakarta Sans for everything Latin, upright; Kohinoor Bangla or Noto Sans Bengali for Bangla. Weights stop at 700 (`font-extrabold` is
mapped to 700). Tracking: page titles −0.024em, section titles −0.018em, card titles −0.012em, hero −0.028em, body near zero, **Bangla always
zero**. Bangla headings need line height 1.34, text 1.72 to 1.82. Labels are set as words, never in capitals. Figures are tabular.

## Shape and space

Corner roles: small part `sm` 10, control `md` 12, box in a card `lg` 18, card `xl` 24 (28 with a continuous corner where the browser draws
one), pill `full`. Use the role, not a pixel value. Page gutters 16, then 32 from 1024 px; cards pad 20 to 28; sections sit 56 to 64 apart.

## Motion

Press gives at once (scale 0.97 in 100 ms) and settles in 220 ms without a bounce. Pages arrive in 300 ms and leave in 140. The tab tint
reaches to the new tab and settles in 380 ms. Lists cascade 30 ms apart, 240 at most. Content fades under the top bar through a scroll-driven
edge. Reduced motion: no movement. Reduced transparency or a strained device: solid panes.

## Parts

`surface` card · `tile` duotone icon square · `tone-ground` tinted band · `TintCard` one-hue card with a small chart in its own ink
(`kit/tintcard.tsx`) · `SectionTitle` icon tile, title, one line, action · `seg` raised plate on a track, or a gliding tint with
`data-liquid` · `chip` / `FilterChip` with its count · `promo` one violet card to a page · `data-table`.

The admin console sidebar and the External sync page (`sync.css`) are their own small worlds and keep their looks.
