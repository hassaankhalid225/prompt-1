# Progress

Last updated: 2026-12-26

Read this file and `CLAUDE.md` at the start of every session, then continue from "Next".

## Phase status

| Phase | Work | Status |
|---|---|---|
| 0 | Ideas, market, users, PRD, integrations, design direction | Done; gate passed 2026-12-25 |
| 1 | Repository, CI, architecture, design system, app shell, Demo Mode | Done; gate passed 2026-12-25 |
| 2 | Auth, workspaces, onboarding, database, offline sync | Done; gate passed 2026-12-26 |
| 3 | Lead capture, inbox, scoring, proposal studio | Done; gate passed 2026-12-26 |
| 4 | CRM, follow-ups, automation, calendar, email | Done; gate passed 2026-12-26 |
| 5 | Contracts, projects, invoices, client portal | Done; gate passed 2026-12-26 |
| 6 | Subscriptions, teams, analytics, assistant, admin | Done; gate passed 2026-12-26 |
| 7 | Remaining integrations, accessibility, performance, security | Done; gate passed 2026-12-26 |
| 8 | Landing page, store assets, deployment, handover | Everything that needs no account of the owner is done, 2026-12-26. Open: the real server, publishing, stores |

## Owner's change of direction (2026-12-24)

The owner said: build nothing in Urdu, target international customers, build a fully
automated system. Recorded word for word at the end of `docs/00_BRIEF.md` and as decisions 36
to 44. Every document is being brought into line with it.

## Done

- Project rules, progress log and decision log created. The owner's brief is kept in
  `docs/00_BRIEF.md`.
- Toolchain installed and checked in a cloud session with `tool/cloud_setup.sh`: Flutter
  3.50.4, Android SDK 36. A web (WebAssembly) build and an Android debug build both succeed.
- Phase 0A: five ideas researched and fact-checked, one chosen, audited (382 claims
  checked). `docs/01_IDEAS.md`, with a note on the change of direction.
- Research for market, users, integrations, payments, stack, backend, hosting and design is
  finished and fact-checked. Raw output and fact-checks are in `docs/research/raw/`.
- Decisions are recorded in `docs/DECISIONS.md`.
- Technical spikes run in a scratch folder (not in the repository): the planned package set
  resolves, generates code, passes analysis, builds for web with WebAssembly and builds an
  Android debug APK; the web build ran with cross-origin isolation in headless Chromium; a
  local Supabase stack starts with Docker.
- `docs/04_PRD.md` Part 1 (foundation) written, then rewritten for the new direction. Its
  section 6 defines Autopilot: what the app does by itself and what is never automatic.
- Three visual directions built, screenshotted and scored by two independent reviewers
  (`docs/design/explorations/`). Ink & Ember chosen (decision 45).

- Reference design board (`docs/design/reference/`, 22 frames) and `docs/06_DESIGN.md`. The
  known defects (score ledger, days left, pipeline counts) are fixed. The planned final
  independent review of the board did not run (usage limit); section 12 of `06_DESIGN.md`
  lists what is unchecked.
- `docs/prd/*.md`, `docs/02_MARKET.md`, `docs/03_USERS.md` and `docs/05_INTEGRATIONS.md`
  revised for the new direction and audited. `docs/04_PRD.md` Part 2 indexes the modules.

## Phase 1: what exists

- `/app`: design tokens and icons generated from the reference, shared components, the
  gallery (`/gallery`) and the text test page (`/gallery/text`), shared formats, one
  translation file, the shell at five window sizes.
- Demo Mode with one sample workspace: Welcome, Today, Leads (list, search, filter, detail
  with the score explained) and Pipeline. Read only. The appearance choice, reset and leave
  are in the demo menu.
- CI: checks and tests, web build, Android build and a run on an emulator.
- Moved out of Phase 1 by decision 60: see its list. It is work still to do.

## Next

0. Test server, begun 2026-12-28: the free Supabase project `tapish-staging-db` (`tqnybnfvuyhhjnzogaka`) exists
   and is **empty**: no migration, function or setting is on it. It is connected to the Vercel project
   `tapish-staging`, whose environment variables hold its keys (`vercel env pull`). Missing: a Supabase
   access token of the owner (they said they will give it later). With it:
   `tool/deploy.js staging`. A cloud session reaches databases over HTTPS only, not on port 5432, so
   `db push` may have to run from the workflow `deploy.yml`. Supabase's own mail sends 2 emails an hour and only to
   members of the project's team, so other people cannot sign up before Resend is there.
   Until then https://tapish-staging.vercel.app runs with accounts in memory (decision 295).
Phase 1 gate: CI run 51712992508 green (67 tests, web build, Android release build, and the
journey from Welcome to a lead, back and to the last pipeline stage on an Android 16
emulator). Not tested: iOS, a real phone.

Phase 2 gate: CI run 51863401684 green for commit bfb80b5 (tests, web build, Android build and
run on an emulator), and the database run 51863401897 (access and sync tests). Not tested: a
hosted Supabase project, iOS, a real phone, sign-in and sync on Android against a server.

Phase 3 gate: CI run 51874062272 green (tests, web build, Android build and run on an
emulator). A pasted job becomes a scored lead and a draft; without an AI key the draft is a
labelled sample. Not tested: real AI answers (no key), a hosted Supabase project, iOS, a real
phone.

Phase 4 gate: `supabase/e2e/sequence.ts` ran on a local Supabase: a person signs up, starts a
sequence of three emails and approves the first; the second goes by itself; a signed reply
arrives and the third never goes. The mail service in it is a stand-in, and days pass by moving
the time of the next step. 294 app tests, the sync and free-time tests against the real database
functions, the access tests and the mail function's tests pass; web and Android (debug) build.
Not tested: a real email (no Resend key or domain), the Cloudflare worker that takes replies in,
these screens in a browser against a Supabase project (the public pages were), a hosted
Supabase project, iOS, a real phone, a screen reader on the public pages.

Phase 5 gate: `supabase/e2e/journey.js` walked in a browser on a local Supabase, with the app for
the freelancer and the public pages for the client: new account, lead, proposal, the client
accepts, contract, the client signs, project, invoice, payment recorded, lead won. The same way
runs without a browser in `app/test_server/journey_test.dart`. 306 app tests, 17 tests against the
real database functions, 634 checks in SQL (`supabase/tests/run.sh`), the
tests of the three server functions and of `packages/paper` pass; `sequence.ts` passes; web and
Android (debug) build. Not tested: a real email, card payments (we take none ourselves; the user
adds a payment link), invoices in the law of any country, the contract texts by a lawyer, a hosted
Supabase project, iOS, a real phone, a screen reader on the public pages. The journey script is run
by hand, not by CI.

Phase 6 gate: on a local Supabase, with test payments, four walks passed in a browser one after
the other: `journey.js` (new account to paid invoice), `team.js` (two people in one workspace),
`plan.js` (buy, change, cancel and take up a plan again) and `staff.js` (help, support access,
features, suspension). All SQL files, 17 sync tests, 399 app tests and the tests of the four
functions pass; web and Android (debug) build. "Works in test mode" means our own stand-in for
the payment service: **no real sandbox of Paddle, Polar or RevenueCat was reached**, because
there is no account. On mobile the paid state and the plan pages are tested with widget tests
and the simulated store only. Not tested: a real AI answer, a real email, a hosted Supabase
project, iOS, a real phone.

1. Phase 6. Gate: "Paid access works on web and mobile in test mode". Modules: `docs/prd/`
   01 (plans, teams) and 06 (analytics, assistant, admin).

   - 6a, plans and billing: done (migration 14, function `billing`, `lib/features/billing`,
     `app/web/pay.html`). Checked in a browser on the local Supabase with test payments
     (`supabase/e2e/plan.js`): leave without paying, buy, move up, wait for a lower plan, call it
     off, cancel, resume. Paddle and RevenueCat are written from their documentation and tested
     with messages of our own making; no real message, payment or store was ever used. The phone
     store plays in tests only (`STORE_SIMULATED=true` for a build by hand).
   - 6b, team: done (migration 15, `lib/features/team`, decisions 175 to 183). Checked with two
     people in two browsers on the local Supabase (`supabase/e2e/team.js`): invited, joined from
     the link in the letter, a lead handed over, the notification, removed, own workspace after
     that. The invitation letter was read from the database, not from a real mailbox.
   - 6c, analytics: done (migration 16, `lib/features/analytics`, decisions 184 to 189). Nine
     reports, period and filters in the address, "what this number means" with its records, costs
     of finding work, CSV files. The sample data has 12 more closed leads and more hours, so that
     rates show. Not looked at in a browser with a server and real records of many months.
   - 6d, assistant: done (migration 17, `supabase/functions/ai/assistant.ts`,
     `lib/features/assistant`, decisions 190 to 197). Questions, records used, prepared changes
     that wait for a yes, history, ratings. Checked: SQL, Deno, app and `test_server` tests, and
     `journey.js` on the local Supabase with the sample assistant. **Not tested: an answer from
     the real AI**, because there is no key.
   - 6e, admin: done (migrations 18 and 19, `app/web/admin.html`, `lib/features/support`,
     decisions 198 to 207). The staff panel with 14 places, help and answers in the app, support
     access, audit log, feature switches, error reports of the app and the functions, "Report
     this" on the public pages. Checked with two browsers on the local Supabase
     (`supabase/e2e/staff.js`): both steps of signing in, every page, a limit, a message and its
     answer, access asked, given and ended, a feature switched off, a workspace suspended and
     restored. Its emails were only written to the queue. Not looked at on a phone.

2. Phase 2, for reference:
   - Migration 1: accounts, workspaces, roles, trial, onboarding, goals, profile, history.
   - Migration 2: leads, notes, conflicts, `push_changes` and `pull_changes`.
   - In the app: the device database and the sync engine (`lib/core/sync`), tested against a
     server in memory and against the real database functions.
   - Sign-in by email: create an account, code, link, password, reset, sign out
     (`lib/features/auth`). With no keys the app has the demo only;
     `--dart-define=SAMPLE_ACCOUNTS=true` gives sign-in without a server.
   - The workspace made at the first sign-in with its 21-day trial, and setup steps ONB-01 to
     ONB-03 (`lib/features/workspace`, `lib/features/onboarding`), checked in a browser on the
     local Supabase. After setup the leads open. The person's
     formats follow their region.
   - Real leads and notes that work offline (`lib/features/my_leads`): list, search, add, edit,
     stage, delete with undo. Sync with Supabase (`lib/features/sync`): SYNC-01, SYNC-02 without
     storage, SYNC-03, SYNC-04, and the choices of SYNC-07 on the rows of SYNC-02. Checked
     in a browser on the local Supabase: written offline, sent when back online, seen on a
     second device, opened while the server was away.
   - Migration 3: a conflict notice for each person, and a sign to other open devices. Checked
     with two browsers on the local Supabase: a new lead showed on the second one in 0.2
     seconds; an offline edit met another edit, both saw the notice, one restored their text.
     The wording for two different people is tested only with the server in memory, because
     nobody can invite a teammate before Phase 6.
   - Checked on a local Supabase (`supabase start`, settings in `supabase/config.jsonc`):
     both migrations, the web API as a signed-out, signed-in and foreign person, and the
     whole email sign-in in a browser with real emails in the local mailbox. That browser
     run was done by hand; CI does not repeat it yet.
   - Not yet: a hosted Supabase project; sign-in on Android against a server; Google and
     Apple; two-step verification; the device database on Android (the emulator in CI runs the demo
     only).
   - A sign-in that ran out keeps the changes on the device; another account cannot go on over
     them (`left_behind.dart`). Checked in a browser on the local Supabase with an expired
     token: sign-in screen, second account stopped, first account back, change on the server.
   - SYNC-06 web notices (`web_notices.dart`): new version (checked in a browser), storage
     cleared (widget test only), storage that is not kept and one tab only (no test: Chrome here
     offers better storage).

   Not built of SYNC-06: "You signed in as someone else in another tab", and a private window
   whose storage works until it closes (browsers do not tell a page that it is private).

   - Settings (`lib/features/settings`): list, account, security (password, sign out elsewhere),
     region and formats, appearance, sync, profile, workspace details, data (export, delete the
     account). Decision 88 lists what comes later. Migration 4 is the deletion of an account.
     Checked in a browser on the local Supabase: formats of a region and Undo, the ZIP of a
     workspace, a new password after a code, delete, sign in, keep. The hourly removal is
     scheduled there; that it removes after 30 days is checked in the database tests only.
     On a phone the export opens the share sheet; that has not been tried.

Live demo, updated after the Phase 6 gate: https://tapish-one.vercel.app (decision 86), put there by hand with
`app/tool/deploy_web.sh`; a push does not update it. Checked in Chromium on a phone and a
desktop size. It has sample data only: no sign-in and no sync.

Open: choose a daily exchange-rate feed in Phase 3 (a fixed table is used until then).

## Phase 7: steps

- 7a, leads that arrive by themselves: done 2026-12-26. Forms with a public page and a script for
  other websites, webhook, email, spreadsheet, held items, handing out to a team (decisions 208 to
  218). `supabase/e2e/arrive.js` passed on the local Supabase. The email went straight into the
  database there: the Cloudflare worker, real email and Turnstile have never run against the real
  services. The notice under a form gets its link when the legal pages exist (Phase 8).
- 7b, job boards: done 2026-12-26. Saved searches over Jobicy, Himalayas and Remote OK, suggestions
  with a score, strong matches as leads, closed listings (decisions 219 to 227).
  `supabase/e2e/boards.js` passed on the local Supabase with made-up listings; a search over the
  real listings of that day (1,300 of three boards) worked too. Not run: the hourly timer against
  the real boards on a hosted project.
- Found on the way and repaired: with a screen reader on, the second word typed into a list of words
  was lost in a browser.
- 7c, API keys, public API and outgoing webhooks: done 2026-12-26 (decisions 228 to 237).
  `supabase/tests/api_test.sql` (96 checks), 7 tests of the function `api`, and
  `supabase/e2e/program.js` on the local Supabase: a key, a lead and a client through the API, a
  signed event received over TLS, a failure sent again, a key revoked. Not run: an endpoint on the
  internet, Zapier or Make, and the timer on a hosted project.
- 7d, notifications: done 2026-12-26 (decisions 238 to 246). Settings per kind and channel (push,
  email, Slack or Telegram), quiet hours, daily digest, weekly summary, a page behind each optional
  email. Migration 23, function `alerts`. Checked with `supabase/tests/alerts_test.sql`, the tests of
  the function and `supabase/e2e/alerts.js` in a real browser. Not tried with a real push service,
  Slack, Telegram or Firebase: those need the owner's accounts.
- 7e, calendars, sharing, WhatsApp: done 2026-12-26 (decisions 247 to 254). Calendars elsewhere block
  bookings, a private address for other calendar apps, a calendar file for tasks, "Share" into the
  app on Android and in the installed web app, a WhatsApp button. Migration 24, function `calendar`.
  Checked with `supabase/tests/calendars_test.sql` (45 checks), 10 tests of the function and
  `supabase/e2e/calendars.js` on the local Supabase. Not tried: a real Google, Outlook or Apple
  calendar, the timer on a hosted project, sharing on a real phone. iPhone sharing is not built.
- Found on the way and repaired: the function `alerts` threw away the answers of the database when it
  ran with its real caller, so nothing would have been sent (its own tests used another caller). The
  walk `alerts.js` now runs the function for real.
- 7f, search, shortcuts, sign-in: done 2026-12-26 (decisions 255 to 264). Search over everything,
  commands and shortcuts, two-step verification with recovery codes, devices, change of email,
  Google and Apple sign-in when the owner adds keys. `supabase/e2e/security.js`. Not tried: a real
  authenticator app, Google, Apple.
- 7g, help, accessibility, speed, security: done 2026-12-26 (decisions 265 to 279). Articles, one test
  that checks every screen, axe on every page without Flutter (0 problems), content security policy,
  first visit 4.1 MB, `docs/SECURITY.md`, migration 27.

Phase 7 gate, 2026-12-26: 749 app tests, all SQL tests, 18 sync tests, 122 tests of the functions, and
twelve walks on the local Supabase with the release build for the web: journey, team, staff, security,
arrive, program, alerts, calendars, boards, guest, plan, and `sequence.ts`. The walks found two things
that no test had shown: the new security policy kept a chosen spreadsheet from being read, and the page
said nothing about it. Both are repaired. Android debug build made here; release build and emulator in
CI. Not tested: iOS, a real phone (so the start under 2 seconds and smooth scrolling are not
proven), a hosted server, any real outside service.

## Phase 8: steps

- 8a, website: done, **not published** (decisions 280, 281). `site/`: home, prices, help centre. Checked
  in a browser on phone and desktop, light and dark; axe finds nothing.
- 8b, legal: drafts of terms, privacy, refunds, data processing and deleting an account
  (`site/legal`, decisions 282, 283). **No lawyer has read them.** The app links to them with `LEGAL_SITE`.
- 8c, stores: pictures, icon, banner (`store/`), texts and answers to the forms (`docs/STORE.md`).
  Nothing was submitted.
- 8d, deployment: `tool/deploy.js`, `rollback.js`, `backup.sh`, `restore.sh`, `check_keys.js`,
  `watch.js` and their workflows, migration 28 (decisions 284 to 292). Tried: restore of the local
  database (all tables the same), the web part of deployment and rollback on the demo at Vercel, watch,
  a signed Android bundle with a throwaway key. Not tried: anything on a hosted Supabase, the backup of
  a hosted project, Codemagic.
- 8e, documents: `README.md`, `SETUP_FOR_OWNER.md`, `docs/ARCHITECTURE.md`, `API.md`, `OPERATIONS.md`,
  `LAUNCH_PLAN.md`, `HANDOVER.md`.
- iOS ran for the first time: release build without signing, and the walk through the demo on a
  simulator of GitHub's Mac (run 51960213608).

Found on the way and repaired: a new server would have stopped at migration 20, because the tests applied
each migration in a session of its own; `vercel rollback` without an address does nothing; after a
rollback Vercel does not put a new deployment online unless it is promoted.

Phase 8 gate, 2026-12-26, for what can be done without the owner's accounts: 750 app tests, 18 sync tests,
1,415 SQL checks, 122 tests of the functions, 13 walks on the local Supabase after the restore, web,
Android (signed bundle) and iOS builds. Cold start on GitHub's slow emulator: 5.1 s the first time, then
1.9 to 2.4 s; no proof for a phone. What is simulated or untried: `docs/HANDOVER.md`.

**The brief's "production web deployed" is not reached**: only the demo is online.

## Next

1. The owner does items 1 to 6 of `SETUP_FOR_OWNER.md`. Then: `tool/check_keys.js`, staging, production.
2. Publish the website after the owner's yes: `site/deploy.sh`.
3. With an AI key: `ai_evals`, then set the allowances of the plans.
4. Android closed test. iOS after Apple's payout to Pakistan is confirmed.
5. Small: the lead page has "Write a proposal" (text) and "New proposal" (document), which people may
   mix up; an iPhone share extension.

## Known issues

- iOS cannot be built in a Linux cloud session; `.github/workflows/ios.yml` builds it on GitHub’s Mac.
- Reddit, G2 and Capterra could not be opened during research, and nobody was interviewed.
  There is no first-hand evidence yet that users want to hand this work to an automatic
  system. The research was done for a Pakistan-first plan; the international case rests on
  the same review sites and on assumptions that are labelled as such.
- "Fully automated" has fixed limits (decision 40): the app never submits anything on a
  marketplace, never sends AI-written text without approval, and never sends cold or bulk
  messages.
- Payout from Apple to a Pakistani bank account is not confirmed. Paddle's approval of a
  Pakistan-based seller is not certain.
- Maven Central is unreliable from cloud sessions; `tool/cloud_setup.sh` routes Gradle
  through Google's mirror.
- The app has not been run on a real phone yet.
- The repository is public. The owner was told on 2026-12-25.
