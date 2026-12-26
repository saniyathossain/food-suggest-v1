# Treat day: requirements (2026-12-26)

Owner's request: "arrekta option feature dao. cheat day plan." The choices are in `treat-day-questions.md` (all ★), the steps and what was built in `plan.md`.

## What a person gets
1. **One meal a week to look forward to.** They pick the day and the meal; the rest of the day stays as planned.
2. **A plate that suits them.** One favourite, what to put beside it, and a lighter home-made version. The same food rules decide as everywhere else.
3. **What was left out, and why.** "Mishti is left out because of diabetes", with a swap such as yogurt with fruit.
4. **A day that can move.** A wedding on Saturday? Move this week's day; next week is back to normal.
5. **No guilt.** No points, streaks, "earned it", calorie sums, or advice to eat less before or after.

## What exists, and what is missing
| Part | Today | Gap |
|---|---|---|
| Rules | the strictest rule over all conditions and allergies wins (`merged_verdicts`, `blocked`) | reused as it is |
| "Now and then" list | `diet_mode_treats`: 3 foods, Ramadan only, with `judged_as` and a swap | not tied to a day or a meal, and needs more foods |
| Ways of eating | one per profile (`profiles.mode`) | a treat day sits on top of any of them, so it is a setting of its own, not a mode |
| Missing rules | a food without a rule counts as fine | **not safe here**, see below |

## The gap that decides the design
Counted on the private database for 16 likely favourites and its 12 active conditions (kacchi, tehari and morog polao judged as biryani; payesh, sandesh,
jilapi and mishti doi judged as mishti): **124 of 192 pairs have no rule**.

| Condition | Usable | Avoid | No rule |
|---|---|---|---|
| Diabetes | 4 | 6 | 6 |
| Fatty liver | 4 | 6 | 6 |
| High blood pressure | 5 | 0 | 11 |
| High cholesterol | 3 | 0 | 13 |
| Gout | 6 | 0 | 10 |
| Acid reflux | 8 | 0 | 8 |
| Asthma | 2 | 0 | 14 |
| Insomnia | 5 | 0 | 11 |
| Migraine | 3 | 0 | 13 |
| Thyroid | 6 | 0 | 10 |
| PCOS (draft) | 9 | 0 | 7 |
| Anaemia (draft) | 1 | 0 | 15 |

- Ice cream, chocolate and cake have no diabetes rule, so the usual logic would call them fine. Here a favourite needs a rule for **every** condition of the person.
- With diabetes and high blood pressure together, none of the 16 passes. That person gets the lighter home-made dishes until a doctor fills the gaps.

## Rules that do not bend
- A doctor first for pregnancy, insulin and gliclazide.
- "Avoid" and allergies stay "avoid" on this day too. No verdict of an existing food rule changes.
- General guidance only: no doses, no advice to move or skip a medicine or a meal, no fasting to make up for it.
- Off until the person turns it on. Not offered under 18.
- New medical text and new rules start as drafts, hidden until a medical reviewer marks them.
- During Ramadan it rests; the "now and then" list is there already.

## Sources to check
Read as search summaries only; the pages themselves are **not opened yet**, and the reviewer confirms them.
- "Cheat meals" and disordered eating, about 2,700 Canadians aged 16 to 30 ([Ganson and others, 2022](https://pubmed.ncbi.nlm.nih.gov/35933394/)). It shows a link, not a cause.
- Dessert with or right after a meal, for people with diabetes ([CDC](https://www.cdc.gov/diabetes/healthy-eating/people-with-diabetes-dessert.html)).
- Do not skip or delay meals on insulin or gliclazide ([NHS](https://www.nhs.uk/conditions/low-blood-sugar-hypoglycaemia/)).

## Not in this pack
Calorie budgets, reminders, restaurant menus, sharing a treat day, a whole week's menu.
