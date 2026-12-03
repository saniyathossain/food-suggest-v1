# Design video analysis (2026-12-03)

Eight screen recordings from the owner's `~/Documents` (CleanShot). Raw files are not in the repo (see `.gitignore`: media is ignored). Frames were pulled with
`ffmpeg -vf fps=…,scale=420:-2,tile=6x4` into contact sheets and read frame by frame. Seven are posts from X showing UI micro-interactions; one is the
sibling lnd app. They are references for *feel*, not layouts to copy. Each row ends with what Pathya takes from it.

| # | Clip | What it shows | Take for Pathya |
|---|------|---------------|-----------------|
| 1 | 12-02 16.01 (12 s, 2896×1968) | lnd app in Bangla: pale gradient ground, frosted cards, ring gauges, a mind-map that pans and highlights one branch (rest dims to ~35 %), floating dock bottom-right | Bangla runs at 1.7+ line height with no tracking; one focus branch, the rest dimmed; calm pastel ground, glass only on floating chrome |
| 2 | 12-03 14.07 (10 s) | "Liquid" glass study: segmented control (Optics / Motion / Spatial) whose frosted pill slides between segments and stretches in the middle of the move; toggle whose thumb squashes wider while dragging; gauge with a glow dot; refractive text | Tab pill = one element sliding with a short stretch (transform only, 280 ms spring-like curve); toggle thumb widens on press; refraction stays out of the page (cost) |
| 3 | 12-03 14.10 (12 s) | Bento dashboard of tiles on off-white: tiles fade/scale out together then back in staggered ~20 ms apart; numbers count up (3,046 → 8,412); blue is the single accent, black tiles for contrast | Stagger-in for card grids (opacity+translate only, ≤ 8 items animated), count-up for plan numbers only on first view, one accent |
| 4 | 12-03 14.14 (8 s) | Status pills (Queued, Scheduled, In progress, High priority, Ready, Waiting, Paused, Reviewing): tinted bg + same-hue text + a tiny icon that animates when the pill appears; light and dark pair | Verdict chips: tint + ink + glyph, glyph animates once on enter; dark pairs use the sunk-hue tokens already in `tokens.css` |
| 5 | 12-03 14.15 (30 s) | Tool grid with a pinned row at the top; pinning springs the card up and the rest reflow; a menu toggles plain / rich look; dark glossy cards with coloured tops; dotted halftone frame | Pin/favourite = layout animation (FLIP) for foods and conditions; a plain / rich density switch; avoid halftone (decoration) |
| 6 | 12-03 14.17 (15 s) | Floating inspector panel anchored to a top-right icon, with sections (Needs you / Outputs / Sources); soft large shadow, hairline border, 14 px radius; it opens from its anchor (origin-aware scale 0.96→1 + fade), resize handle on its left edge | Popovers and the menu sheet open from their trigger (transform-origin), 160–200 ms, never from centre; this is the glass surface to keep: floating, shadowed, one border |
| 7 | 12-03 14.19 (16 s) | "On this page" rail: a thin line with a curved blue bracket that glides to the active item; items scale up near the pointer (fisheye), the rest stay small | Journey rail for long pages (condition, plan): scroll-spy with one gliding marker; fisheye is too much for touch, so only hover-capable pointers get a small scale |
| 8 | 12-03 14.21 (20 s) | Decision-loop diagram in light and dark: nodes with a soft glow on the active path, edge highlights travel along the route, detail card slides next to the node, content blurs for ~150 ms while swapping | Plan page "why" flow: active step lit, others at 55 %, blur-swap of text kept under 150 ms; theme switch must not change layout |

## Patterns across the clips
- **Glass is rare.** Only floating things (the pill, the panel, the dock) are glass; content sits on solid off-white or near-black surfaces. This matches Pathya's rule (PRODUCT.md, `.impeccable/surfaces`): glass on the dock, top bar, sheets, popovers only.
- **One element travels.** Selection is a single marker that moves between options (tab pill, TOC bracket, toggle thumb) rather than each option toggling its own background. It feels continuous and costs one transform.
- **Motion is short and staged.** 150–300 ms, ease-out for entering, parent first then children 20–40 ms apart, never more than ~8 items staggered. Exits are faster than entries.
- **Origin-aware.** Panels scale from their anchor, not the centre. Page changes carry direction (deeper = from right).
- **Numbers and state change visibly** (count-up, pill glyph, thumb stretch): feedback on the thing that changed, no toasts for it.
- **Light and dark are siblings.** Same layout, surfaces swap, accent stays one hue, shadows turn into 1 px lighter rims in dark.
- **Bangla** (clip 1): body 16–17 px, line height 1.7+, zero letter-spacing, no italic, generous padding; numbers in Bangla digits.

## Decisions for the build (checked against skills)
- *impeccable* (Operate mode, light-first, restraint): keep what exists (glass dock + top bar, FlavorFit pastel tiles), raise precision: one travelling marker for tabs/filters, origin-aware popovers, stagger on the first grid of a page only, one accent.
- *emil-design-eng / animate / animation-performance*: animate only `transform` and `opacity`; no `filter: blur` on large trees; interruptible CSS transitions rather than keyframes for hover/press; `prefers-reduced-motion` and `data-strained` turn travel into opacity-only or nothing.
- *ui-ux-pro-max* (UX rules): visible focus, 44 px touch targets, one primary action per view, loading states shaped like the content, no layout shift on font swap (size-adjust fallbacks), contrast ≥ 4.5:1 in both themes.
- *unslop*: copy added for the journey (step labels, empty states) stays plain and concrete; no "seamlessly", "elevate", "unlock".
- *Performance first*: nothing here may cost LCP/CLS/TBT; see `lighthouse.md` for the budget and the measured results.

## What was already in the app, and what this pass added
Reading the code against the clips showed most of the motion vocabulary already shipped in the earlier premium pass
(`styles/glass.css`, `components/kit/liquid.tsx`, `ui/switch.tsx`, `ui/segmented.tsx`, `lib/router.ts`). This pass does not redo it.

| Idea from the clips | Where it is |
|---|---|
| Sliding glass pill between options (2, 7) | `kit/liquid.tsx` (`useLiquid`, droplet stretch), used by the phone tab bar and `ui/segmented.tsx` |
| Toggle thumb stretches while pressed (2) | `ui/switch.tsx` |
| Origin-aware popovers, 160–200 ms (6) | `styles/utilities.css` (`transform-origin` from the Radix content vars) |
| Direction-aware page transitions (journey) | `lib/router.ts` + `styles/glass.css` §5 (`data-nav` deeper / shallower / peer) |
| Stagger-in, count-up (3) | `@utility stagger`, `kit/countup.tsx` |
| Breadcrumb, next-step, first-run, empty states (journey) | `components/journey/*` |
| Reduced motion, reduced transparency, strained device (all) | `glass.css`, `lib/device.ts` (`data-strained`) |

Added now (2026-12-03):
- **Hero shows the first step on a phone.** At 375 × 812 the "Build my plan" button sat under a 300 px photo and a five-line title, below the fold. The photo is capped at `min(28svh, 220px)` and the phone display size is `clamp(32px, 9.2vw, 40px)` (`styles/type.css`), so title, lead and button are in the first screen.
- **No layout shift while filter counts load** (`kit/filterchip.tsx` `pending`): the count's room is kept, so the chip row does not re-wrap when the numbers land (this was CLS 0.49 on `/foods` desktop).
- **Sort control names what it shows** (WCAG 2.5.3) and the food list has a screen-reader heading, so the heading order is h1, h2, h3.
- **Bar charts are a `div role="img"`**, not a `ul` with an image role (the list was invalid).
- Performance work (see `lighthouse.md`): the island's drawing code, the member dashboard and the Bangla font stylesheet leave the first bundle; the two Latin faces are preloaded; static files at the root get a cache policy.
