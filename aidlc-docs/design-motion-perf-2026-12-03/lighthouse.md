# Lighthouse: before and after (2026-12-03)

Lighthouse 13.7 node API, Chrome headless, default throttling (mobile: Slow 4G + 4x CPU; desktop: 10 Mbps, no CPU slowdown).
Theme set through `localStorage` key `pathya.prefs`. Target: the private instance (`foodg`, port 8110), which serves `dist` with the Rust API (brotli, immutable `/assets`).
"Before" = the build at `HEAD` (built from `git archive`, served by a static brotli server with the same proxy). "After" = this working tree in the private image.

Two harnesses, because one Chrome keeps its HTTP cache between runs:

- **Warm batch**: one Chrome for all runs (`run.mjs`, `disableStorageReset`). Second visit of a user. 6 pages x mobile/desktop x light/dark = 24 runs.
- **Cold single runs**: a fresh Chrome per run (`full.mjs`). First visit of a user, the number that matters for a link shared in a chat.

## Scores

| Page (mobile, light) | Before warm | After warm | Before cold LCP | After cold LCP | After cold score |
|---|---|---|---|---|---|
| `/` | 85–96 (LCP 2.7–4.2 s) | 98 (2.3 s) | 3.2 s | 2.6 s | 97 |
| `/foods` | 100 (desktop light 79: CLS 0.487) | 100 | 4.1 s | 3.0 s | 94 |
| `/recipes` | 100 (CLS 0.135 cold) | 100 | 6.3 s | 4.6 s | 84 |
| `/condition/diabetes` | 100 | 100 | 5.0 s | 4.0 s | 87 |

Warm batch after: **all 24 runs score 100 except `/` mobile light = 98** (LCP 2.3 s, the hero image on a throttled phone). Dark mobile and every desktop run is 100.
Accessibility, best practices and SEO are 100 on every run after (before: accessibility 97 on `/`, 98 on `/foods`).
CLS after: 0 to 0.001 on every page (before: `/foods` desktop light 0.487 giving a score of 79; `/recipes` 0.135).

## Causes found and what changed

| Cause | Evidence | Fix |
|---|---|---|
| Filter chip counts arrived after the list and pushed the row | CLS 0.487 on `/foods` desktop, 0.135 on `/recipes` | `FilterChip pending` renders an invisible placeholder with the width of the count until it arrives |
| First bundle carried the status island drawing code, the dashboard and the Bengali stylesheet | `index` 150 KB gzip | Island drawing (`IslandSlot`), `MealIsland`, `Dashboard` are lazy, mounted after idle; first bundle about 106 KB gzip (-29%) |
| English pages fetched the 107 KB Noto Bengali font | network log | `index.css` no longer imports it; `banglaFontReady()` loads the stylesheet on a Bangla start or a language switch |
| About 100 chunk requests at 600 ms competed with LCP | request waterfall | idle warm (`App.tsx`) waits for `load` plus 2.5 s; the other-language warm (`lib/warm.ts`) waits for `load` plus 4 s |
| Root static files (favicon, manifest, icons) had no cache policy | headers | `routes/web.rs` `cache_policy`: HTML `no-cache`, other root files one hour plus stale-while-revalidate; `/assets` stays immutable |
| Hero CTA below the first phone viewport | screenshots at 375 | smaller phone headline (`type.css`), image capped to `min(22svh, 172px)`, lead clamped to four lines on phones, tighter gaps |
| Sideways scroll of 2 to 8 px between 667 and 1023 px (rails pulled out by `clamp(14px,2.4vw,32px)` while the page gutter is 16 px) | `scrollWidth` 770 at 768 | `Lanes`, `bones`, `carousel` use `-mx-4 px-4` (`lg:` 32 px for the carousel), the same numbers as the `page` gutter; `scrollWidth` = 768 |
| Accessibility: list item outside a list, heading order, label-in-name | Lighthouse a11y 97/98 | `GlowBars` uses `div`/`span`; `/foods` has an sr-only `h2`; `SortSelect` aria-label starts with the visible text |

Cold dark mobile on the final build: `/` 98 (LCP 2.4 s), `/recipes` 85 (LCP 4.4 s).

Checked in the browser at 375, 768 and 1440 in light and dark, English and Bangla (font loads on a Bangla start; on an English start it arrives after `load` plus 4 s, not at first paint): no sideways scroll, hero CTA at 651–699 px of a 812 px phone (dock starts at 735 px), no console errors.

## Broken images

A picture that fails to load never shows the browser's broken-image icon. `Photo` and `Cutout` swap to `Artwork` (tinted wash in the food group's colour, glass bead with the group icon, ghost initial; `small` for thumbnails under about 64 px); the plain thumbnails (medicine icon, admin media pickers) use `kit/thumb.tsx` with a tile fallback. The failure is tied to the `src`, so a gallery switch tries the next picture again. Checked by pointing every image at a 404 in light and dark at 375 and 1440.

## Tried and dropped

- Font preload from the page head: LCP of `/recipes` went 1.2 s to 6.6 s (competes with the first bundle). Removed.
- Restoring Vite's preload map (`modulePreload` without `resolveDependencies`): `/recipes` cold 6.3 s to 4.5 s, but it adds about 2 KB gzip to the first bundle for every route; the lazy chunks plus a delayed warm reach 4.6 s without it.
- A build plugin that injects a per-route `modulepreload` script: `/recipes` 5.4 s, `/condition` 5.0 s (no change from the baseline), and a route table to keep in step with `App.tsx`. Removed.

## Open

- Cold mobile `/recipes` (84) and `/condition` (87) are lifted by the lazy chunk chain (index, page, parts) on 4x CPU Slow 4G. Next step would be route-level SSR or a prerendered shell per page; not done here.
- Image variants are stored at 32/160/480/960/1600 px; a 640 px step would trim the phone hero. Needs media regeneration, so left open.
- The first stylesheet is render-blocking; it cannot be inlined because the CSP has `style-src 'self'`.
- Numbers vary by about 5 points between runs on a laptop; the browser pane open at the same time skews them, so the batch ran with it closed.

# Second pass, 2026-12-26 (glass heads, faster first screen)

Private instance, port 8110, first visit (nothing cached), Lighthouse's own slow phone and its desktop. One run per page, one after another
on a quiet machine; runs differ by a few points.

| Page (phone) | Before: score, LCP | After: score, LCP |
|---|---|---|
| `/` | 86, 2.8 s (blocked 390 ms) | 99, 2.2 s (0 ms) |
| `/foods` | 91, 3.6 s | 94, 3.2 s |
| `/condition/diabetes` | 86, 4.2 s | 97, 2.6 s |
| `/food/white-rice` | 89, 3.8 s | 97, 2.6 s |
| `/read` | 83, 4.8 s | 91, 3.5 s |
| `/recipes` | the run gave no score | 91, 3.5 s |

After, on desktop: 100 on all six (LCP 0.5 to 0.7 s); desktop was not measured before this pass. Accessibility, best practices and SEO are 100
and CLS is 0 on every run after. First download: 138.5 to 130.8 KB (brotli).

| Cause | Fix |
|---|---|
| About 80 KB of code that no first screen needs (moving icons, status island, conditions menu, question and note layers) came at the first idle moment, ahead of the page's own words | `lib/settled.ts`: it waits for `load` plus 1.5 s, or the reader's first move |
| The page's code and picture were found late | `services/shell.rs` and `support/bundle.rs` name the page's module and picture in the HTML; `public/theme.js` asks for its data at once |
| The first cards of `/foods` and `/recipes` loaded their pictures lazily | `eager` on the first two |
| New content began unseen, so it counted as painted late | `lib/reveal.ts` starts faint (0.35), not at 0 |
| The home page jumped while scrolling (0.54 to 1.07 in the sweep, which scrolls; Lighthouse does not) | the lower parts hold their place while their data loads; now 0.04 or less |
| A member's home page jumped when the plan arrived (0.07 to 0.43) | `FirstRun` holds its place, `kit/kept.tsx` remembers how tall the plan's parts stood; now 0.001 from the second visit with a plan |

Tried and dropped: grouping small files into larger ones (several forms). It made pages heavier (the condition page 32 to 63–75 KB).

Still open: the first visit after a plan is made still moves once (0.07 to 0.19), since no height is remembered yet. `/read` and `/recipes`
stay at 91 on the slow phone: their words are drawn by the script, so the next step would be drawing them on the server.

# Third pass, 2026-12-26 (loading shapes, motion, smaller first file)

Same instance, same way of measuring: one run per page on a quiet machine, so a point or two is noise.

| Page (phone) | Before: score, LCP | After: score, LCP |
|---|---|---|
| `/` | 99, 2.2 s | 99, 2.2 s |
| `/foods` | 94, 3.2 s | 94, 3.1 s |
| `/condition/diabetes` | 97, 2.6 s | 97, 2.6 s |
| `/food/white-rice` | 97, 2.6 s | 98, 2.5 s |
| `/read` | 91, 3.5 s | 93, 3.2 s |
| `/recipes` | 91, 3.5 s | 91, 3.5 s |

Desktop: 100 on all six. Accessibility, best practices and SEO are 100, CLS 0 and nothing blocked, on every run.

| Cause | Fix |
|---|---|
| An update of the icon pack had put every icon into the first file | `vite.config.ts` (`iconsOnDemand`) reads the pack's new index file, in dev and in the build |
| Both languages were in the first file | each is its own file; `public/theme.js` asks for the reader's one at once |
| The status island was in the first file | `components/island/MealLayer.tsx`, after the first screen |

The first file went from 160 to 97 KB (gzip).

Found on the way: on touch screens the skip link stood in the page's flow, so every page began 45 px lower (`base.css`). Without a line, a
missing part could leave the home page blank; now the part is left out (`lib/extra.ts`) and a page says why it is not here (`ErrorBoundary`).
