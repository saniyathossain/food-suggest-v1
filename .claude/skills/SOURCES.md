# Project skills: sources and licenses

Vendored copies, so every session and teammate gets the same design and engineering playbooks (2026-12-03, extended 2026-12-25).
Nothing here holds a secret. Binaries and bulk data are not committed (see "Not committed").

| Skill | Upstream | Version / pin | License | What was left out |
|---|---|---|---|---|
| `impeccable` | https://github.com/pbakaus/impeccable | skill 4.13.20, engine as pinned in `impeccable/scripts/VERSION` and `engine-checksums.txt` | Apache-2.0 (`impeccable/LICENSE`) | `scripts/bin/` (the launcher downloads the engine binary once per user to `~/.impeccable/bin/<version>/`, checksum in `scripts/engine-checksums.txt`) |
| `unslop` | https://github.com/theclaymethod/unslop (installed via `npx skills`, 2026-11-03) | folder hash `17ed39c9` | MIT (SKILL.md frontmatter and README; upstream ships no LICENSE file) | `evals/` (2.4 MB test corpora), `plans/`, `.github/`, `ruff.toml` |
| `ui-ux-pro-max` | https://github.com/nextlevelbuilder/ui-ux-pro-max-skill | commit `8dcc92c1970fa40d204dcdcce42bda9862371501` (same pin as the sibling lnd project) | MIT (`ui-ux-pro-max/LICENSE`) | `data/` (3 MB of CSV catalogues, third-party, reproducible): `sh .claude/skills/ui-ux-pro-max/fetch-data.sh` restores it after a clone; git-ignored |
| `animate`, `animate-expo`, `animation-performance`, `animation-vocabulary`, `apple-design`, `ask-emil`, `break-ui`, `choreograph`, `emil-design-eng`, `find-animation-opportunities`, `gestures`, `improve-animations`, `learn-taste`, `mobile-native`, `pick-ui-library`, `prototype`, `remove-animations`, `review-animations` | https://github.com/emilkowalski/skills | as installed 2026-11-25 | MIT, Copyright (c) 2026 Emil Kowalski (`emil/LICENSE`) | `ask-sonner` (the app does not use Sonner), `write-swift` (no Swift here) |
| `brand`, `design`, `design-system`, `ui-styling` | https://github.com/nextlevelbuilder/ui-ux-pro-max-skill | as installed 2026-12-01 | MIT (`ui-ux-pro-max/LICENSE`); `ui-styling/LICENSE.txt` for that folder | `banner-design`, `slides` (not needed) |
| `security-audit` | https://github.com/cloudflare/security-audit-skill | folder hash `8513eb3b`, 2026-11-11 | see upstream; the copy ships no LICENSE file | nothing |
| `find-skills` | https://github.com/vercel-labs/skills | folder hash `eb6a2330`, 2026-07-02 | see upstream; the copy ships no LICENSE file | nothing |
| `graphify` | https://github.com/safishamsi/graphify | as installed 2026-04-30 | see upstream; the copy ships no LICENSE file | its output folder `graphify-out/` is git-ignored |

## How they are used here
- Design work starts with `impeccable` (PRODUCT.md, `.impeccable/surfaces/` and DESIGN.md are its inputs); `ui-ux-pro-max` is the lookup for palettes, type pairings and UX rules; the Emil Kowalski set decides motion (should it animate, curve, duration, frame budget); `unslop` cleans copy in `src/lang/en.ts` / `bn.ts` and docs.
- Update by re-copying from the upstream and changing the pin in this table. Do not edit a vendored file in place; project-specific rules belong in `CLAUDE.md`, `PRODUCT.md` and `aidlc-docs/`.

## Left global on purpose
These stay in `~/.claude/skills` and still work in every session on a machine that has them:
- bug-bounty, `hunt-*`, red-team and exploit skills: offensive tooling has no place in a health app's repo.
- `bmad*`, `remotion-*`, `web3-audit`, `write-swift`: other workflows and stacks (planning here is AI-DLC).
- `diagram-design` (6.5 MB) and `stageshow` (3 MB): large example galleries.
- `nudge`: its licence forbids including it in a paid product, and Pathya has paid plans.

## Not committed
`ui-ux-pro-max/data/`, the Impeccable engine binary (user cache), `.agents/` (the `npx skills` symlink folder), `graphify-out/`, `.impeccable/live|cache|hook.cache.json`.
