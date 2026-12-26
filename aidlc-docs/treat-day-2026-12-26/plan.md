# Treat day: plan (2026-12-26)

Depth: feature. Status: **steps 1 to 4 built**, on 8100 since 2026-12-26, with the answers in `treat-day-questions.md`; step 5 is for people.
The Ramadan pack has fixed dates (medical review by 31 January); if the two collide, this one waits.

## Step 1: data and rules
- Migration 0081: `treat_dishes(food_id, judged_as, is_main, allergens, beside_recipe_id, swap_recipe_id, sort, active)`; `treat_ask_first(basis, key)`, the
  reasons to ask a doctor; on `profiles`: `treat_weekday` (null = off), `treat_meal`, `treat_food_id`, `treat_asked`, and `treat_moved_from` with
  `treat_moved_to`. Only the next day can be moved, so two columns do and no table of moves is needed. Migration 0082 fills the lists (16 favourites).
- `allergens` stands on the favourite because the catalogue has no allergen rows for several of them (jilapi, mishti, kacchi, fuchka, fried snacks).
- `services/treat_day.rs`: takes `Verdicts` from `fast_menu.rs`. A favourite passes only if every condition has a rule for it (or for `judged_as`) and
  none says avoid, and no allergen is in it. Otherwise it goes to "left out" with its reason, or to "not checked yet".
- Lighter dishes come from the recipes we have (red rice polao, shorshe ilish bhapa, doi with fruit, fruit chaat and others).
- Tests: every pair of conditions gets at least one dish; no dish without a rule slips through; an allergy always wins; under 18 gets nothing.

- A "yes, I asked my doctor" is kept only where there was a reason to ask, and is asked again after a change in pregnancy or a new medicine.
- `food menu:check` also proves that every pair of conditions and every allergy still finds a lighter dish.

## Step 2: API
- `PersonalPlanDto.treat`: next day, meal, plate, lighter version, left out, not checked. `PUT /me/profiles/{id}/treat-day`, `POST …/treat-day/move`.
- `openapi.yaml`, `make types`. Paid or free is a `FeatureKey` with a row per tier, so question 6 can change later without code.

## Step 3: pages
- Plan page: a switch, the day (dropdown, seven options) and the meal (chips). Below it the plate as a glass `Band`, then swaps and what was left out.
- Home: on the day itself the meal tile shows the plate; before it, one quiet line "Friday lunch: kacchi". My meals logs it like any meal.
- Bangla and English, light and dark, 375, 768 and 1440. Speed stays where it is now (phone 91 to 99).

## Step 4: admin
- List of favourites (add, order, switch off) and the table of missing rules, so a reviewer sees which pair to judge next.

## Known limits
- Medicines can only be entered on a paid plan, so the app cannot know that somebody on the free plan takes insulin or gliclazide. The card that turns
  the treat day on therefore tells everybody to ask a doctor first in that case.
- A voluntary fast (Monday, Thursday and others) on the treat day is not noticed; only Ramadan is.
- `morog-polao` has no picture yet.

## Step 5: people
- A doctor or dietitian judges the 124 missing pairs and reads the "ask your doctor" text. Until then the app stays on the safe side.
