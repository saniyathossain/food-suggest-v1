# Pathya design system

Written 2026-12-25 from the code (`codes/frontend/src/styles/`). Product truth stays in `PRODUCT.md`. This file describes what ships; when the
two disagree, fix one of them in the same change.

## World

Fruit behind glass, on a white ground. The page itself is nearly white (nearly black in dark) and empty: no picture behind it, no haze. On it
stand low tiles of tinted glass in the soft colour of a fruit's flesh. In each stands a real food, cut out, and its foot runs in behind a plate
of clear glass that holds the words. Keys are black. The home page opens with a fruit that is in season, a headline of three words and a search
capsule, low enough that the first row of tiles is seen without scrolling.

Pathya shares its craft with the owner's other apps (Repo Checker, Prep, Shell Console): liquid glass on what floats, the Allo typeface, soft
motion, the filter bar. It must not be a copy of them. These are Pathya's own:

- **The fruit tiles** (`FruitTile`, `fruit.css`) and the cut-out food on them.
- **The food of the day**: chosen by the server from what is in season, advised for some condition and never one to avoid; it changes daily.
- **The plate**, seen from above: a chart whose rim divides like the food (`Plate`), and the opening pane that serves real dishes (`Stage`).
- **The slim meter** for a share (`Share`), not rainbow tick marks.
- **The beads** at the foot of a long page, one for each part (`PageDock`).
- **Water stands only for water**: the glasses a person drinks.

Tried and turned down by the owner on 2026-12-25: a green banana-leaf world with leaf-shaped signs and rice-grain meters. On 2026-12-26 the sky and peach haze
with steam gave way to this world, chosen by the owner from three samples. Do not bring either back.

Full, flat fruit colours were tried on the same day and turned down as too loud. The new layout is on the home page (visitors and members). The pages about one thing
(a condition, a food, a recipe, an article) open with a `Band` of the same glass. The other pages have the new colours and keep their earlier layout.

## Rules

- **A fruit colour is never a verdict.** Tiles say what a thing is about. Avoid, go easy and eat more keep their own colours, always beside the
  word, and never on a fruit tile.
- **A condition has no colour of its own.** Its sign is quiet grey (`QUIET` in `lib/utils.ts`). Green, amber and red mean advice and nothing else.
- **Good news first.** Wherever the four verdicts are listed: eat more, fine, go easy, avoid (`VERDICTS` in `components/Verdict.tsx`).
- **Food never covers words.** Words lie on the plate, over the food, and keep 4.5:1 with the darkest and the brightest food behind them.
- **One edge per thing.** A pane is flat, with no shadow. `flow.css` flattens a pane inside a pane; never draw a box in a box.
- **Glass needs something behind it.** The plate of a tile lies over the food, the search capsule over the fruit, the bars over the page; those
  blur live. A pane on a flat tint (`juice`) is only translucent, with a lit rim. No hot white streaks, no neon glow.
- **A chosen thing stands on a drop.** In a row of choices the track is a shallow well and the chosen one lies on a drop of clearer glass that
  glides to the next choice. In the top bar the drop is black. Outside a track, a chosen chip is a soft tint.
- **The phone's tab bar is one capsule and a search drop**, the same on the website (`dock.css`), an iPhone and Android (`lib/app/tab_bar.dart`):
  clear glass, words in the full ink, the chosen sign washed in `primary` under a light lens. Reading downwards draws it in to the chosen sign;
  the way up, or a press on it, brings it back. In the app the lens can be dragged and a running timer takes the room between.
- **A sign has the colour of its kind** (`lib/kit/sign.dart`): the day, food, cooking, water, medicine, health, the night, reading. The same thing
  has the same sign and colour on every page. A condition and a verdict never take one of these.
- **One black key per view** (`main-key`; paper white in dark). Everything else that can be pressed is a white key (`key`).
- **Live blur belongs to what floats:** the bars, menus and sheets. Panes are translucent without `backdrop-filter`, so any number is free.

## Colour (`tokens.css`, light and dark in one `light-dark()` each)

| Role | Token | Use |
|---|---|---|
| Ground | `--background` | one plain colour |
| Fruit | `--fruit-mango/papaya/lime/water/melon/almond` | `juice` panes: `FruitTile`, the home page's bands; mango also `promo` |
| Plate | `--plate-face/blur/rim/light` | the clear glass that words lie on, over a food |
| Pane | `--pane` | `.surface`, flat |
| Accent | `--primary` (vermilion) | links, focus, the icon of what is chosen, a headline's second half |
| Call to action | `--main-key`, ink `--main-key-ink` | the main button of a view |
| Verdicts | `--avoid`, `--limit`, `--ok`, `--recommended` and `-ink` twins | chips, meters, lane heads; always beside the word |
| Kinds | `--tone-leaf/sun/sky/rose/iris/teal`, `--mango`, `--coral` | page signs, icon tiles, meters |

Text on a tint uses the tint's own ink, at 4.5:1 or more in both themes.

Set `color-scheme` on `<html>` only. The build lowers `light-dark()` to variables that are worked out where a token is declared, so a part that
sets its own scheme keeps the page's colours (pale text on yellow in dark). The dev server does not show this: check dark on a built copy.

## Type

Allo for text and Allo Display (corners round, `ROND` 100) for headlines, section titles and figures; Potro Sans Bangla for Bangla, digits too.
No other face, on the website or in the app: name `var(--font-sans)` / `var(--font-display)` or a `Look` style, never a face. Monospace is for pasted code only. All three are self-hosted under the OFL
(`src/fonts/`, licences beside them). Headlines are 640, figures 580, section titles up to 32 px, small print never under 13 px (14 px in Bangla).
Tracking goes from +0.006em on small text to -0.026em on the hero;
**Bangla is always zero** and gets more line height. Labels are words, never capitals. Figures are tabular.

## Shape and space

Corner roles: `sm` 7, `md` 12, `lg` 20, `xl` 28, `pill` full. An icon's tile is 30 % at every size. Use the role, not a pixel value. No
`corner-shape: squircle`: Chrome draws its shadows slowly, and the home and food pages dropped about twice as many frames with it. Page gutters 16, then 32 from 1024 px. Cards in one row share one height.

## Motion

Things arrive on a long soft deceleration (`--ease-out`), and a chosen drop travels on the spring `cubic-bezier(0.32, 0.72, 0, 1)`. Press gives
0.97 at once. Menus open from their key in 110 ms, pages in 320 ms, lists cascade 45 to 60 ms apart. Digits roll. The hero headline swells near
the pointer. The water card moves when it is poured or
touched, then rests. A plate's rim and a meter draw themselves once. Food is laid on the plate piece by
piece, the plate turns a little as the page is scrolled, and cards of a sideways rail settle as they come in. On the home page the food lands, rolls into its tile as it is
scrolled in and leans a little away from the pointer (`lib/lean.ts`); the water tile fills as high as has been drunk. Reduced motion: no movement. Reduced transparency or a
strained device: solid panes.

Motion runs on `transform`, `opacity` and `clip-path`, never on blur or size. Pages slide the way the bar runs: a tab further on comes from
the right, one before it from the left (`lib/router.ts`, `glass.css`). A graph draws itself the first time it is seen (`lib/inview.ts` on
`dash-pane`, `graphs.css`): the line from left to right, then its dots; bars and glasses rise; the sun's way is traced. When a filter or a sort
changes, the cards that stay glide to their new places (`lib/shuffle.ts`). The chosen part of a switch flows to the next one.

Scrolling is the browser's own: no script takes the wheel, so the page stops when the hand does. Sections rise in with
`animation-timeline: view()` (translate only: a word at the edge of the screen keeps its contrast; no script). The picture on a pressed card travels to the page it opens (`data-shot` on the
card, `.hero-shot` on the page, `lib/router.ts`).

## Parts

- `FruitTile` (`kit/fruittile.tsx`, `fruit.css`): the tile: food, plate, title that is the link, one line, and a figure or key at the plate's
  right. The home grids are in `pages/home/tiles.tsx`; every figure on them is counted by the server.
- `Band` (`kit/band.tsx`, `band.css`): the head of a page about one thing: a pane of fruit colour with the food in it, or a photo that fills it, and
  the name and first facts on a plate of clear glass whose rim bends the food. On a phone the food stands above the plate. Its picture is the
  page's largest paint: the server preloads it, so `CUTOUT_SIZES` and `PHOTO_SIZES` must equal `BAND_*_SIZES` in `services/home.rs`, and it never fades in.
  With `level={2}` it stands inside a page (the treat day on the plan): a second-level heading, and the picture waits until it is near.
- `Lanes` (`components/Lanes.tsx`): the four verdicts side by side; on a phone one at a time, under a switch with each one's name and count.
- `Later` (`kit/later.tsx`): holds the place of what lies below the first screens until the reader comes near or first moves.
- `Kept` (`kit/kept.tsx`): holds the place of a part whose answer is on the way, as tall as it stood on this device last time. With `shape` it
  shows that shape instead of a plain pane.
- Loading shapes (`kit/ink.tsx`, `kit/shapes.tsx`, `kit/routebones.tsx`): a page on its way shows its own panes, in the classes of the real
  thing, with words and pictures as soft marks. `Bones` paints all marks as one layer, and one light passes over them together; the light
  moves by `transform` only. What is known before the data (a headline, the fruit colours) is there at once. Nothing shows for the first
  150 ms. Change a page's shape together with the page. Reduced motion: the marks breathe; a strained device: they stand still.
- `useSettled` (`lib/settled.ts`): what is not part of the first screen (moving icons, status island, menu, question and note layers) waits
  until the page has loaded and a second and a half has passed, or until the reader's first move.
- `juice` (utility, with `data-fruit`): a pane of tinted glass. What lies on it (`surface`) turns to clear glass by itself.
- `PageHead` (`kit/pagehead.tsx`): coloured sign, headline, one line, actions. The other main pages open with it.
- `Stage` (`kit/stage.tsx`): the opening pane of foods, recipes and articles: a headline in two inks, one figure with its meter, up to three
  smaller counts, and a plate with dishes from that very list, cut by the pane's edge. Everything is counted from the list.
- `Trend` (`charts/Trend.tsx`): figures over time as a soft line that never overshoots, 2.25px, with a wash under it when it is alone and a dotted
  line for the reference, named with its number. A day without a figure stays empty and is crossed faintly. Pointer, touch and arrow keys read
  a day; a screen reader gets a table. The scale has one axis.
- `dash-pane` (`components/dash/Pane.tsx`): a part of the member's page: name, one line, one link, one graph. A verdict's colour appears only in
  the plan's own graph; every other graph takes a chart or tone colour. A limit that was passed is a larger dot, not a red one.
- `Share` (`charts/Share.tsx`), `Plate` (`charts/Plate.tsx`): a share, and a division. The words beside them carry the numbers.
- `shot-card` (`shot.css`): one picture, sharp at the top, melting into its own colours at the foot, where the words stand (`Photo melt`). No box on the picture. Recipes and conditions.
- `PageDock` (`kit/dock.tsx`): the beads, from 1024 px: filled as far as one has read, the present part opened out with its name. Home, plan,
  food, condition.
- `Callout` (`kit/callout.tsx`, `lib/callout.ts`, `callout.css`): a note of liquid glass whose neck runs to a bead on the food. The place is read
  from the picture's own transparency, so it fits any food of the day; the food's colour runs up the neck. It grows out of the bead after the
  food has landed and swells a little under the pointer. Each shows only where it has room beside the food.
- `useBend` (`lib/bend.ts`): the rim of a glass pane bends what lies behind it (a displacement map drawn from the pane's outline). Chromium only;
  elsewhere, on a strained device and for reduced transparency the plain blur stays. For panes with food behind them, nothing else.
- `FilterBar` (`kit/filterbar.tsx`): the one filter for a list. A glass capsule with search, "Filters", sort, the count and cards or rows. What
  is chosen stands on a second line as pills that can be removed. From 1024 px it stays under the top bar while the list scrolls.
- `Fact` (`kit/fact.tsx`): a figure with its share as a meter; `isWater` for real water. Only for real shares.
- `DayArc`, `MoonFace` (`components/fasting/`, `fasting.css`): the sun's way from suhoor to iftar with a dot for each hour, and the moon of a lunar
  day. The times and the date always stand beside them in words. Month marks differ in shape: dot, ring, bar, minus. Page `/fasting`, and
  the arc in the plan's header.
- `FastMenu`, `MenuMealColumn` (`components/plan/`, `menu.css`): three meals on one pane, parted by a hairline, their rows level with each other. A
  dish is its picture and its name; under it what to go light on and what else would do.
- `AccountMenu` (`components/AccountMenu.tsx`): the menu under the round picture, on every width: who is signed in, each part of the account by its
  own link (`/account?tab=medicines|history|billing`), Admin for staff, Sign out last. Signing out never needs another page.
- `PersonForm` parts (`components/account/PersonParts.tsx`, `account.css`): name of the part on the left, its fields on the right. The save bar
  comes up when something has changed and stays in reach above the phone's dock.
- `Swell` (`kit/swell.tsx`): the hero headline.
- `surface` pane, `tile` icon square, `seg` segmented control, `chip`, `data-table`.

The admin console sidebar and the External sync page (`sync.css`) are their own small worlds and keep their looks.
