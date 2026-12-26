# Security review, 2026-12-26

Tested on the private copy only (http://localhost:8110, DB `food_growth`) with throwaway accounts, plus reading the backend source.
The review itself changed no code; **S1, S2, S3 and S5 were fixed the same day**, see [Fixed](#fixed). No way was found to read or change another person's data, take over an account, or skip payment.

## Proven with real requests

| # | Weight | What happens | Proof | Fix |
|---|---|---|---|---|
| S1 | High (needs an admin account) | An `admin` can switch off a `super_admin`. The owner is signed out and cannot sign in again. | `PATCH /api/v1/admin/users/{id}` `{"active":false}` as admin: 200. The super admin then got 401, and sign-in failed. | `controllers/staff.rs` `update_user`: only a super admin may change an admin or super admin; nobody may switch off their own account or the last super admin. |
| S2 | Medium | Anyone who knows an email can keep that person from signing in for 15 minutes, again and again. | 5 wrong passwords from a stranger, then the right password: 429. | Count tries by address + email, not email alone. Slow down instead of locking. Let a device that signed in before through. |
| S3 | Medium | Password reset does not work: the only mail driver is `log`. The page says a link was sent, no mail goes out, and the live reset link is written to the server log. | 24 links found in the `foodg-app` log. `MAIL_DRIVER` is not set on 8100 either, so it uses the same default. | Add an SMTP driver. Never log the message body. Until then, say on the page that reset by mail is not ready. |
| S4 | Low | Sign-in, sign-up and forgot-password have no limit per address. | 25 sign-in tries on 25 emails, 8 sign-ups in a row, and 12 reset requests for one email: none refused. | A shared limiter per address on `/auth/*`, held in Redis, with an upper size. |
| S5 | Low | Tries sent at the same moment pass the limit of 5. | 24 at once: 10 were checked. 40 at once: 7 were checked. | Count the try before checking the password. |
| S6 | Low (staff only) | A very large `page` number crashes the request in three admin lists. The server itself stays up. | `/admin/users`, `/admin/payments`, `/admin/medicines` with `page=922337203685477580`: connection dropped, `TryFromIntError` panic in the log. | Cap `page` next to `support/page.rs::per_page`. |
| S7 | Low | Sign-up says whether an email has an account, and "forgot" answers slower for a known email (about 4.9 ms against 1.4 ms). The file header says both get the same answer. | Both requests compared. | Decide on purpose. If it should be hidden, send mail in the background and answer sign-up the same way. |

For the owner to decide: an `editor` can list every user's email. Payments, gateways, sync and audit are closed to editors.

## Tested and held

- One account on another's profile: read, edit, delete, plan, shares, labs and medicines answered 404. Meals, weekly report and adding a lab stopped at the paid-plan check (402), so ownership there was confirmed in the source, not by request.
- Admin API as a visitor or a normal user: 401 on the 11 addresses tried.
- An admin raising a role: 403.
- Free plan's one-profile limit with 12 requests at once: 1 saved.
- The sync fetcher refused all 10 private, metadata, container and `file://` addresses, including decimal and hex forms.
- Path tricks on `/assets` and `/foods` returned nothing private.
- Session cookie is HttpOnly, Secure, SameSite=Lax. A foreign origin gets no CORS header.
- `npm audit` on runtime packages: 0 known problems.

Not tested live: payment callbacks (no gateway is active), image upload, and Rust package advisories.

## Fixed

2026-12-26, private copy only, not committed. Each one was tried again with real requests and throwaway accounts.

| # | Now | Result |
|---|---|---|
| S1 | `services/staff.rs`: only a super admin changes an admin account; nobody switches off their own; the last super admin stays | admin on owner or other admin: 403; own account: 422; admin on editor or user: 200 |
| S2 | 5 tries in 15 minutes per device, or per address and email. A device that signed in before carries a sealed cookie and has its own count | after a stranger's 5 wrong tries the owner's device signs in (200); a made-up or another account's cookie: 429 |
| S3 | `MAIL_DRIVER=smtp` sends real mail. With `log` nothing is sent or logged, the page says so, and `food user:reset-link <email>` prints a link | mail caught by a local test catcher, link works once, no link in the log; without SMTP: 503 `no_mail` |
| S5 | The try is counted before the password is checked | 40 at once: 5 checked, 35 refused |

Limits of S2: behind a proxy set `TRUSTED_PROXIES`, or every visitor shares one address. A device that never signed in before can still be held up for 15 minutes when it shares the attacker's address.
S7 is half done: "forgot" now answers a known and an unknown email equally fast; sign-up still tells. S4 (sign-up and forgot limits) and S6 are open.

## Browser dialogs and XSS (second look, 2026-12-26)

- **Native dialogs**: none in Pathya. All ten delete, refund and write questions use the app's own `confirmDialog`, `main.tsx` switches the browser's confirm, alert and prompt off, and the build refuses a file that calls them. The check now also reads `public/`, `index.html` and the island code, and knows `window['confirm']`, `globalThis.confirm`, script addresses, inline scripts and `srcdoc`.
- **XSS, method**: markup typed through the API as a user and an editor, then the same markup written straight into the database past every filter, then each page that shows it opened as a super admin.
- **Result**: no script ran on any page. React shows it as text, and the CSP allows no inline script.

| # | Weight | Found | Now |
|---|---|---|---|
| X1 | Low (no script ran) | The input filter could be passed: `<<b>img src=x onerror=...>` was stored as a working tag, and `<b>javascript:...` as a script address | `support/sanitize.rs` judges a tag on what has been kept, in one pass; tests added |
| X2 | Low | A source address could hold `javascript:` if written past the API (React disarms it on click) | The database refuses any address that is not http or https (migration 0065) |
| X3 | Low | `/login?next=/\host` left the person on the sign-in page after signing in; it never led to another site | `nextPath` compares the real origin |

Limit: text in CSV files is not filtered on the way in, only escaped on the way out.

