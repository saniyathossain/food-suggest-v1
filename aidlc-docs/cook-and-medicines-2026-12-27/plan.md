# Cook mode with timers, and a page for medicines: plan (2026-12-27)

Depth: feature (one-page inception, then construction). Asked for by the owner on 2026-12-27: "cooking timer too, recipe cook, and other
features; the medicine page is completely hidden, make it a page of its own and design it feature by feature; web, API and phone".

## Cook mode
- `/recipe/{slug}/cook` on the website, a page over the recipe in the app: one step at a time in large type, what goes in one tap away, and the
  screen kept awake where the browser can.
- **The time comes from the recipe.** The server reads it out of each step ("simmer for 20 minutes") and sends it as `timers` beside `steps`; nothing
  is guessed, and a step without a time has no timer. A range (30-40 minutes) rings at its lower end and says how much longer it may take.
- **Several timers at once**, named by dish and step. The moment a timer ends is kept on the device, so a reload or another page does not lose it. On
  the website a timer shows in the island under the top bar on every page; in the app as a glass strip over the tab bar.
- A timer can be paused, given one more minute, or put away. At its end: a sound, a shake where the device can, and in the app a notification that
  says "Your timer is done" with the number of the step, or the length of one's own timer. It never names the dish.
- A browser may silence a page that is not in front, so the page says: keep it open. The app rings when it is closed too.
- **For how many**: `GET /api/v1/recipes/{slug}?servings=6` gives the amounts for six. Times stay the recipe's, and the page says that a fuller pot may
  need longer.

## Medicines
A place in the top bar, in More, in the search and on Today, with three parts, each its own design:
1. **Mine** (signed in, tier `medicines`): the day as four times, each with its medicines and how they stand to food; what to watch among them; add,
   stop, remove. `GET /api/v1/me/profiles/{id}/medicines`.
2. **Check together** (everybody): pick up to ten medicines and see what is recorded between them and with food. `GET
   /api/v1/library/medicines/check?with=`. The same facts are already public on each medicine's page.
3. **Library** (everybody): by name, group and how it stands to food.
General information with its sources, never a dose, never "stop"; "nothing recorded" is not "safe", and the page says so.

## Not in this step (questions in `cook-and-medicines-questions.md`)
Reminders to take a medicine, ticking off what was taken, a cooked dish straight into the meal log.

## Built and checked (2026-12-27)
On the private instance (port 8110, database `food_growth`) and in the phone app on a simulator. On 8100 since 2026-12-27 17:29. Not committed. No migration.

- **Server**: `timers` beside `steps`, `?servings=1..20`, `/library/medicines` with search, group, food and sort, `/library/medicines/check`,
  the day of a member's medicines, stopping and starting one again. All Rust tests pass; `api-docs/openapi.yaml` has the new addresses.
- **Website**: `/recipe/{slug}/cook`, the timer in the island, `/medicines` with its three parts, a page for each medicine, the pane on Today. Types and
  `npm run check` clean. Looked at 390, 768 and 1440, light and dark, Bangla and English. Lighthouse: 97 to 99 on a phone, 100 on a desktop.
- **App**: cook mode, the strip over the tab bar, the medicines page, adding, stopping and removing one, the pane on Today. 308 tests, the analyzer and
  the source rules pass. Looked at on an iPhone 17e simulator, light and dark, at the usual and at a very large text size; the
  medicines page and the timer strip also in the Android look. A timer of one minute rang from the home screen with its notification.
- Mended on the way: a long medicine name broke in the middle in very large text; two timers of one's own could not be told apart in a notification;
  medicines already kept were offered again.

Not proved: a real phone (sound, shaking, a ring while the phone sleeps), and a real Android, which has never been compiled.
