# Content and features pass (owner request 2026-12-04)

> "More dynamic features and food combinations, recipes, medicines with images, more cases, more articles, more diseases (rog) and
> filters, aesthetic, dynamic, backend-centric with updated DB queries and seeds, lazy load, performance, front-end design with
> /impeccable and /apple-design."

Depth: feature (one-page inception + construction), medical content = general guidance + disclaimer, never dosing.
Defaults taken for the open questions are in `content-questions.md` (every one is a ★ default, changeable later as data).

## Tracks (in order, each ends in something checkable)
| # | Track | Backend | Frontend | Checkable by |
|---|---|---|---|---|
| 1 | Food combinations | table `food_pairs` (0059) + closed enum `PairKind` (CHECK, `make types`) + seed (0060) + `GET /foods/{slug}` carries `pairs`, `GET /foods/{slug}/pairs` + `?food=` on `/plan` meals | "Pairs well / Avoid together" on the food page; per-meal pair hints in the planner | `GET /api/v1/foods/turmeric` returns pairs in both languages; page at 375/768/1440 |
| 2 | Recipes | more rows in `database/seeders/recipes.json`, each fitted to conditions, with photos | recipe list shows them with filters | `/api/v1/recipes` count, each has fit + photo |
| 3 | Medicines with images | photo pipeline (Pixabay → WebP → media) for generics without a picture | Pill tile fallback already in place; verify | `/library/medicines` images count |
| 4 | Conditions (rog) + articles | seeded conditions (inactive until reviewed where the rule says so), details, rules, posts en+bn | nothing hard-coded | `/bootstrap` counts, `/posts` count |
| 5 | Filters and lists | `sort`, counted filters, page size and cursor on recipes, posts, foods, pairs | `lib/sorts.ts` criteria, counted chips | each list: search + counted filter + sort + page size |
| 6 | Front-end polish | none | `impeccable` + `apple-design`: glass on floating chrome only, Bangla type, light/dark, 375/768/1440, lazy below-the-fold, Lighthouse near 100 | screenshots, `lighthouse.md` numbers |

## Track 1 design (food combinations)
- Table `food_pairs(id, first_food_id, second_food_id, relation, reason jsonb {en,bn}, source_id, active)`; one row per unordered
  pair and relation (CHECK `first_food_id < second_food_id`, UNIQUE on the triple). No copy of what `links` or `food_rules` hold: those
  are food↔condition; `food_pairs` is food↔food with a *kind*, so it needs its own column set.
- `PairKind` (Rust enum, `app/enums`): `pairs_well`, `boosts_absorption`, `avoid_together`, `keep_apart`. `is_positive()` groups the first
  two for the UI ("Pairs well with" / "Better not together"). SQL CHECK holds the same four words; TS union is generated.
- The catalogue snapshot carries `food_pairs`, so a food page costs no extra query; the service resolves both ends, names, photos and
  the reason in one language (`?lang=`).
- Planner: a meal's items get `pair_notes` (a pair of foods both in that meal that is `avoid_together` / `keep_apart`, or a nice
  `pairs_well`), computed server-side from the same table.
- Admin writes pairs through the existing links admin surface is out of scope; pairs are seeded data and listed read-only in admin
  (open: admin editor, noted in `verification.md`).
- Medical honesty: reasons are general nutrition facts (vitamin C helps iron absorption, tea tannins reduce it); no dosing.

## Rules kept
Early returns, word names, file ≤ 400 lines, no N+1, DTOs only, `api-docs/openapi.yaml` updated, UI words in `lang/en.ts` + `bn.ts`,
migrations append-only (next free 0059), nothing committed.

## Verification (see `verification.md`)
`make check`, `cargo test` (Docker), `npx tsc -p tsconfig.json --noEmit`, `npm run check`, browser at 375/768/1440 light + dark on the
private instance (8110, `food_growth`).
