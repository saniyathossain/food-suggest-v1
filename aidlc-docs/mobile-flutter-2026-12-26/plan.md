# Phone app in Flutter: plan (2026-12-26)

Depth: cross-cutting (sign-in, personal health data, a new client), security extension on. Status: **steps 1 to 3 built 2026-12-26, steps 4 and 5 on 2026-12-27, for iPhone** (Android set aside by the owner), with the answers in
`mobile-questions.md` (all A). The owner chose Flutter over Expo on 2026-12-26; this replaces "Expo" in the roadmap (U6) and in `aidlc-state.md` (U5).
The model is the phone app of prep-v1 (`codes/mobile`, Expo): its rules, its changeable settings, its debug tools and its checks, made anew in Dart.
What we build is in this file; how it must be built is in `rules.md`.

## 1. What exists
| Part | State |
|---|---|
| API `/api/v1` | public reads, plan, meals, family, fasting, payments; errors `{error, code, fields}` in the reader's language; `x-request-id` |
| Types | made from the Rust DTOs into `codes/frontend/src/generated` (`make types`) |
| Words | `codes/frontend/src/lang/en.ts` and `bn.ts`, bn typed as en |
| Web app | installable, opened public pages readable without a connection |

## 2. What the API lacked for an app
Built in step 2 (migration 0084), on the private instance (port 8110) only. How it differs from the table:
- An app token is taken as a bearer only and a browser's token as a cookie only, so neither works in the place of the other.
- Devices are the sessions themselves (`GET`/`DELETE /me/devices`), not a table of their own; signing in again on a phone replaces its session.
- `Idempotency-Key` is taken on logging a meal only. Every other change that is to wait on the phone needs it first.
- Events are sums per day; no device number, account or address is stored with them.
- A deleted account leaves its payments in the books without the person, and a number in place of the email in the audit log. Backups made before
  the deletion still hold the person; how long backups are kept is to be decided and said on the privacy page (step 7).

| Gap | Today | To build |
|---|---|---|
| Sign-in for an app | `middleware/session.rs` reads the session from a cookie only; `Bearer` is for `ADMIN_TOKEN` | `POST /auth/token`: same limits and same `sessions` table, token in the body, `kind = app`. `Viewer` takes `Authorization: Bearer` too. An app token never opens an `/admin` route |
| Delete my account | no such route | `DELETE /me` with the password again; both stores ask for it inside the app |
| Unchanged answers | no `ETag` | `ETag` + 304 on the public reads. `/foods` is 229 KB raw, 29 KB compressed |
| Resent changes | none recognised | `Idempotency-Key` on logging a meal and other changes that can wait on the phone |
| Settings for the app | none | `GET /app/config` (section 4) |
| Devices and app events | none | `X-Device-ID` and the device headers of prep-v1, `POST /app/events`, a row per device, "sign out of my other devices" |
| Water | kept in the browser only | stays on the phone in version 1 |

## 3. Layout: `codes/mobile`
The same layers as prep-v1; a layer imports only from the ones above it, and a check refuses anything else.

| Folder in `lib/` | Holds |
|---|---|
| `shared` | closed lists, header names, colours and sizes |
| `generated` | DTOs, enums and words, written by `make types` from the Rust types and the two language files; never edited by hand |
| `domain` | pure rules: address, masking, version order, the day's number |
| `config` | every setting of the build, read once |
| `infra` | API client, secure storage, kept copies, device facts, logger |
| `services` | waiting changes, app events, reminders, settings from the server |
| `state` | Riverpod providers |
| `kit` | glass bar, panes, shimmer, graphs, fields |
| `debug` | the debug tools; `main_debug.dart` lays them over the app, `main_production.dart` never names them |
| `app` | screens and routes |

Packages to start with (seen on pub.dev on 2026-12-26, all from verified publishers): `flutter_riverpod` 3.5, `go_router` 18.2, `http` 1.7,
`flutter_secure_storage` 11.2, `drift` 2.36, `flutter_local_notifications` 23.2, `connectivity_plus` 7.3, `device_info_plus` 13.3,
`package_info_plus` 10.2, `cached_network_image` 4.1, `flutter_svg` 2.6. Each comes with the step that needs it; step 1 took
`flutter_riverpod`, `flutter_svg` and `http`, step 3 `flutter_secure_storage` and `path_provider`,
step 4 `flutter_local_notifications` with `timezone` 0.11 (it came along with it). `drift` is not used: see step 4.

- Flutter 3.50, live since 2026-11-11, deprecates the Material and Cupertino libraries inside the SDK. We start on `material_ui` and `cupertino_ui`, so there
  is no move later.
- Smallest phones Flutter supports: iOS 15 and Android API 24.
- Generated DTOs: the ts-rs files are regular, `openapi.yaml` is written by hand and leaves fields out. So Dart is made from the ts-rs files; step 1
  proves this on five DTOs before the rest.

## 4. What changes without a new build
Read at start from `GET /app/config`, kept on the phone for a start without a connection, checked before use (a value outside its bounds is dropped).

| Setting | Use |
|---|---|
| `min_version`, `latest_version` | an older app shows only "please update"; a newer one is offered once |
| `links` | App Store, Play Store, privacy page; https only |
| `request_timeout_ms` | how long to wait |
| `features` | switch a screen of the app off without a release (fasting reminders, graphs, treat day) |
| `counting` | on or off, screens too or not, batch, how often, how many wait |
| `notice` | one line in both languages, for example planned work on the server |
| `security` | how long without use before the app asks for face or finger again, and what a rooted phone gets: nothing, a warning, or no personal data |

Settings can only make the app stricter than the build, never looser: no answer from the server can switch on plain http, the debug tools or another address.
Who changed what goes to the audit log.

## 5. Two builds
| | Debug | Production |
|---|---|---|
| Name and id | Pathya Debug, own id, installs beside the other | Pathya |
| Server | changeable in the app (question 5); plain http only to this machine or a private address | the built-in https address |
| Debug tools | yes | not in the binary at all |
| Data | test accounts only | real people |

**Debug tools** (small round button, red after a failed call), as in prep-v1: the last 100 calls with status, time and request id; one tap for headers, body,
answer and a curl to copy (`$PATHYA_TOKEN` in place of the session); the last 300 log lines; version, server, device, settings from the server, waiting
changes. Everything stays in memory. Added for Pathya: slow frames, and a switch that shows conditions, medicines and lab values, masked until pressed.

**Checks** (`make mobile-check`), run before every install and in CI. A build fails when it holds:
- debug tools in production, or none in debug
- a value from `docker/.envs/app.env`, a private key, a name that looks like a secret among the build's settings
- a path of this machine, or the symbol files (they are kept apart, to read crash reports)
- plain http allowed in production, Android backup on, or a permission that is not on the list
- a layer importing from below, a word outside the language files, a function called `t`, a colour outside the tokens

Also `dart format`, `flutter analyze`, unit and widget tests, and pictures of each screen in Bangla and English, light and dark, small and large phone.

## 6. Security
Measured against OWASP MASVS. Taking an app apart can be made harder, never impossible, so the app holds no secret and the server decides every permission.

| Area | What is done |
|---|---|
| Session | in Keychain / Keystore, this device only; ends on the server at sign-out; the list of devices is in My account. The phone's seal stays, so that strangers' wrong guesses do not lock the owner out |
| Health data | conditions, medicines, lab values and the meal log are kept encrypted on the phone, as items of Keychain / Keystore; cleared at sign-out |
| Copies on disk | which condition somebody read lies encrypted too; opened pages go at sign-out; Android backup off, and no HTTP cache for personal answers; a test looks through the app's folder after a sign-in |
| Screen | the preview in the app switcher is covered; face or finger lock is the person's choice |
| Network | https only in production; no certificate pinning in version 1: a wrong pin locks everybody out until they update |
| Notifications | say "time for a meal", never a condition or a medicine |
| Input | every answer is checked before use; links into the app are matched against a closed list |
| Taking it apart | `--obfuscate` with split symbols, and code shrinking on Android. Flutter's own guide says this only renames; it hides nothing that matters |
| Rooted phones, emulators | reported, then as `security` says; not blocked by default |
| Trap | addresses the app names and never calls, as in prep-v1, answered with made-up records |
| Logs | passwords, tokens and health fields masked; production prints nothing |

Not in version 1: Play Integrity and App Attest (need store accounts), and automatic fraud detection.

## 7. Speed and look
- 16 ms to build and 16 ms to draw a frame (Flutter's own budget at 60 Hz), measured in profile mode on a low-priced Android phone, not on a simulator.
- Glass on the tab bar and the top bar only; since 2026-12-27 the tab bar floats on Android too, the same capsule as on an iPhone. Flutter's docs call the offscreen layers such effects need expensive, so a slow phone gets a plain pane.
  Flutter has no built-in Liquid Glass (issue 170310); we draw our own quiet glass, the same as on the web.
- Lists build only what is on the screen. Pictures come at the width of the phone.
- Loading shows the shape of the page under one light, as on the web. Motion runs on transform and opacity, and stops when the phone asks for less motion.
- Bangla type is checked for joined letters and line height on both systems before any screen is called done.

## 8. Steps
Each ends with something to look at and a stop for the owner's yes.
1. **Ground**: tools (question 2), empty app in two builds, generated DTOs and words, layers, `make mobile-check`. Proves the riskiest things first: an Android
   build from Docker on this Mac, the iPhone simulator, Bangla type, glass on a slow phone.
2. **API** (built): section 2 and `/app/config`, migrations from 0084, Rust tests, `openapi.yaml`, the admin page for the settings.
3. **First screens** (built 2026-12-26): sign-in, Today with its graphs, my plan, foods and one food; readable without a connection. Different from
   the plan: no `drift` yet. Personal answers are Keychain items and public ones files, which is enough for reading; `drift` comes with step 4, when
   changes must wait for a connection. `path_provider` became a direct package; it was already there through another one. (The debug tools were asked for
   early and are built: calls, failed, logs, app, server; see `codes/mobile/README.md`. A session in the curl stays out on purpose.)
4. **Every day** (built 2026-12-27): meal log with waiting changes, water, suhoor and iftar with reminders, search, my account with delete.
   - **No `drift`.** Waiting changes and water are a few small items, so they lie in Keychain / Keystore beside the rest. A database that is encrypted needs
     a ready-made SQLite library nobody has approved; one that is not would put meals on the disk in the open.
   - A meal goes into the waiting list first and from there to the server, each with its own `Idempotency-Key`, so one sent twice is written once. No
     connection, 5xx, 429 and 408 wait (again after 30 s, on a new connection, on return to the app, at start); what the server refuses is dropped and said.
     Sign-out clears the list, and its sheet says so first.
   - Reminders ring in Ramadan and on fasts the person keeps, for the next 62 days, 60 at most, set anew when the app opens. The permission is asked for
     when the first one is turned on. The message says it is time for a meal, not that somebody fasts.
   - Water stays on the phone. A visitor's place is kept on the phone too; the position of the phone is never asked for.
   - The day is the day of Bangladesh everywhere, as on the server.
5. **The rest of version 1** (built 2026-12-27): conditions, recipes, articles, family, treat day. No change on the server.
   - A cooking video opens in YouTube or the browser; the app loads nothing of YouTube itself. Only `https` addresses of YouTube are opened, checked in
     Dart (`domain/links.dart`) and once more for `https` in the native part, which is ours, so no package was added.
   - "Fits my conditions" is worked out on the phone. The server is not told which conditions the reader filters by.
   - A person is saved as a whole. When the server sends a choice this version does not know, saving is refused, so that nothing is lost.
   - A place, a way of eating or a number of people that needs a paid plan is said to be full or not shown. The app names no price and no website (Q9).
   - Who must see a doctor before a treat day, and which dishes may be offered, is decided by the server alone.
   - Left for later: medicines, lab values, the method of the times and the school in the app (the website does it).
6. **Hardening** (built 2026-12-27, on port 8110 only; Android written, never compiled): section 6 gone through line by line, attacks tried on our own
   server, lock, rooted phone, trap, counts, our own app taken apart. What was found: [hardening-2026-12-27.md](hardening-2026-12-27.md).
7. **Stores**: accounts, signing keys, privacy page, forms about health data, trial with a few people. Mostly the owner's steps.

## 9. Known limits
- **Decided 2026-12-26**: Flutter lives in `~/sdk/flutter/<version>`, one copy for every project of this Mac, not inside this one; its analytics are off.
  The Android tools come later, in the same place, so step 1 ends without an Android build.
- Google lists its Android tools for Linux as "64-bit" with no arm64 edition, and this Mac is arm64. In Docker they would run translated and slowly;
  Docker has 6 GB of memory and the disk 21 GB free. Step 1 measures it before we rely on it.
- An iPhone app is built by Xcode on the Mac. Docker cannot do it.
- A real phone cannot reach the app today: the API listens on 127.0.0.1. The `make wifi` door of prep-v1 (only `/api/v1`, opened and closed by hand) is copied
  for debug; production needs the server, domain and https first.
- prep-v1 itself has never been installed on a real phone, and its Android side never opened on a device. Its rules are a model, not proof.
- iOS keeps at most 64 waiting local notifications, so suhoor and iftar are planned for the coming days and refilled when the app opens.
- Store rules on selling plans, health apps and account deletion are read again on the stores' own pages in step 7, and before anything is sold.

Sources, read 2026-12-26: [supported platforms](https://docs.flutter.dev/reference/supported-platforms),
[3.50 notes](https://docs.flutter.dev/release/release-notes/release-notes-3.50.0), [what's new](https://docs.flutter.dev/release/whats-new),
[obfuscate](https://docs.flutter.dev/deployment/obfuscate), [best practices](https://docs.flutter.dev/perf/best-practices),
[Impeller](https://docs.flutter.dev/perf/impeller), [Liquid Glass issue](https://github.com/flutter/flutter/issues/170310),
[Android tools](https://developer.android.com/studio), pub.dev pages of the packages, and `prep-v1/codes/mobile/README.md`.
