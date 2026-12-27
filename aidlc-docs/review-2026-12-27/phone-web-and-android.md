# The website on phones, one state everywhere, glass, and the Android look (2026-12-27)

On the private instance (port 8110) only. Nothing is committed, and port 8100 still runs the older version.

## One state everywhere
- Another tab of the same browser takes over language, light or dark, sign-in and sign-out at once, and asks again for a person's data after a change.
- The day is the reader's own day, not the day in London: between midnight and six in the morning meals and readings used to land on yesterday.
- A guest's choice for fasting goes along into the new account.
- An answer that could not be loaded says so and offers "Try again". Before, a page could stay empty.
- The phone app asks again for people, plan, meals and weeks after 30 seconds away; the catalogue after 10 minutes.
- Signing out of the phone app wipes every opened page. Before, one copy that could not be deleted stopped the wiping of the rest.
- The recipe icon in the website's menus is the chef's hat of the app.

## Speed
- The page behind a link is fetched when the finger comes down: a first visit to Foods, Recipes or My plan shows in about 50 ms, before 300 ms and more.
- A number that counts up keeps the width of its last value. On the food page the text around it used to jump (layout shift 0.113 at 320 px, now 0).
- Blur is given up for a week on a phone that draws more than a quarter of its scroll frames late, twice in a row (`lib/device.ts`). The phone app does the same for
  the visit when more than a fifth of 120 frames take over 16 ms to draw (`kit/glass_gauge.dart`).
- Lighthouse on this Mac over https with HTTP/2 (port 8445), the way visitors would come:

  | Page | Phone | Desktop |
  |---|---|---|
  | Home | 99 | 100 |
  | Foods | 98 | |
  | A food | 99 | 100 |
  | Recipes | 97 | |
  | My plan | 97 | 100 |

  Accessibility, good practice and search: 100 on each. One run per page; the speed score moves by a few points between runs.
  Without https (port 8110) the phone score is up to ten points lower: HTTP/1.1 fetches six files at a time. Joining the small files was tried and made light pages
  25 to 40 KB heavier, so it was dropped.

## Glass
One light from the upper left: the rim is brighter there and fades on the other side. More blur, less shine, and never so thin that a quiet word cannot be read over a black or white picture (4.5 to 1; a test keeps it so). The app's top bar has no line below it; the page fades under it.

## Android look
Same colours, words and pages; what the hand knows from Android is different: a bar from edge to edge with a pill behind the icon, the title at the start, an arrow to
go back, a ripple instead of shrinking, a handle on sheets, an Android switch, targets of 48 instead of 44, the system's back gesture (first to Today, then out), an
adaptive icon with a one-colour version, and a splash screen. See it on the iPhone Simulator with
`DRESS=android sh tools/build.sh debug simulator http://localhost:8110`.

## Open
- **Android has never been compiled**: the Android tools are not on this Mac. Icon, splash screen and system bars are therefore only checked as files.
- Neither app has run on a real phone; the blur rule has only been tried with frames made late on purpose.
- Upper and lower blood pressure are saved with two requests: if the second fails, half is saved.
- Water is counted on the device alone, on the website and in the app.
