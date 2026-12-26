# AI-DLC state — Pathya (food-suggest-v1)

| Stage | Status | Notes |
|---|---|---|
| Inception: requirements | done (draft v1) | `inception/requirements.md` |
| Inception: application design | done (draft v1) | `inception/application-design.md` |
| Inception: roadmap / units | done | `inception/roadmap.md` |
| U1 Foundation (API skeleton, catalog, BD seed, glass UI, Docker) | **built 2026-11-15** | `construction/u1-foundation/` |
| U1.1 Images + media library on S3 (MinIO) | **built 2026-11-15** | `construction/u1-foundation/plan.md` §Media |
| Visual redesign (Lifesum-standard light UI, glass dock/top bar only) | built 2026-11-15, verifying | `.impeccable/surfaces/` |
| **Platform (accounts, RBAC, freemium, admin data views, SEO/PWA/analytics)** | **Inception → Requirements: waiting on answers** | `platform-2026-11-15/requirement-verification-questions.md` |
| Code structure: shared types, artisan console, never-blank, UI kit | built 2026-11-15; module move planned | `code-structure-2026-11-15/plan.md` |
| U2 Accounts + saved plans | folded into Platform | |
| **Growth pass (graphs, richer content, more conditions + engine criteria, admin, plan features, search/docs)** | requirements answered (defaults); **Track 1 graphs started 2026-11-23**; **Track 2 backend/admin/data built 2026-11-23** (meal log, tier features, medical reviewer, engine criteria + why, PCOS/anaemia drafts, admin ops, search index, API docs); browser verification in `growth-2026-11-23/verification.md` | `growth-2026-11-23/plan.md` |
| **Premium pass (liquid-glass UI, journey, admin console sidebar + data tables, charts, medicines library + photos, tier spotlight, security filter)** | built 2026-11-23 on the private instance (port 8110), rules recorded in `.claude/instructions/aidlc-workflow.md` and `CLAUDE.md`; data sync config and DB-driven links are separate sessions | `growth-2026-11-23/` |
| **Design, motion and performance pass (skills vendored, video analysis, Lighthouse)** | built 2026-12-03 on the private instance (port 8110): skills in `.claude/skills/` (`SOURCES.md`), ignore files tightened, CLS/a11y/bundle fixes, warm 24/24 runs 98–100, cold LCP lower on every page; nothing committed | `design-motion-perf-2026-12-03/` (`video-analysis.md`, `lighthouse.md`) |
| **Refresh (dependencies, plain wording, calmer design, skills in the repo)** | built 2026-12-25; first pass committed and live on the shared instance (port 8100) with migrations 0059 to 0063; second and third design passes (native scrolling, sky and peach glass, Pathya's own steam, plate and beads) on the private instance (port 8110), not committed; sixth and seventh pass 2026-12-26: home page in soft fruit colours behind glass, new colours on every page, other layouts wait for the owner; review of 2026-12-26: D1 to D6, S1 to S3 and S5 fixed on 8110, the rest open | `refresh-2026-12-25/plan.md`, `DESIGN.md`, `review-2026-12-26/` |
| **Treat day ("cheat day")** | built 2026-12-26, on 8100 since the same day: plan, Today, search, admin; **waits for a doctor or dietitian** to judge the 124 missing pairs | `treat-day-2026-12-26/` (`plan.md`) |
| **Bug check, glass heads and speed** | built 2026-12-26, on 8100 since the same day: bugs of the design review fixed, `Band` heads on the pages about one thing, phone scores 91 to 99 and desktop 100; the design review's open list stays open | `review-2026-12-26/design.md`, `design-motion-perf-2026-12-03/lighthouse.md` |
| **Ramadan pack (doctor-first notes, district times, sehri and iftar from the food rules, water by night)** | Answers given 2026-12-26; **steps 1 to 4 of 7 built** (3: ten menus for sehri, iftar and dinner chosen by the food rules, on the private instance, port 8110) (doctor-first notes, Ramadan free for all; 14 notes are drafts for the medical reviewer; official sehri and iftar times for 64 districts, still to be compared with the PDFs by a second person); other countries are built (fasting year, step C); step 4 (one water count from iftar to suhoor, suhoor and iftar in the meal log) is on 8110; next is step 5, the medical review, which needs a person; first fast expected 2027-02-09 | `ramadan-2026-12-26/` (`ramadan-questions.md`) |
| **Fasting all year (madhab, sunnah fasts, Hijri dates, times worldwide)** | Answers given 2026-12-26 (four Sunni schools, no Jafari); **steps A, B and C built** on the private instance (port 8110): any day of the year for 64 districts and 32,059 cities of the world (method by country, far north, nearest city), lunar months, 11 kinds of fast, the page `/fasting`, admin; notes of the schools stay hidden until a scholar has read them; step D is for people: a scholar and a doctor read the texts | `fasting-year-2026-12-26/` (`fasting-year-questions.md`) |
| U3 Admin v2 (all entities, audit, roles) | partly built (sidebar, data tables, food edit/delete, medicine photos); condition delete, brand add/delete open | |
| U4 More conditions + countries | planned | |
| U5 Mobile (Expo) | planned | |

Resume from the first row that is not done.

## Gate
Open: `aidlc-docs/platform-2026-11-15/requirement-verification-questions.md` (53 questions: platform 1–17, safety 18–23, profile + onboarding 24–30, Shell Console kit 31, family + history + exercise + photos 32–35, blog + charts + navigation + app 36–39, countries + corner cases 40–41, tracking + follow-ups + tiers + nutrition 42–46, taxonomy 47, recipes + media 48–49, reports + feedback 50–51, blood group + targets 52–53). Resume Requirements Analysis once every `[Answer]:` is filled.
Growth pass: all 25 answers = defaults (★), see `growth-2026-11-23/plan.md`.
