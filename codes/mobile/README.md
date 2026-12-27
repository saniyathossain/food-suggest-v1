# Pathya for the phone (Flutter)

Plan: `aidlc-docs/mobile-flutter-2026-12-26/plan.md`. Rules for the code: `rules.md` beside it.

## Once on a machine
Flutter 3.50.4 unpacked in `~/sdk/flutter/3.50.4` (one copy for every project; another place: `FLUTTER_HOME`), Xcode, Node 26.
The Android tools are not installed yet.

## Commands, from the project root
| Command | Does |
|---|---|
| `make mobile-types` | writes `lib/generated` (types, words, colours, icons) from the web app; run `make types` first after a DTO change |
| `make mobile-check` | generated files up to date, source rules, format, analyzer, tests |
| `make mobile-sim` | builds the debug app, looks inside it, opens it on the running simulator. `SERVER=http://localhost:8110` for another address |
| `DRESS=android sh tools/build.sh debug simulator http://localhost:8110` | the same with the Android look, on the iPhone simulator. `SIM=<id>` picks one simulator when several run |
| `make mobile-bundle SERVER=https://…` | builds the production app for iPhone, unsigned, and looks inside it |

## Two builds
`tools/variant.mjs` settles which one is made. `lib/main_debug.dart` lays the debug tools over the app; `lib/main_production.dart` names no file
of `lib/debug`, so they are not in the binary, and `tools/check-bundle.mjs` proves it. The debug app has its own id (`com.pathya.app.debug`) and
stands beside the other. Flutter writes the path of its plugin list into the app, and with it the name of whoever built it;
`tools/nameless.mjs` turns it into a package name before each build. Settings of a build are in `config/`; anybody can read what is built into an app, so nothing secret goes there.

Dart opens its own connections, so the rules of iOS and Android against plain http do not guard it. `domain/server_address.dart` does: production takes
https only, debug takes plain http to this machine or a private address.

## Pages so far
- Without an account: Today (the season, conditions to read about, foods and recipes to start with), Foods (search, groups, a condition with its
  verdicts), one food (verdicts with sources, nutrition, blood sugar curve, what goes with it), Recipes, More.
- With an account: sign-in and sign-up, Today with its graphs (the day, two weeks of energy, sugar, sodium and fibre, the plate, food groups,
  readings), My plan for each person of the family.
- Every day: what was eaten (also without a connection), water, suhoor and iftar with reminders, search, my account with its devices and delete.
- To read and cook: one condition, one recipe (for how many, ingredients to tick, steps, the video in YouTube), articles.
- Cook mode: a step at a time in large type, timers with the times the steps name or one's own, up to six at once. The screen stays on meanwhile
  (`pathya/awake`, a channel of our own in `AppDelegate.swift` and `MainActivity.kt`). A running timer shows over the tab bar on every page.
- Medicines: my medicines over the day, check together, and the library. Signed out, the last two work.
- The family: add, change and delete a person. The treat day stands on My plan.
- Not in the app: lab values, the method of the times and the school. The website does those.

Each page is tested at 320 x 568 with text twice as large. Icons come from `tools/icons.mjs`: add a name there and run `make mobile-types`. A
production bundle over 24 MB fails the check (`tools/check-bundle.mjs`).

## What the phone keeps
| What | Where | Until |
|---|---|---|
| Session | Keychain, this device only | sign-out, or the server ends it |
| Personal answers (profile, plan, meals, readings) | Keychain, packed, one item for each answer | sign-out; an answer that arrives after it is not written |
| Meals not sent yet | Keychain, in the order they were written | the server has them, or sign-out |
| Glasses of water, the place and choice of reminders | Keychain | sign-out |
| The page of a condition somebody opened | Keychain | sign-out |
| The number of this phone, and the seal the server gave it | Keychain | the account is deleted (seal), the app is removed (number) |
| Whether the app is locked | Keychain | sign-out |
| Public answers (foods, recipes, settings) | files in the caches folder | replaced by a newer one; opened pages go at sign-out; the system may clear them |
| Language, theme | a small file | the app is removed |

`state/shelf.dart` shows the kept copy at once, asks the server, and shows the new answer when it differs. Without a connection the copy stays and a
line above the tab bar says so. In the app switcher a blank view covers the screen (`ios/Runner/SceneDelegate.swift`).

## Tests
`test/infra/phone.dart` stands in for the phone: `onPhone(pagePhone())` for pages, `RealPhone` where the store and the files matter, and an answer
of your own for the server. `test/fixtures` holds answers of the private server for a made-up person, cut down to a few foods; when a DTO changes,
save the new answer of the same address there, without a real name, email or token.

## Fonts and icon
`swift tools/fonts.swift` turns the web fonts (woff2) into ttf, `swift tools/icon.swift` makes the app icon from the web app's mark. Needed only when
those change. The fonts' licences are in `assets/fonts`.

## Debug tools

Only in the debug app: the small round button at the top right, red after a failed call.

- **Calls / Failed**: the last 100 calls with result, time and request id. Tap one for its curl, headers and answer, each to read or copy. The
  curl says `$PATHYA_TOKEN` where a session would be.
- **Speed**: opens and scrolls every tab by itself and gives a score of 100 in the manner of PageSpeed: first picture, first content, slow frames,
  longest frame, time of the server, amount of data and memory for pictures, each with what to do about it. The report can be copied. On the
  simulator Flutter runs the debug build only, so a score there is good for comparing two runs, not for judging the app; that needs a phone.
- **Logs**: the last 300 lines, errors nobody caught among them. **App**: version, server, screen, language, and how many frames were slow.
- **Server**: type another address, for a real phone on the same Wi-Fi for example. The app moves there only after it answered as Pathya, and
  offers the last five again. An app built with another `SERVER=` starts at that one. Plain http reaches this machine or a private address, nothing else.
- Passwords, tokens and sessions are always masked, also in what is copied. Conditions, medicines and lab values are masked until the switch
  under App is turned on; it is off again whenever the panel is opened anew.
- Calls and logs live in memory and are gone when the app closes. Only the server addresses are kept, in a file of the app's temporary folder.
- The words of these tools are English and stand in the code, not in the language files: only we read them.
