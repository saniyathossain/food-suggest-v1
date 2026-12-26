# Ramadan pack: plan (2026-12-26)

Depth: feature. Status: every ★ accepted 2026-12-26. **Step 1 built** (test instance only, not committed, not on 8100); step 2 waits for permission to download the PDFs.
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

## Step 2: times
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
- `mode_slot_dishes(slot_id, set_no 1..10, food_id | recipe_id, sort)`. Fast number decides the set: `(number - 1) % 10 + 1`.
- `PlanService::meal` splits so a mode's meals and the everyday meals pass the **same** filter (allergies, avoid, go easy). `ModeSlotDto` gains `items`, image and `pair_notes`; `Plan.tsx` shows them as the usual meal cards.
- Needs new content: only 4 snack and 6 drink recipes exist. Add about 8: chola without deep frying, doi-chira, fruit chaat, dal soup, egg and vegetable sehri, oats sehri, sugar-free lebu pani, light khichuri.
- `fried-snacks`, `jilapi`, `rooh-afza` and sweet sherbet appear only under "now and then", each with a swap.

## Step 4: water and meal log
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
