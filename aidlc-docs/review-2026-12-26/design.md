# Design review, 2026-12-26

The review itself changed no app code. **D1 to D6 were fixed the same day** on the private copy (port 8110), see [Fixed](#fixed). Pages were looked at in light and dark, Bangla and English, from 375 to 1440 px, as a visitor, a member and an admin (private copy, http://localhost:8110).
Method: dual-agent (A: design review, B: detector and browser measurements), then the main claims checked again by hand. Security is in [security.md](security.md).

## Verdict

The home page could only be Pathya: a food of the day under clear glass, a water tile that fills, notes that grow out of the fruit. One click deeper it turns into an ordinary beige health dashboard. The pictures also disagree with the words: ruti, oats and dal are shown as a fruit bowl; the diabetes page opens on quinoa and avocado.

## Design health: 22/40 (acceptable, needs work)

| # | Heuristic | Score |
|---|---|---|
| 1 | Visibility of status | 3 |
| 2 | Match with the real world | 2 |
| 3 | Control and freedom | 2 |
| 4 | Consistency | 2 |
| 5 | Error prevention | 2 |
| 6 | Recognition over recall | 2 |
| 7 | Flexibility | 3 |
| 8 | Calm, only what is needed | 2 |
| 9 | Error recovery | 2 |
| 10 | Help | 2 |

## What works

1. The fruit tiles hold food, plate and words together in light and dark and at every width.
2. Each verdict has a plain reason and a source, and the plan says when two conditions disagree.
3. Bangla has its own face, height and digits. It reads as designed, not translated.
4. No page overflowed except one food page on tablets. No console errors in 272 page loads.

## Fix first (P1)

| ID | Where | What is wrong | Fix | Command |
|---|---|---|---|---|
| D1 | Plan, diabetes + high blood pressure | Suggested meals include chanachur (snack) and milk tea with sugar (breakfast), while the same page says to skip salty packets. Checked in the API answer. Needs a health reviewer's eye too. | Fill plates from "eat more" and "fine" only; keep "go easy" foods apart | harden |
| D2 | Condition pages, 1440 | The active "Conditions" tab is white on white (1.0:1), and near-black on black in dark | Measure again when the lazy menu arrives (`kit/liquid.tsx`) | polish |
| D3 | Search, visitor | "diabetes" gives only "More results with a higher plan", though the box promises conditions and the pages are public | Always show conditions and recipes; put the upgrade line under the results | clarify |
| D4 | Foods, phone | Corrected after reading the code: cards already came 24 at a time, but the next ones loaded without end, so scrolling down made the page about 135,700 px tall (160 screens), the end could not be reached, and coming back lost the place. The whole list is 28 KB over the network, so the API stays as it is | Two more batches by themselves, then "Show more"; keep the place on return | optimize |
| D5 | Foods filter, phone, Bangla | The panel opens upward and its search box runs off the top of the screen | A bottom sheet on phones | adapt |
| D6 | First visit | A phone set to Bangla still gets English; the switch is at the end of the More menu | Read the device language once; put the switch at the top | onboard |
| D7 | Plan, food, recipe | High blood pressure uses red and diabetes amber, the same colours as "avoid" and "go easy", so "eat more" rows carry red dots | Neutral condition icons; keep the four colours for verdicts | colorize |
| D8 | Food and recipe cards | Advice is shown as coloured dots and numbers only | Print the words: "Go easy for 2, fine for 1" | clarify |
| D9 | Condition and plan, phone | The sideways lanes take the height of the longest one, leaving 1,100 to 2,200 px of blank page | One lane at a time with a four-way switch | layout |
| D10 | Condition, food, recipe, article | "Build my plan" goes to sign-up, though home says no account is needed | Send visitors to the builder with the condition chosen | onboard |

## Next (P2)

| ID | Where | What is wrong | Fix |
|---|---|---|---|
| D11 | My meals, free member | A title and one upgrade bar on an empty page | A sample day behind clear glass |
| D12 | Upgrade links | They lead to a pricing page that says Plus and Pro are not open yet | Say "not open yet" where the link is, or offer "tell me" |
| D13 | Home, plan | Pictures do not match the food named beside them; bananas appear in the hero and again in the breakfast tile | Picture the first food named |
| D14 | Sign-in | An empty form and a bad email get the same English line, also in Bangla | Check first; translate; say what to do |
| D15 | Search | "hilsha" and "bhaat" find nothing | Spelling aliases, nearest three foods |
| D16 | Lanes | Order is Avoid first on condition and plan, Eat more first on home | Eat more first everywhere |
| D17 | Condition, medicine | "Linked with" repeats what is just above; one citation repeats eight times | Show new links only; cite once per group |
| D18 | Member home | "Open my plan" twice, a third black key below; bars with only one label; the gauge hides which food it means | One black key; foods instead of bars; name the food |
| D19 | Water tile | A mis-tap cannot be undone | Undo in the toast |
| D20 | Unknown address | Shows the home page with no word | A not-found page with search and three foods |
| D21 | Condition | The "Conditions" crumb leads home | A conditions list, or no crumb |
| D22 | Food, 768 to 820 px | The PCOS pill runs 15 to 67 px off the page | Let the pill wrap (`FoodHero.tsx:53`) |
| D23 | Account | Three rows have no label, allergies asked twice, "Year diag…" cut off | Label, merge, give the year its own line |
| D24 | More menu, phone | The key is at the bottom, the sheet falls from the top; focus stays outside | Raise it from the key; move focus in |
| D25 | Food cards | No press feel, unlike tiles and keys | Add `press` |
| D26 | Search | Escape drops keyboard focus to the page body | Give focus back to the key that opened it |
| D27 | Sign-in, foods search | The focus mark on fields is a faint border change (about 1.2:1 in light) | A clear 2 px ring |
| D28 | Member home, Read | Layout jumps on load (0.22 and 0.10) | Hold the space for the first-steps bar and the plate |
| D29 | Condition, food, recipes on a slow phone | Largest paint 4.3 to 5.5 s (one emulated run each); English pages also fetch 123 KB of Bangla fonts | Smaller first picture, load the Bangla face only when used |
| D30 | Admin | The black terminal sidebar belongs to another product; cards in a row differ in height; food groups stay English in Bangla; "api /api/v1/foods" is shown as a page name | Clear-glass sidebar, equal rows, translated names |
| D31 | Small targets | Source links and "Forgot password?" are 18 to 22 px high; about 100 plan pills are 30 px | At least 24 px, 44 px for main actions on phones |
| D32 | Long lines | The condition intro is 157 characters on one line at 1440 | Limit to about 70 |

## Small (P3)

- D33 Article tags stay English in Bangla.
- D34 Articles without a photo all get the same swirl and sparkle.
- D35 "Admin" is listed in search for everyone; Medicines and My meals are missing.
- D36 The footer line in search and filter panels stops short of the edge.
- D37 BMI: left half is empty beside a taller result; two scales disagree with no reason given.
- D38 Tab and kcal labels are 11 px.
- D39 "Take care" badge on medicine pages is 4.08:1 (needs 4.5), light only.
- D40 Wrapped Bangla headings sit at 1.34 line height; 1.45 reads better.
- D41 No skip link: 13 stops before the content.
- D42 Food cards without nutrition leave the lower half empty.
- D43 The five-sided nutrition chart shows almost nothing for most fruit at 100 g.

## Motion (Apple principles)

- Good: keys, nav and tiles answer on press; reduced motion is respected; menus open from their key on desktop.
- To fix: food cards (D25), the phone menu's origin (D24), menus restart from their resting place when tapped again mid-way (read from the code, not filmed), and the home notes draw empty glass before their words.

## Who gets stuck

- Newly diagnosed, 52, cheap Android, Bangla only: gets English, searches ডায়াবেটিস, sees a padlock. On the page, "Avoid" comes first.
- Someone cooking for a parent: the plan opens with counts, not with what to cook tonight.
- Low vision or keyboard: the active tab vanishes, the focus mark is faint, verdicts lean on colour.

## Aesthetic ideas

| # | Idea | Light | Dark | Phone | Size |
|---|---|---|---|---|---|
| 1 | **Each condition on its own fruit.** Korola for diabetes, amloki for anaemia, on the same coloured band and glass plate as home | Pale lime, clear plate | Deep olive, food lit from above | Food bleeds off the top right, about 300 px tall | M |
| 2 | **The real thali.** Plan meals as a plate from above: half shak, a quarter bhat, a quarter fish or dal | White plate, soft shadow | Dark steel rim | One plate per screen, swipe between meals | L (about 20 cut-outs) |
| 3 | **The day on a glass shelf.** Six small foods; the next meal stands forward | Clear ledge | Thin lit rim | Sideways, stops at the next meal | M |
| 4 | **Eat-more basket.** Three foods replace the unlabelled bars | Soft verdict tint | Same, food a little dimmer | Two across, "avoid" below | S |
| 5 | **Water that answers.** A ripple from the finger; lebu drops in at 8 of 8 | Clear blue | Deep blue, pale rim | Light vibration on Android; still for reduced motion | S |
| 6 | **Six seasons.** The Bangla seasons above Foods, each by its fruit; today's one lit | Small fruits on white | Others dim | Scrolls, centred on now | M |
| 7 | **Swap by sliding.** The food to leave goes behind frosted glass, the better one comes clear | Frost to clear | Smoked to clear | One pair at a time, vertical | M |
| 8 | **Medicine beside its meal.** Empty plate = before food, full plate = with food | Thin line plate | Lit rim | Picture left, words right | S |
| 9 | **Empty pages with food.** Nothing found: an empty plate and one chola | Plate on ground | Rim light only | Key in thumb reach | S |
| 10 | **Fruit-coloured loading.** Waiting cards take the food group's soft colour, not grey | Mango, lime, melon | Their deep twins | Helps most on slow networks | S |
| 11 | **Bazaar list.** One printed page by stall: shak, fish, dal | Black on white | Always prints light | Share as a picture | M |
| 12 | **Glass admin.** The black sidebar becomes the same clear glass, with one fruit colour per group | Clear glass | Smoked glass | Same bottom sheet as the app | M |

## Suggested order

1. D1 to D6, plus S1 to S3 from the security review.
2. Ideas 1 and 4 with D7, D8, D9 and D16: they repair the two weakest pages and carry the home page's look inward.
3. Ideas 2 and 3 with D13, then the rest.

## Checked and dropped

- "Sync Demo" names in the medicines list: only in the private test database, not in the main one.
- Search showing nothing for a condition was rated P0; it is P1, since the menu still leads to the page.
- Detector's nested-card and clip-path hits on home: the glass plate is part of its tile. `bounce-easing` hits match a token name.

Not checked: Safari, Firefox and a real phone.

## Fixed

2026-12-26, private copy only, not committed.

| ID | Now | Checked |
|---|---|---|
| D1 | A suggested meal leaves out every food one of the chosen conditions says to go easy on (kept only when a meal has nothing else). Chanachur and fried snacks are no longer a meal idea for anybody (migration 0064). No food verdict was changed. | 79 plans (every condition alone and in pairs): no "go easy" or "avoid" food in any meal. Diabetes with thyroid leaves only water at bedtime. |
| D2 | The active tab finds the Conditions menu when it arrives | Light, dark, both languages at 1440 |
| D3 | Conditions and recipes are found by everybody; the upgrade line comes last | "diabetes" and "ডায়াবেটিস" open the condition page |
| D4 | Two batches load by themselves, then "Show more"; going back returns to the same card | Foods, Recipes, Read |
| D5 | On phones the filter is a sheet at the bottom, never taller than the screen | 375, 390 and 768 px, both languages, light and dark |
| D6 | First visit follows the phone's language; the switch is in the top bar when there is room and first in the More menu | bn, bn-BD, en-US, fr-FR; the choice is kept after a reload |

### Second round, 2026-12-26 (port 8110, not committed)

| ID | Now |
|---|---|
| D7 | A condition has no colour of its own: its sign is quiet grey, green, amber and red mean advice only |
| D8 | Food and recipe cards print the advice in words beside the dot and the count |
| D9, D16 | On a phone one lane at a time, under a switch with each one's name and count; "eat more" is first everywhere |
| D10 | A visitor goes from a condition, food, recipe or article to the builder on the home page (`/?for=diabetes#builder`), the condition chosen |
| D14 | The form checks before it sends, in the reader's language, and moves to the field; a wrong password and a used email have their own words |
| D19 | The note after a glass of water has an undo key |
| D20 | Unknown addresses answer 404, with a page that has the search and three foods; so do deleted foods, recipes, articles, conditions and medicines, and unknown `/api` addresses (JSON) |
| D21 | The "Conditions" crumb leads to the conditions on the home page |
| D22, D32 | Condition, food, recipe and article open with a `Band`: the food behind clear glass, at most 70 letters to a line |
| D25, D26, D27 | Cards press; the search gives the focus back; fields have a 2 px line in the focus colour |
| D28 | The filter line and the counts hold their place while a list loads |
| D31 | Source links, crumbs and food names are at least 24 px high |

Found on the way and fixed: every page had the same title and description (each has its own now, from the server, in the page's language); `?lang=bn`
links from the sitemap were ignored; links to `#a-part` went to the top; the search offered "Admin" to visitors and opened the account page for a
medicine; article topics stayed English in Bangla.

Still open: D11, D12, D13, D15, D17, D18, D23, D24, D29 (see `../design-motion-perf-2026-12-03/lighthouse.md`), D30 and D33 to D43.

For a health reviewer: chanachur still has no diabetes verdict in the food rules.
