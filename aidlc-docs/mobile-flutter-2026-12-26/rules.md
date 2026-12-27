# Rules for the phone app (2026-12-26, draft until the plan is agreed)

They go into `CLAUDE.md` as one short line that points here, once step 1 is accepted. The rules of the project stay in force; these are the additions.

## Code
- Layers as in `plan.md` section 3; import only from the layers above. File ≤ 400 lines, function ≤ 60, widget ≤ 200. Early returns, word names.
- Words only through `translate('key', {'name': value})`, never `t`, from the generated language files. New words go to `en.ts` and `bn.ts`, then `make types`.
- DTOs, enums and words are generated. A hand-written copy of either is a defect.
- One API client. No screen calls the network itself; no screen reads storage itself. Only `infra` sets reminders.
- Colours, sizes, radii and durations come from `shared`. No number in a widget that a token already has.
- Logic, tiers, order and limits stay on the server. The app shows; it does not decide.
- A new package needs a reason in the plan, a verified publisher, a pinned version, and the owner's yes before the download.

## Screens
- Every screen has four faces: loading (its own shape), empty, failed (with "try again" and the first 8 characters of the request id), and without a connection.
- Bangla and English, light and dark, small and large phone, large text of the system: all looked at before a screen is done.
- Touch targets at least 44 by 44. Everything has a name for the screen reader.
- "Suhoor" and "সুহুর", "সিয়াম". Medical text comes from the server, with its disclaimer; the app never writes a dose.
- Destructive steps ask with our own sheet, never the system's box.

## Security
- No secret in the app. Anything built into it can be read by anybody.
- Session only in Keychain / Keystore. Health data only encrypted. Neither in logs, notifications, links, crash reports or the clipboard.
- Production: https only, one address, no debug code. `make mobile-check` proves it; a build that fails is not installed.
- A setting from the server may tighten a rule, never loosen it.
- Signing keys and store files never enter the repository.
- Every permission the app asks for is on a list with its reason, and in `codes/mobile/tools/permissions.mjs`, which fails a build that asks for more. Position is asked for only when "Find the nearest" is pressed, and stays on the phone.

  | Permission | Asked for | Why |
  |---|---|---|
  | Notifications | when the first reminder is turned on | suhoor and iftar |
  | Start after the phone restarts (Android, no question) | never shown | Android forgets reminders at a restart |
  | Face ID (iPhone), biometrics (Android, no question) | when somebody turns on the lock of the app | the phone asks for its owner; the app hears only yes or no |

- Real people's accounts are never opened in the debug build.

## Tests
- `domain` and `services`: unit tests. Every screen: a widget test and pictures. Sign-in, logging a meal without a connection, and delete account: end to end.
- Speed is measured in profile mode on a real, low-priced phone.
- Run heavy builds one at a time; one simulator, shut down after use.
