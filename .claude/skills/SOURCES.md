# Project skills: sources and licenses

Vendored copies, so every session and teammate gets the same design and engineering playbooks (2026-12-03).
Nothing here holds a secret. Binaries and bulk data are not committed (see "Not committed").

| Skill | Upstream | Version / pin | License | What was left out |
|---|---|---|---|---|
| `impeccable` | https://github.com/pbakaus/impeccable | skill 4.11.1, engine 0.1.31 | Apache-2.0 (`impeccable/LICENSE`) | `scripts/bin/` (the launcher downloads the engine binary once per user to `~/.impeccable/bin/<version>/`, checksum in `scripts/engine-checksums.txt`) |
| `unslop` | https://github.com/theclaymethod/unslop (installed via `npx skills`, 2026-11-03) | folder hash `17ed39c9` | MIT (SKILL.md frontmatter and README; upstream ships no LICENSE file) | `evals/` (2.4 MB test corpora), `plans/`, `.github/`, `ruff.toml` |
| `ui-ux-pro-max` | https://github.com/nextlevelbuilder/ui-ux-pro-max-skill | commit `8dcc92c1970fa40d204dcdcce42bda9862371501` (same pin as the sibling lnd project) | MIT (`ui-ux-pro-max/LICENSE`) | `data/` (3 MB of CSV catalogues, third-party, reproducible): `sh .claude/skills/ui-ux-pro-max/fetch-data.sh` restores it after a clone; git-ignored |
| `animate`, `animation-performance`, `apple-design`, `emil-design-eng`, `review-animations` | https://github.com/emilkowalski/skills | as installed 2026-11-27 | MIT, Copyright (c) 2026 Emil Kowalski (`emil/LICENSE`) | the other skills of that repo (not needed here) |

## How they are used here
- Design work starts with `impeccable` (PRODUCT.md, `.impeccable/surfaces/` and DESIGN.md are its inputs); `ui-ux-pro-max` is the lookup for palettes, type pairings and UX rules; the Emil Kowalski set decides motion (should it animate, curve, duration, frame budget); `unslop` cleans copy in `src/lang/en.ts` / `bn.ts` and docs.
- Update by re-copying from the upstream and changing the pin in this table. Do not edit a vendored file in place; project-specific rules belong in `CLAUDE.md`, `PRODUCT.md` and `aidlc-docs/`.

## Not committed
`ui-ux-pro-max/data/`, the Impeccable engine binary (user cache), `.agents/` (the `npx skills` symlink folder), `graphify-out/`, `.impeccable/live|cache|hook.cache.json`.
