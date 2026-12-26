# Ramadan pack: requirements (2026-12-26)

Owner's go-ahead: "হ্যাঁ, লিখুন" (write the plan). Nothing is built yet. Open choices: `ramadan-questions.md`. Steps: `plan.md`.

## Why now
- First fast expected **9 February 2027**, Eid 11 March, both subject to the moon
  ([Prothom Alo](https://en.prothomalo.com/bangladesh/134qyzz16q), [bdnews24](https://bdnews24.com/bangladesh/26kjmdwblh)). That is 45 days from today.
- The IDF-DAR 2021 guideline asks people with diabetes to see their doctor 6 to 8 weeks before the fast, which is
  **15 to 29 December**. The "see your doctor first" part therefore ships before everything else. (The 6 to 8 weeks come from a
  search summary of the guideline; the reviewer confirms it in the guideline itself.)

## What exists, and what is missing
| Part | Today | Gap |
|---|---|---|
| Mode | `ramadan` in `diet_modes`: 3 meals, 5 tips | no clock times: "Before Fajr", "At Maghrib" (`time_hint` is null) |
| Food in the fasting day | one fixed sentence per meal, the same for everybody | choosing Ramadan **hides the checked meal cards** (`Plan.tsx`, `ownMeals`), so the food rules never reach sehri or iftar |
| Conditions | a note for 6 of the 12 active on 8110 | none for high blood pressure, high cholesterol, gout, acid reflux, PCOS, anaemia. A missing note shows nothing, which reads as "fine" |
| Pregnancy, breastfeeding, age, medicines | known on the profile | not used by the mode |
| Free plan | `diet_modes` = 0 | saving Ramadan on a free account falls back to everyday |
| Water | 8 glasses, kept per calendar day on the device | the count **resets at midnight**, in the middle of the drinking hours |
| Meal log | breakfast, lunch, snack, dinner (SQL CHECK) | no sehri or iftar |
| Source link | `daralliance.org` (key `idf-dar-2021`) | the host did not answer on 2026-12-26, so the link is dead; the IDF page works |

## What a person gets
1. **A warning in time.** Before Ramadan, anyone whose profile says "doctor first" sees one calm card: talk to your doctor now, take this list along.
2. **Real times.** Pick a district once; today's sehri end and iftar, the time left until the next one, and the whole month.
3. **Food for tonight.** Sehri, iftar and dinner chosen by the same rules as every other meal: nothing marked "avoid" for any of the
   person's conditions or allergies, and "go easy" foods only when a meal has nothing else.
4. **Water from iftar to sehri.** One count for one night.
5. **Free for everyone.** Recommended; see question 1.

## Rules that do not bend
- General guidance only. No doses, and no advice to move, split or skip a medicine: "ask your doctor or pharmacist when to take it".
- The app never says a person may or may not fast. It says who should ask a doctor first, and why.
- No home-made risk score. IDF-DAR has one for clinicians; we link to the guideline.
- New medical text starts as a draft and is hidden until a medical reviewer marks it reviewed. Until then a condition without a
  reviewed note shows a neutral line: "Ask your doctor before fasting."
- No verdict of an existing food rule changes.
- Times come from the Islamic Foundation's table, never from our own sum, and the page names that source.
  (Changed 2026-12-26 by `fasting-year-2026-12-26/`: a day without an official table shows a calculated time that says so. Ramadan keeps the table.)
- District is chosen by hand. No GPS.

## Times: what was checked
- The Foundation has a **corrected** notice for 1448 (2027),
  [সংশোধিত সাহরী ইফতারের সময়সূচী](https://islamicfoundation.gov.bd/pages/notices/%E0%A6%B8%E0%A6%82%E0%A6%B6%E0%A7%8B%E0%A6%A7%E0%A6%BF%E0%A6%A4-%E0%A6%B8%E0%A6%BE%E0%A6%B9%E0%A6%B0%E0%A7%80-%E0%A6%87%E0%A6%AB%E0%A6%A4%E0%A6%BE%E0%A6%B0%E0%A7%87%E0%A6%B0-%E0%A6%B8%E0%A6%AE%E0%A7%9F%E0%A6%B8%E0%A7%82%E0%A6%9A%E0%A7%80-%E0%A7%A7%E0%A7%AA%E0%A7%AA%E0%A7%AE-%E0%A7%A8%E0%A7%A6%E0%A7%A8%E0%A7%AD-1da3mt-6b23bdbac2c49cb361652423),
  with 8 PDFs (probably one per division). News from 15 to 17 December may predate the correction. The PDFs are **not opened yet**.
- Dhaka, from the news: 9 Feb sehri ends 5:18, iftar 17:52; 10 Mar 4:57 and 18:07.
- Our own calculation for Dhaka (sun 18° below the horizon; plain sunset): 5:18 and 17:49 on 9 Feb, 4:57 and 18:05 on 10 Mar. Sehri matches; iftar
  comes out **2 to 3 minutes early**, which would break a fast too soon. So: the official table for display, the calculation only to catch typing errors.

## Not in this pack
Reminders and push messages, a prayer-time app, Eid menus, other countries, zakat or religious rulings, AI chat.
