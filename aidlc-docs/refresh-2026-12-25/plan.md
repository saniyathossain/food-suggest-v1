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
`DESIGN.md` is the record. Main changes: one still mesh in place of saturated orbs, no gloss, glow, tilt or button sweep, upright headings, one
hairline per card, tint for the chosen state, iOS sliders and segments, one card for "How Pathya works", tint cards in place of glow cards.

## Skills
20 skills copied into `.claude/skills/`, `impeccable` updated; sources, licences and the ones left global on purpose are in
`.claude/skills/SOURCES.md`. They stay out of the image: both dockerignore files are allow-lists.

## Open, for a person
- 400 of 517 food rules have no source attached: a medical reviewer has to add them.
- The FAQ says personal details are not sold: the owner has to confirm that promise.

## Shared instance (port 8100)
Moved 2026-12-25 with migrations 0059 to 0063. Before: a dump in `docker/backups/` (git-ignored; restored and compared table by table) and the
old image kept as `food-suggest:before-2026-12-25`. To go back, restore the dump and start that image; the old image cannot run on the new schema.
