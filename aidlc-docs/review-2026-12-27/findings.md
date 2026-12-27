# Memory, waiting, stale data and security: review of 2026-12-27

Scope: the server, the website and the phone app. Attacked only the private copy (http://localhost:8110, DB `food_growth`) with throwaway
accounts, all removed. Everything below is on 8100 since 2026-12-27 (migration 0084 with it) and is not committed.

Way back: image `food-suggest:before-review-fixes-2026-12-27` and `~/backups/food-before-2026-12-27-review-fixes.dump`. The old image runs
on the new database as well: 0084 only adds tables and columns.

## Found and fixed

| # | Weight | What happened | Now |
|---|---|---|---|
| R1 | High | Phone app: after sign-out, or when the next person signed in while the server failed, the last person's plan could still show. The same for text of the other language. | `state/shelf.dart` drops everything when the session or the language changes. Proved by a test that failed before. |
| R2 | High | Server: anybody could fill the memory. 95 bodies of 6.8 MB without signing in: 510 MB of the 512 MB the container has. | A JSON body may be 256 KB; 7 MB only on the admin import, after the admin check. The same attack: refused with 413, no rise. |
| R3 | High | Server: a connection that sent nothing, half a head or half a body was held for more than 100 s, without a limit on their number. | Head 65 s, body 15 s (import 120 s), at most 4096 connections (`bootstrap/listen.rs`). |
| R4 | Medium | Website: an answer on its way during a sign-out or a save was put into the emptied cache, and a second tab went on showing the person who had signed out. | `lib/api.ts` keeps no answer asked for before the cache was emptied; `lib/auth.ts` follows the other tabs. |
| R5 | Medium | Server: every request parsed the whole catalogue again (about 2 ms of CPU). | One shared copy in memory (`support/cache/held.rs`), thrown away on every admin change. |
| R6 | Medium | Server: memory taken by a burst of passwords was never given back (150 MB at rest). | Two password checks at a time; the allocator returns big pieces (`Dockerfile`). At rest 20 to 27 MB. |
| R7 | Medium | Website: kept answers never got old and were never thrown away; a call had no time limit, so a silent server left an endless loading shape. | Five minutes, 120 answers at most, asked again when the tab comes back; 30 s limit, then "Could not load". |
| R8 | Medium | Server: the text cleaner was skipped when the content type was written in capitals or as `+json`. The website escapes text, so nothing ran. | Every spelling of JSON is cleaned. |
| R9 | Medium | Server: no limit on new accounts (80 in a second) or on reset mails for one mailbox. | 40 accounts per address and 3 mails per mailbox in 15 minutes. |
| R10 | Low | Server: two profiles on a plan for one, when many requests came at once; a double sign-up answered 500. | Counted under a lock; the loser gets a plain refusal. |
| R11 | Low | Phone app: a call that waited too long was given up but its connection stayed open. | It is ended. Connect 10 s, 6 connections per host, 48 MB of pictures, 20 MB of copies. |
| R12 | Low | Website: 16 failed saves in the admin showed a green tick; an older answer could replace a newer one in four admin lists. | Shown as failures; only the newest answer lands. |
| R13 | Low | Website: a page that could not load claimed "0 of 0". The swaps pane on Home loaded for ever. | A dash; the reason in words. |
| R14 | Low | Server: 31 February was taken as a date; personal answers without a body had no `Cache-Control`; a giant page number crashed an admin list (S6 of 2026-12-26). | Refused; `private, no-store`; capped. |

## Measured

Server: 8 connections, 600 requests per address, one CPU.

| | Before | After |
|---|---|---|
| A food page, requests a second | 503 | 9546 |
| CPU for one food page | 1.97 ms | 0.08 ms |
| List of all foods, requests a second | 421 | 1635 |
| Memory at rest after the attacks | 147 MB (new code without the allocator setting) | 22 to 27 MB |

- Website: 80 changes of page. Elements and listeners the same before and after; memory 10.9 to 11.4 MB. 220 addresses: +0.3 MB.
- Phone app (debug build in the Simulator): 0 % CPU in the background, about 1 % at rest. 233 MB after one walk through the tabs, 239 MB
  after the second. A debug build is much heavier than the production one, which has not been measured.

## Tried and held

One account on another's profile: 20 kinds of request, all refused, nothing changed. Foreign origins get no CORS header. Food pages answered
in 1 ms during 80 sign-ins at once.

## Open

- **`TRUSTED_PROXIES` must be 1 where nginx stands in front.** It is 0 in the settings in use, so all visitors over https would share one address
  and one count: 40 new accounts in 15 minutes for everybody together. Set it before the site opens to the public.
- The production app has not run on a real iPhone, and Android has not been built.
- Payment callbacks (no gateway is active) and known holes in Rust packages were not checked.
