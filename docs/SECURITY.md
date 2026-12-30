# Security

Last checked: 2026-12-26, on commit-level code and a local Supabase. **No hosted server exists
yet**, so everything that depends on the hosting is listed under "Not proven".

This check was made by the same team (an AI) that wrote the code. It is not an independent
penetration test. Get one before the product holds the data of many customers.

## How it was checked

- Every SQL function that a client can call, every edge function, the public pages and the app
  were read again with one question: what can a stranger, a member of another workspace, a removed
  member or a hostile email, calendar or web page do here?
- `supabase/tests` signs in as different people and tries to reach what is not theirs. It also fails
  when a table has no row-level security or when a function is open to visitors that is not on a list.
- `node supabase/e2e/journey.js` runs the real pages with the headers of `app/web/vercel.json`; a
  breach of the content security policy fails the walk.
- `tool/known_problems.py` asks osv.dev about all 203 packages in the lock files, also in CI: none
  has a known problem on the date above.
- The whole Git history was searched for keys: none found.

## OWASP Top 10 for the web (2025)

| Risk | What stands against it | State |
|---|---|---|
| A01 Broken access control | Row-level security on every table; writes go through functions that check the role; records point only at records of their own workspace; links for clients are long random keys; other sites are fetched only at public addresses | Tested between workspaces and roles. Findings 1-8 below are fixed |
| A02 Security misconfiguration | Content security policy, no framing except the lead form, `nosniff`, no referrer to other sites, limited browser permissions; settings of the login service are in `supabase/config.jsonc` | Tested on the local machine. The hosted project must get the same settings; the key check of the setup guide compares what it can see |
| A03 Supply chain | Lock files, pinned CI actions, a check for known problems in CI, no script from another host except the payment page (Paddle) and the check against robots (Cloudflare) | In place |
| A04 Cryptographic failures | HTTPS only; keys of links from the random generator of the database; keys of the API are kept as hashes; card data never reaches us | In place. The local database of the app is not encrypted beyond what the phone does, see "Accepted risks" |
| A05 Injection | Parameters in SQL everywhere; pages build elements, never HTML from text; emails and pages escape; values in spreadsheets are made safe; text from strangers goes to the AI marked as data, and the AI has no tool that changes anything | Tested, also with hostile texts |
| A06 Insecure design | The limits of Autopilot are rules in the database, not in the app; first emails to strangers are reviewed; daily limits for sending, imports, invitations, the API and the AI | Tested |
| A07 Authentication failures | Codes by email that live 15 minutes, passwords from 10 characters, two-step verification, sessions that can be ended at once, a fresh sign-in before dangerous steps, a code from both addresses to change the email | Walked in a browser. The check for leaked passwords needs a paid Supabase plan |
| A08 Integrity failures | Webhooks of payment, mail and stores are verified by signature and applied once; outgoing webhooks are signed; signed contracts keep a fingerprint of their text | Tested with made-up messages, not with the real services |
| A09 Logging and alerting | Team actions, staff actions and changes are in logs that nobody can edit; unexpected errors of the functions reach the staff panel, without contents | Tested. Alerts to a phone or mailbox of the owner come with deployment |
| A10 Exceptional conditions | Bodies have a size limit; a reader of calendars stops after a number of steps; when a check fails the answer is no; one broken record does not stop the others | Tested with hostile files |

## OWASP Mobile Top 10 (2024)

| Risk | What stands against it | State |
|---|---|---|
| M1 Credential usage | The app holds only the publishable key; the session is in the keystore of the phone | Read and tested in code, not on a real phone |
| M2 Supply chain | As A03 | In place |
| M3 Authentication and authorization | Every right is checked on the server; the app only hides what would be refused | Tested |
| M4 Input and output | Links and texts from other apps only fill a form that the person then saves | Tested |
| M5 Communication | HTTPS; plain HTTP is not allowed by the platforms' defaults. Certificates are not pinned | In place |
| M6 Privacy | No analytics, no advertising, no contacts or location; error reports carry no contents; export and deletion | In place |
| M7 Binary protection | Nothing in the app is secret. Release builds are compiled; names are not hidden | Accepted |
| M8 Misconfiguration | One exported activity besides the launcher, for shared text; no backup and no transfer of data between phones | Read; not run on a phone |
| M9 Data storage | The local database is in the private folder of the app and is removed on signing out | Tested in code |
| M10 Cryptography | None of our own | - |

## Findings of the review and what was done

No finding let a stranger read a workspace. All are fixed in the code; the number of the
migration is 27 unless said otherwise. The tests are in `supabase/tests/hardening_test.sql` and
with each function.

| # | Finding | Weight | Fix |
|---|---|---|---|
| 1 | A member with their own client could put another site into the links of emails to clients | High | The address of the site is a setting of the server (`site_url`) |
| 2 | Invitations of a removed admin stayed good, so they could come back | High | They end with the role, and are checked again when used |
| 3 | A calendar file made for it could keep the reader busy for hours | High | Steps are counted and the reader stops; tries are counted before reading |
| 4 | Answers of the AI that are stopped were free, so somebody could use it without limit | High | The cost is counted; only the first ten a month are given back |
| 5 | Changing the address on a lead made a stranger look like somebody who wrote first | Medium | The address that wrote is kept apart, where members cannot write |
| 6 | An answer through a link proved an address to which nothing had been sent | Medium | Only an email that was sent, or a code, proves it |
| 7 | An email with a false sender was treated as a reply of the client | Medium | It is kept with the mark "Sender not confirmed", proves nothing and is not forwarded |
| 8 | The history of a colleague's private template was readable; a few functions took ids of other workspaces | Medium | The template decides; the workspace is part of each lookup and of the foreign keys |
| 9 | Names of visitors could carry a link into our emails | Medium | Names with a link are refused; other words in our emails cannot become links |
| 10 | An account that is being deleted could begin a new workspace that then stayed | Medium | Refused; a workspace that nobody can open is removed with its account |
| 11 | "It was not me" on a booking, taken back, also lifted an older "do not email me" | Medium | It lifts only its own |
| 12 | Purchases of the test shops would have counted as real | Medium | Only with `STORES_SANDBOX=true` |
| 13 | An invoice that sends itself could be moved or redirected by a member after an admin approved it | Low | Each such change asks an admin again |
| 14 | A form or an email could be very large; one line of a mail header could take very long to read | Low | Limits on bytes; the reader works in one pass |
| 15 | Emails of the app were kept forever; two imports at once could pass the daily limit; the campaign of a page passed other parameters on | Low | Kept 30 days; one after the other; only the campaign |

## Added in Phase 8

- `public.service_state` answers anybody, but only with the names of parts that are behind, no numbers.
- The settings of a server are one repository secret. Who may change workflows in the repository can read
  it: keep the repository private and give write access to nobody who does not need it.
- Backups are encrypted (AES-256) and kept 30 days. The password follows from `OWN_SECRET`.
- Tools give each program only the keys it needs, write them to files only the user may read, and
  delete those afterwards.

- With `GROK_API_KEY` and no key for Claude the text of leads goes to xAI. The legal drafts name Anthropic only, so
  this is for test servers with made-up leads.

## Accepted risks

- **The local database on a phone is not encrypted by us.** Android and iOS encrypt the storage of
  a locked phone. Somebody with an unlocked, rooted phone can read it.
- **In a browser the session is in the storage of the site.** A script that runs in our page could
  read it. That is why no other script is allowed there and access tokens live 15 minutes.
- **`style-src 'unsafe-inline'`**: Flutter writes styles into the page. Styles cannot read data here,
  as pictures from other sites are the only thing they could load.
- **Pictures from any HTTPS site** are allowed, for logos.
- **Whoever has the link of a document can read it.** Signing can ask for a code by email, and a
  link can be ended.

## Not proven

- That the address of a visitor (`cf-connecting-ip`, `x-forwarded-for`) cannot be made up on hosted
  Supabase. The limits per visitor of forms and bookings depend on it. To check on the first deployment.
- The real messages of Paddle, the App Store, Google Play, Resend and Cloudflare. The code follows
  their documentation.
- The limits of the login service on the hosted project, and its emails.
- The app on a real phone and on iOS.
- Load by many people at once.

## Reporting a problem

Before the launch: a mailbox for security reports and `/.well-known/security.txt`, once the owner
has a domain.
