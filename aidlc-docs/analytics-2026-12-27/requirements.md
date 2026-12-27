# Analytics that can be switched: requirements (2026-12-27)

Depth: full inception with the security extension (the project's rule for analytics and consent). Status: answered with all ★ on
2026-12-27 (`analytics-questions.md`), being built. Nothing is sent anywhere until a driver is set.

## What the owner asked for
Google Analytics, but not tied to it: configurable, the same on the website and the phone app, asynchronous, and no error for anybody when Google
cannot be reached.

## What is there
The phone app sends a kind and a count (opened, update shown…) to our own server, never who, where or about which illness. The website counts nothing.

## Design
- **Our own counts** are kept always (a switch in the admin page turns them off): a day, a kind, a page kind, a platform and a number.
- **Passing them on is a driver behind a contract**, chosen in the environment as mail is: `none` (default), `ga4`, and `http` (the same counts as
  plain JSON to any address, for any other service). One more service is one more driver and one more arm; website and app do not change.
- **Only after a yes**: a sending carries a number for the visit only when the person said yes. The number is made anew at every visit and kept
  nowhere. Without it nothing is passed on. A browser that asks not to be followed (Global Privacy Control) is not even asked.
- **The browser and the phone talk to our server only** (`POST /api/v1/app/events`, extended to the website). The server passes counts on. So:
  - Google being blocked or down cannot slow a page or show an error: the server has answered long before;
  - no script of Google on the page: speed stays, the strict content policy stays, ad blockers have nothing to block;
  - no Google package in the app: smaller, and the store forms stay short.
- **Asynchronous, and allowed to fail**: a bounded queue in memory, sent in batches in the background, 3 seconds at most per call, a pause after
  failures, dropped when full. A failure is a line in our log and never reaches a person.
- **Closed lists**: event names and page kinds are enums on the server, generated for the website and the app. A free text cannot be sent.

## Never sent
Names, e-mail, account or profile ids, IP address, conditions, medicines, lab values, meals, what was searched for, or the address of a page that gives
an illness away (`/condition/diabetes` is sent as `condition`).

## Security and privacy
- The secret of the GA4 Measurement Protocol stays on the server (environment), never in the website, the app, the log or the admin page.
- The events address is limited per visitor and takes only the closed lists.
- With forwarding on, the privacy page, Apple's privacy label and Google Play's data form have to name it before release.

## Limits of this way
- Google's reports that need its own script (advertising, detailed sessions, automatic country) stay empty or rough.
- The Measurement Protocol answers "accepted" to wrong data too; a check against its debug address belongs into the admin's test button.

## Done when
Turning the driver on, off or to a wrong address changes nothing a visitor can see; tests prove the "never sent" list; Lighthouse stays where it is.

## Built and checked (2026-12-27)
On the private instance (port 8110, migration 0088) and in the phone app on a simulator. On 8100 since 2026-12-27 17:29. Not committed. The driver is off.

- **Counted**: opened, the kind of page, sign-up finished, plan made, recipe calculated, a dish by mood made (never which mood), installed, three
  page speeds as good, fair or poor, errors by kind. Website, iPhone and Android under one list. Kept 13 months by day.
- **Drivers**: `none`, `ga4`, `http`; chosen on the server. Admin shows the last 30 days, how passing on goes, and sends a test.
- **Tried with a stand-in for Google on this computer**: before an answer nothing went out; after a yes only kinds of pages, with a number made for
  the visit; no illness, mood, address, IP or browser name in it. With an address that does not answer, the visitor's request stayed at 3 ms, and the
  log said so once, without the secret.
- **The question**: asked once, "no" as easy as "yes", not asked of a browser with Global Privacy Control. An answer holds for the one service it was
  given for. In the app it is one short line, the whole text on a sheet, and a switch under More.
- Not tried: the real Google Analytics. That needs a property, its id and secret, put into `docker/.envs/app.env` by the owner.
