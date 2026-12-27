# Recipe maker, outage screen, search and icons: plan (2026-12-27)

Depth: feature (one-page inception, then construction). Asked for by the owner on 2026-12-27.

## Recipe maker
A person puts a dish together from the foods of the catalogue and sees what it comes to: calories of the pot and of one serving, protein,
carbohydrate and fat, one serving against a day's limits, and how the dish sits with each condition.

- **The sum is made by the server**: `POST /api/v1/recipes/figures` (public). Website and app send the ingredients and draw the answer, so both say
  the same. The server keeps nothing of it.
- **The dish stays on the device** (website: this browser; app: this phone). No account is needed. Saving to the account waits for the questions
  in `recipe-maker-questions.md`.
- **Form of the food**: many foods have figures for one form only (boiled dal, not dry). The form is always named beside the weight, and can be
  changed where the food has several. The page never guesses a figure: an ingredient without one is named, and the sum says it is too low by it.
- **Weights are in grams.** Oil can also be added by the spoon (one teaspoon 5 g, one tablespoon 14 g). Cups and pieces need a weight per food, which
  nobody has checked yet.
- Limits: 40 ingredients, 5,000 g each, 30 servings.

## Outage screen
A large round counter that runs down to the next check, on the website and in the app, in the manner of Shell Console. The app shows it only where it
has nothing kept to show; a page that was opened before stays readable, as now.

## Search in the app
A panel over the page one is on, as Spotlight on a Mac: the field on top, what is found grows under it. What the phone holds (pages, conditions,
recipes, foods seen) shows at the first letter; the server's answer joins it. What is typed is not kept.

## Icons and chips
One sign for one thing in both apps. Foods had the sign of the search, nutrition a sign that reads as a table with a roof, sections in the app none.

## Pictures in the app
The app keeps the pictures it has shown (60 MB at most, `lib/infra/pictures.dart`): each is fetched once, in a width the server has, and is there
without a connection. They go when somebody signs out, for they tell what was looked at.

## Built and checked (2026-12-27)
Everything above, website and app. Server, website and app checks pass; `test/app/same_journey_test.dart` holds iPhone and Android to the same
words and keys. Seen on the simulator: light, dark, large text, the Android look, no server. Lighthouse on the private instance (https 8446): phone
96 to 99, desktop 100; accessibility, best practices and SEO 100. Not done: compiling for Android, a real phone, the store files (step 7).
