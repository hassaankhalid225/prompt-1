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

0. Test server: **online since 2026-12-30** at https://tapish-staging.vercel.app, on the free Supabase project
   `tapish-staging-db` (`tqnybnfvuyhhjnzogaka`). All 28 migrations, the 8 functions and the settings of the
   sign-in are on it. Checked there in a browser: sign-in with a password, a lead, reload, the same lead in
   a second browser, the proposal page; no failed request. The person of the test was deleted.
   - From a cloud session: `NODE_USE_ENV_PROXY=1 node tool/deploy.js staging <file> --https`. The file is not in the
     repository; its values, `OWN_SECRET` too, are environment variables of the Vercel project `tapish-staging`
     (`SUPABASE_PLAN=free`; the tokens are added by the proxy, so placeholders do).
   - No Resend: Supabase sends plain emails with a link (no code), 2 an hour, only to members of the project's team.
     That link signs in (tried on the local Supabase with the same plain email, not with a real mailbox).
     Other people can be added in the Supabase dashboard (Authentication, Users, with a password).
   - No AI key yet: sample drafts. The owner may set `GROK_API_KEY` first (decision 298). `grok.ts` was written from
     the documentation. On 2026-12-31 the server asked xAI with the owner's first key and xAI refused the key
     (`400 key` in `private.ai_log`), so **no real answer of Grok was seen yet**. Before customers: only the
     key for Claude, ask for the AI permission again (it named xAI), and remove the key for Grok. No payments. Not walked there: documents, portal, booking, plans, team.
   - A free project sleeps after a week without use.
   - The first sign-in of a new person asks the server six times one after the other: 7 to over 14 seconds from
     this cloud session, far from Mumbai (about 1 second a request). Not measured from Pakistan. To do before
     customers far from the server come: ask together what does not depend on each other.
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
