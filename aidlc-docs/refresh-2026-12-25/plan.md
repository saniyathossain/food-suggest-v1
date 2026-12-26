# Refresh, 2026-12-25

Request: bring the app up, update every dependency to latest stable, design in the look of the latest sessions, make the new global skills
available in the repo, remove claims and buzzwords from the content, polish.

## Dependencies
- Web: every package at its latest stable release, Node 26, npm 12. Rubik removed (headings use Plus Jakarta Sans).
- API: axum stack, SeaORM 2, redis 1, argon2 0.6, sha2 0.11, aes-gcm 0.11, rand 0.10, reqwest 0.13, rust-s3 0.39, ts-rs 12; Rust 1.94 or later.
- Old password hashes and sealed secrets still open: tests hold a hash and a sealed value made by other tools.
- Images: `node:26-alpine`, `rust:1-slim-trixie`, `debian:trixie-slim`.

## Content
- Migration `0063_plain_wording` (`database/seeders/wording_plain.sql`): 82 values rewritten in English and Bangla, safe to run twice. The seeder
  runs it last, so a fresh database gets the same words.
- About 50 UI strings rewritten per language. Statements that were not true are gone: what a free account includes, how many recipes have a
  video, that every rule cites a source, that Ramadan mode is free, that nothing is shared.

## Design
First pass (committed): a flat, calm look. The owner asked for the look of Repo Checker, Shell Console and Prep instead.

Second pass (this record, `DESIGN.md`): their dawn background, milk-glass panes, peach keys, Allo and Potro Sans Bangla typefaces, gliding
drop in every row of choices, water in the figure cards, swelling headline, and one filter bar for foods, recipes, articles and medicines.
Checked on the private instance (port 8110) in English and Bangla, light and dark, at 375, 768, 1024, 1280 and 1440 px.

Third pass, the same day (the owner asked for more on every page, and smoother scrolling): opening panes with a spectrum, ring of light,
picture cards under glass, a dock on long pages, sections that rise in, pictures that travel to their page, two-tone headlines.
The scroll library (lenis) is gone: the page used to drift about 0.67 s after the wheel stopped, now it stops within 0.02 s.
Narrower card shadows roughly halved the dropped frames on the food list (30 to 15, processor slowed four times).
The admin console was opened with a throwaway account (dashboard, foods, recipes); its other sections were not.

Fourth pass, the same day (the owner: "keep uniqueness, don't make it absolutely the same"): the craft stays the family's, the look is now
Pathya's own: banana leaf, thala, rice grains, stem, leaf-green keys. The borrowed background picture, peach keys, rainbow marks, ring orb and
section dock are gone. `DESIGN.md` lists what may not travel between the apps.

Fifth pass, the same day: the owner turned the green leaf world down. Back to sky and peach glass, with Pathya's own steam behind it, plate
chart, dishes on a plate, slim meters and beads. Larger section titles and small print. Squircle corners removed: dropped frames on a 4x slowed
CPU fell from 21 to 7-10 on the home page and from 16 to 3-7 on foods.

Sixth pass, 2026-12-26: three samples were shown for the home page and the owner chose "colours of fruit". White ground, black keys, flat panes on
every page; the home page rebuilt for visitors and members (large fruit of the day, fruit-coloured tiles). `GET /bootstrap` gained `front` (counts
and the food of the day). The layout of the other pages waits for the owner's word on the home page.

Seventh pass, the same day: the owner asked for softer colours, more glass, more movement and a smaller, tidier home page. Soft fruit colours,
food behind glass plates, one row of tiles visible on the first screen, all conditions on one shelf, swaps beside the tip, sources beside the
questions. For members the lane counts and the good foods by group were shown twice; they now stand once, in the three lanes.

Eighth pass, the same day: the owner liked the two notes beside the fruit and asked for a callout design and more liquid glass. The notes are now
callouts that touch the food, and glass over food bends at its rim (callouts, search capsule, tile plates).

## Skills
20 skills copied into `.claude/skills/`, `impeccable` updated; sources, licences and the ones left global on purpose are in
`.claude/skills/SOURCES.md`. They stay out of the image: both dockerignore files are allow-lists.

## Open, for a person
- 400 of 517 food rules have no source attached: a medical reviewer has to add them.
- The FAQ says personal details are not sold: the owner has to confirm that promise.

## Shared instance (port 8100)
Moved 2026-12-25 with migrations 0059 to 0063. Before: a dump in `docker/backups/` (git-ignored; restored and compared table by table) and the
old image kept as `food-suggest:before-2026-12-25`. To go back, restore the dump and start that image; the old image cannot run on the new schema.
