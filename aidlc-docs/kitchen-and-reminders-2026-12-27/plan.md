# Dishes in the account, dishes as meals, reminders (2026-12-27)

What the answers "all ★" to three question files ask for (cook and medicines, recipe by mood, recipe maker).

## What is built
1. **Weights of our 56 recipes.** Every ingredient line gets `counts`: the food, the form its figures are for, and grams of that form. The recipe
   page shows energy, protein, carbohydrate and fat of one serving, as "about". Salt to taste is not counted and the page says so. A recipe with a
   line that cannot be weighed (breast milk "as needed") shows no figures.
2. **A dish as a meal.** `meal_dishes`: one row per dish eaten, with its parts as they were that day and how many servings. One row in the day, not
   twelve; its figures count in the day, the range, the week and the export. From cook mode, the recipe page, a dish by mood and the maker. Tier: meal log.
3. **Dishes in the account.** `dishes`, by the client's own key, so that one sent twice is one dish. New tier feature `dishes`: free 5, paid no
   limit. Signed in, a new dish is kept in the account; those on the device can be taken along with one key. Signed out, all stays as it was.
4. **Spoons, cups and pieces.** `food_measures`: drafts, shown to nobody until a medical reviewer or an admin marks one checked in the admin.
   Oil and ghee by the spoon stay as they are.
5. **Medicine reminders** (app only): times of the day that the person sets, kept in the phone's vault. The notification says "A reminder you set",
   never a name. Not tied to a medicine in the list, no "taken" tick.
6. **Exact timers on Android**: `SCHEDULE_EXACT_ALARM`, asked for in words of our own when the first timer starts, once. Without it a timer still
   rings, maybe late.
7. **Two lists on paper**: for a cook (22 ways of cooking, 98 amounts) and for a dietitian (156 measures, the weights of 56 recipes).

## Already so
"Check together" is free for everybody. An idea is kept through the recipe maker. No public sharing of dishes. No ticking of medicines.

## Later, not now
A whole week by mood. History of taken medicines.

## Built and checked (2026-12-27)
On the private instance (port 8110, migrations 0091 to 0093) and in the phone app on a simulator. Not on 8100, not committed.

- Server: all tests pass. By hand, as three accounts: a dish sent twice is one dish; the sixth dish on the free tier answers 402, also when twenty
  are sent at once; nobody reads, changes or deletes a dish or a meal of somebody else; a draft measure is shown to nobody.
- Website at 375, 768 and 1440, light and dark, Bangla and English: recipe, list, maker, the "add to my meals" sheet, a day with a dish, cook mode,
  dish by mood, the measures in the admin. No page is wider than its screen. Lighthouse on a phone: 98 to 99, the other three 100.
- App: new pages also at 320 wide with letters twice as large.
- Mended on the way: "g" in Bangla text is "গ্রাম" now; protein, carbohydrate and fat had other colours in the app than on the website; the daily
  reminders stood under a long list of findings, where nobody would look.

Not proved: exact alarms, for the app has never been compiled for Android. The weights are estimates until a dietitian has read them
(`../recipe-maker-2026-12-27/for-a-dietitian.md`), and nobody has cooked the dishes by mood (`../recipe-ideas-2026-12-27/for-a-cook.md`).
