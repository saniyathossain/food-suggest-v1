# Ramadan pack: plan (2026-12-26)

Depth: feature. Status: every ★ accepted 2026-12-26. **Steps 1 and 2 built** (test instance only, not on 8100; step 2 not committed). Next: step 3.
Each step can go live alone, so a late step never holds back an earlier one.

## Steps and latest dates
| # | Step | Ready by | Waits for |
|---|---|---|---|
| 1 | Doctor first, and free for all | 29 Dec | Q1 |
| 2 | District times | 10 Jan | permission to download the 8 official PDFs |
| 3 | Sehri, iftar and dinner from the food rules | 20 Jan as a draft | Q4, Q5 |
| 4 | Water for one night; sehri and iftar in the meal log | 25 Jan | step 2 |
| 5 | Medical review | 31 Jan | Q2, a person |
| 6 | Trial with 10 to 20 people, fixes only | 1 to 6 Feb | Q3, a server |
| 7 | Moon night: confirm the first day | 8 Feb evening | an admin |

If time runs short, cut in this order: meal log (4), month table (2), the "now and then" list (3). Never cut 1 or 5.

## Step 1: doctor first, and free (built 2026-12-26)
Built as below, with these additions: a note shows only while `active`, so drafts stay hidden until a medical reviewer marks them in Admin, Review and
coverage, Notes about fasting (`GET /admin/mode-notes`, `POST /admin/mode-notes/{kind}/{id}/review`); the neutral line is data (`diet_modes.unsure_note`);
`fast_seasons` came forward from step 2 because the card needs the first day; the card starts 60 days before the fast and can be put away by someone who
will not fast. Safety notes look at every condition and medicine, also those the free tier leaves out of the plan. Migrations 0067 and 0068.

- `services/personal.rs`: the `DietModes` gate skips modes of kind `religious_fast`; 16:8 stays gated. Tier labels in `lang/en.ts` + `bn.ts` and the pricing FAQ follow.
- Table `diet_mode_cautions(mode_id, basis, key, stance, reason jsonb, source_id, reviewed_on)`; enum `CautionBasis` = `pregnancy | age_group | generic`.
  Drafts: pregnant, breastfeeding, under 18, older people, insulin, gliclazide, empagliflozin.
- Notes for the 6 missing conditions as drafts in `diet_mode_conditions`, which gains `reviewed_on`. The 6 notes already live stay visible and go to the reviewer too.
- API: `DietModeDto.conditions` returns every condition in the plan; one without a reviewed note gets the neutral line.
- One card on the Plan and home pages from now until the fast begins, only for "doctor first" profiles. "Take this list along" prints conditions and medicines, no advice.
- Replace the dead `daralliance.org` link with the IDF page.

## Step 2: times (built 2026-12-26)
Built as below. The table comes from the 8 division PDFs of the Islamic Foundation notice: 64 districts, 30 days, 1920 rows, all within 6 minutes of the sun.
- Differences from the text below: the season is changed at `PATCH /admin/fasting/seasons/{id}` (at most 3 days from the saved day); `districts` also
  holds latitude and longitude for the check; `GET /fasting` returns every sehri and iftar still ahead, so a page left open needs no refetch.
- A mode's meals get their time only from the day before the first fast, because a slot's time is read as today's. During a fast the home page counts to
  sehri or iftar; without a district it asks for one and shows no meal time.
- Moving the first day leaves a day without times at the end or the start; Admin names it and people see a dash.
- Migrations 0069 (tables) and 0070 (`seeders/fast_times.sql`).
- **Open:** a second person compares 5 districts on 3 dates with the PDFs; reuse terms of the table are not stated, so ask the Foundation before a public
  launch; guests have no plan page, so the district is kept only for people with an account.

- `districts(code, country_code, division, name jsonb, sort)`: 64 rows.
- `fast_seasons` and `SeasonStatus`: done in step 1.
- `fast_times(district_code, day, sehri_ends, fajr, iftar)`, key (`district_code`, `day`). Keyed by **calendar date**, not fast number, so moving the
  first day after the moon changes one row. A date the table lacks shows "see your local mosque", never a guess.
- `profiles.district` (nullable); guests keep it in `lib/prefs.ts`.
- `GET /api/v1/districts`; `GET /api/v1/fasting?district=` (season, day number, today, next event as `+06:00` time, the month). `ModeSlotDto.time` is filled when a district is known.
- Admin: `POST /admin/fasting/times/import` (CSV, dry run first, like the rules import) and `PATCH /admin/fasting/season`; both in the audit log.
- Import refuses a table unless every district has every day, sehri < fajr < iftar, and each time is within 6 minutes of the calculated one.
  Two people compare 5 districts on 3 dates with the PDF by eye.
- UI: district is a searchable dropdown (64 options); next event and time left in the day header; month table on the Plan page, printable.

## Step 3: food
Built 2026-12-26, with these changes to the list below:
- The tables are `diet_mode_dishes` (meal, menu, **part**, food or recipe, order) and `diet_mode_treats`. Each part of a meal holds a few dishes in order
  of preference; a person gets the first that suits every condition and allergy they have, also the conditions their tier leaves out of the plan.
  Up to two others are named as swaps, and the usual dish that was left out is named with its reason.
- `recipe_foods.seasoning` marks salt and green chilli. "Go easy" on a pinch is a tip on the dish ("go light on salt"), not a reason to drop it;
  "avoid" and an allergy always drop it.
- A meal is a set of dishes, not one, so the everyday `PlanService::meal` was left as it is. Both read the same merged rules (`merged_verdicts`, `blocked`).
  The menu is `PlanDto.menu` (`services/fast_menu.rs`), not fields on `ModeSlotDto`.
- `food menu:check` and Admin prove that every part of every menu has a dish for a person with **every** condition and **every** allergy. Fewer
  conditions only allow more, so this covers every combination.
- 8 recipes added, each with the photo of its main ingredient; their own photos are still to come.
- Admin, Ways of eating: menus can be added to, reordered and thinned out. The "now and then" list changes only by migration for now.
- Checked on an empty database too: `migrate` and `seed --force` give the same 263 dishes. Noticed there: `serve` does not seed a new database by itself,
  because migrations already add 15 conditions and the seeder takes that for a filled one. Use `food seed --force` once on a new server, or fix it before launch.
- People read "suhoor" / "সুহুর" everywhere (migration 0076, 2026-12-26). `sehri` stays only as the code name of the meal in the DB and API.
  The times CSV column is `suhoor_ends`; the old name `sehri_ends` still loads.
- The 10 menus wait for the medical reviewer (step 5). `jilapi`, `jhalmuri`, `chanachur` and watermelon have no diabetes rule in the catalogue: jilapi is
  judged as `mishti`, the others are not used.

- `mode_slot_dishes(slot_id, set_no 1..10, food_id | recipe_id, sort)`. Fast number decides the set: `(number - 1) % 10 + 1`.
- `PlanService::meal` splits so a mode's meals and the everyday meals pass the **same** filter (allergies, avoid, go easy). `ModeSlotDto` gains `items`, image and `pair_notes`; `Plan.tsx` shows them as the usual meal cards.
- Needs new content: only 4 snack and 6 drink recipes exist. Add about 8: chola without deep frying, doi-chira, fruit chaat, dal soup, egg and vegetable sehri, oats sehri, sugar-free lebu pani, light khichuri.
- `fried-snacks`, `jilapi`, `rooh-afza` and sweet sherbet appear only under "now and then", each with a swap.

## Step 4: water and meal log (built 2026-12-26)
Built as below, on the private instance (port 8110). What differs or was added:
- The server names the moment a night's count ends, for every day of the fast: `FastDayDto.water_ends` (end of suhoor; noon where that time is not known;
  without a place noon has no offset and means the device's own clock). `lib/glasses.ts` keeps the count with that moment, so it also holds offline and
  on a page left open. The day before the first fast runs on until its suhoor ends; after the last suhoor a day ends at midnight again.
- "District" is any place of the world by now, and its own clock counts, not the device's.
- The caution about kidney and heart disease stands beside the goal all year, for everybody, not only in Ramadan.
- My meals: on a day of the fast suhoor, iftar and dinner, with the other three one press away for someone who does not fast that day; on any other
  day the usual four, with suhoor and iftar one press away (voluntary fasts). A meal that has something logged always shows.
- Migration 0080. `PersonalPlanDto` carries `place`, `time_method` and `night`.
- Not built: the count of water for the night before a voluntary fast (it still ends at midnight). Water is on the device only, as before.

- While Ramadan mode is on and a district is known, the water day turns over at the end of sehri, not at midnight. Without a district it turns over at noon.
- Goal stays 8 for now. WHO's regional page says at least 10 glasses; the reviewer decides. Beside it: "Kidney or heart disease? Follow your doctor's limit."
- `meal_logs.meal` CHECK and its enum gain `sehri` and `iftar`.

## Step 5: for the reviewer
Conditions (12), cautions (7), the live tip on breaking the fast (under 70 or over 300 mg/dL; **I could not confirm these two numbers in the guideline text**),
the water goal, the 10 menus, and "6 to 8 weeks before". Reviewed in the admin screen by a named account, never from code.

## Tests
- Rust: free account keeps Ramadan and still loses 16:8; every active condition and pair on all 10 sets gives no "avoid" or allergen food; no meal is empty;
  first day moved by one; a missing date; 23:59, 00:00 and sehri end; import refuses each kind of bad table.
- Browser on 8110: 375, 768, 1440; light and dark; bn and en; a device set to another time zone still shows Dhaka time.
- `make check`, `npm run check`, `make types`, `api-docs/openapi.yaml`. Migrations start at 0067.

## Risks
| Risk | Answer |
|---|---|
| A wrong time breaks somebody's fast | official table only, calculated cross-check, two-person check, source and district always on screen |
| The Foundation corrects its table again | re-import with dry run; the page shows the table's date |
| Reuse terms of the table are unknown | name the source, link to the notice, ask the Foundation if the app goes public |
| No reviewer by 31 Jan | steps 1, 2 and 4 still ship; unreviewed text stays hidden behind the neutral line |
| No server | people cannot use it; the pack stays a local demo |

## Done means
A free account in Sylhet with diabetes and high blood pressure opens the app on 9 February and sees Sylhet's times, a sehri and an iftar that
break none of its rules, one water count for the night, and "ask your doctor" where a doctor is needed.
