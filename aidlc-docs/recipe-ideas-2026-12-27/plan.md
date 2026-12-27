# Recipe by mood: plan (2026-12-27)

Depth: feature (one-page inception, then construction). Asked for by the owner on 2026-12-27: "automatic recipe generator o banaba, mood wise, all
dynamic".

## What a person does
Says how they feel (tired, in a hurry, a hot day, very hungry, something to celebrate…) and gets a whole dish: a name, amounts, steps with timers,
calories, and why it was picked. "Another one" makes the next. It can be told the meal, the time there is, for how many, the conditions, what must
not be in it, and what is at home. The dish can be cooked in cook mode or opened in the recipe maker and changed.

## How it is made
- **Patterns, not a language model.** A pattern is a way of cooking everybody here knows (a fish curry with a vegetable, a bhorta, a soft khichuri).
  It has parts ("a fish", "a vegetable") with the foods that may stand there, and steps written for all of them. The server picks the pattern and the
  foods. So every dish can really be cooked, every step was written by a person, it costs nothing, works at once and sends nothing out.
- **All of it is data**: moods and patterns are rows, switched on and off by the admin; foods, verdicts, seasons and prices are the catalogue's.
  A new pattern or mood needs no new version of the website or the app.
- **The pick**: a food marked "avoid" for a chosen condition, or with a named allergen, is never used. Then counted: how well the pattern goes with
  the mood, what is in season, what is at home, what is advised for the conditions, price. A seed decides among the good ones, so the same seed gives
  the same dish.
- `GET /api/v1/kitchen/moods`, `POST /api/v1/kitchen/idea`. What was asked goes in the body, never in an address, for it can tell an illness; the
  server keeps nothing of it.

## Rules
- A mood is about how one wants to eat. The page never says that a dish heals a mood or an illness.
- Meat, fish, egg and beans are always cooked through, and the step says how one sees it.
- The page says that the dish was put together by rules, and names foods without advice yet.
- Calories come from the same sum as the recipe maker. Dry dal and rice are counted by what they become in the pot (energy of dry against boiled).

## Not in this step (`recipe-ideas-questions.md`)
A language model, keeping ideas in the account, a whole week at once.

## Built and checked (2026-12-27)
On the private instance (port 8110, migrations 0089 and 0090) and in the phone app on a simulator. On 8100 since 2026-12-27 17:29. Not committed.

- 10 moods and "surprise me", 22 ways of cooking, 98 foods. Moods and ways are switched on and off under Admin, Recipes.
- Website `/recipes/idea` looked at 375, 768 and 1440, light and dark, Bangla and English; app on an iPhone 17e, light and dark; every page also
  tested at 320 wide with letters twice as large.
- Mended on the way: ginger and garlic are one food in the table and were listed twice, which broke the recipe maker in the app; the pills moved the
  page while the letters loaded on a tablet; on a phone the dish came below the fold and nobody was told.
- Lighthouse: 95 on a phone, 100 on a desktop. Server 510 tests, app 322 tests.
- Nobody has cooked these dishes yet: the ways of cooking are well known, but a person should try them and read the steps in Bangla.
