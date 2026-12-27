# Step 6: hardening (2026-12-27)
Section 6 of [the plan](plan.md) gone through line by line. Attacks ran only against our own private server (port 8110), with accounts made for it and
deleted afterwards; the app taken apart was our own production build.

## Tried and held
- Another person's profile, plan, meals, fasts, treat day, medicines and readings: 20 ways, all refused, the owner's rows unchanged.
- A role or a paid tier written into the sign-up, borrowed admin headers, an expired session, a switched-off account, a stolen token hash, odd bearers.
- The same `Idempotency-Key` from two people makes two meals, each with its owner. Six sign-ups with one email at once make one account.
- Public answers are the same with and without a session, so a shared cache can hold nothing of a person.
- Guessing the password at "delete my account" stops after five tries.
- The production app names the addresses of the API and the one server it was built for. No secret, no path of this machine, no debug tool, no way in for
  plain http, no address by which another app could open it.

## Found and mended
| Found | What it did | Now |
|---|---|---|
| The app threw away the seal the server gives a phone at sign-in | five wrong guesses by a stranger on the same network kept the owner out for 15 minutes, on their own phone too (429, proved) | the seal stays in the Keychain beside the number of the phone and goes with the next sign-in; it leaves when the account is deleted |
| The page of a condition was copied to a readable file | who had the phone's files could read which illness somebody looked up | that copy lies in the Keychain; the server is still asked without a name |
| Opened foods, recipes and articles stayed as files after sign-out | the same, for the person before | removed at sign-out; the lists everybody starts from stay |
| A session waiting to be ended kept the name and email | they lay on the phone after a sign-out without a connection | only the token and the server are kept |
| A picture's address was pasted behind the server's name | a wrong answer such as `@other.example/x` would have sent the phone elsewhere | only a plain path is taken, else the stand-in picture |
| Android kept a picture of the last screen for its list of open apps | a plan could be read there | left out; **never run, Android is not built yet** |

## Added
- **Lock** (question 6): off until somebody turns it on in My account. Face, finger or the code of the phone, asked by the phone itself; the app never sees
  them. Shut at each start and after 5 minutes away; the server's setting may make that shorter, never longer. Only the owner of the phone can turn it on or
  off. Whoever cannot answer may sign out, which shows nothing. It keeps the pages from somebody who holds the open phone; it is not a second encryption.
- **Rooted phone** (question 7): the app looks for the usual traces and tells the person; it does not block. The admin's setting "nothing personal"
  signs the person out there and puts an explanation in place of the sign-in form. Whoever opened a phone can also hide it, so this is a hint, no proof.
- **Trap**: three addresses the app names and never calls. They answer with made-up records and slower each time; from the third call on that caller gets
  429 for 15 minutes. Caller means address, agent, token and device number together, because many phones share one address. A browser is written to the log but
  never shut out, or any web page could shut its visitors out.
- **Counts**: opened, call failed, crashed, update shown, rooted. A kind and a number, sent only while the admin's switch is on (it is off). Pages are not
  counted yet: that needs the person's yes (question 11) and the privacy page of step 7.
- **Checks in `make mobile-check` and the build**: a permission that is not on the list, plain http, a backup, or a door open to other apps fails the build.

## Looked at on the iPhone simulator
Turning the lock on with the right face; a wrong face; the locked start; unlocking; signing out from the locked page; the warning of a rooted phone (with a
build that claimed to be one, not kept); light, dark and very large text. After a sign-in the app's folder held no name, email, token or opened condition.

## Not proved
- Android: written, never compiled. The lock, the rooted check and the hidden picture need a first run there.
- A real iPhone, and a really jailbroken one.
- `TRUSTED_PROXIES` must be 1 once nginx stands before the server, or the limits count nginx as everybody.
- Left out on purpose: certificate pinning, Play Integrity and App Attest (step 7 or later).
- The key to the store on the "too old" page comes with step 7, when there is an address for it.
