# Progress

Last updated: 2026-12-24

Read this file and `CLAUDE.md` at the start of every session, then continue from "Next".

## Phase status

| Phase | Work | Status |
|---|---|---|
| 0 | Ideas, market, users, PRD, integrations, design direction | In progress |
| 1 | Repository, CI, architecture, design system, app shell, Demo Mode | Not started |
| 2 | Auth, workspaces, onboarding, database, offline sync | Not started |
| 3 | Lead capture, inbox, scoring, proposal studio | Not started |
| 4 | CRM, follow-ups, automation, calendar, email | Not started |
| 5 | Contracts, projects, invoices, client portal | Not started |
| 6 | Subscriptions, teams, analytics, assistant, admin | Not started |
| 7 | Remaining integrations, accessibility, performance, security | Not started |
| 8 | Landing page, store assets, deployment, handover | Not started |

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
- Decisions 1 to 45 recorded in `docs/DECISIONS.md`.
- Technical spikes run in a scratch folder (not in the repository): the planned package set
  resolves, generates code, passes analysis, builds for web with WebAssembly and builds an
  Android debug APK; the web build ran with cross-origin isolation in headless Chromium; a
  local Supabase stack starts with Docker.
- `docs/04_PRD.md` Part 1 (foundation) written, then rewritten for the new direction. Its
  section 6 defines Autopilot: what the app does by itself and what is never automatic.
- Three visual directions built, screenshotted and scored by two independent reviewers
  (`docs/design/explorations/`). Ink & Ember chosen (decision 45).

## In progress

- `docs/design/reference/` and `docs/06_DESIGN.md`: the chosen direction rebuilt with the
  reviewers' fixes and the Autopilot screens, critiqued, fixed, then written up and audited.
- `docs/prd/*.md`: six module files. Written for the old direction; each is then revised for
  English only, international customers and Autopilot, and the set is audited for
  consistency, safety rules and scope coverage.
- `docs/02_MARKET.md`, `docs/03_USERS.md`, `docs/05_INTEGRATIONS.md`: written and
  fact-checked for the old direction; each is then revised for the new one and audited again.

## Next

1. Done: the PRD modules are revised, audited and indexed in `docs/04_PRD.md` Part 2, and the
   market, users and integrations documents are revised and audited. Open: choose a daily
   exchange-rate feed in Phase 3 (a fixed table is used until then).
2. Review the reference design board and `docs/06_DESIGN.md`. Known defect to fix in that
   review: the "why" ledger on the board uses sample data that does not follow the scoring
   model in `docs/prd/02_leads_inbox_scoring.md` (it shows a base of 10 and parts above their
   weights). The model is six parts (Budget fit 25, Skill fit 25, Client quality 20, Clarity
   of scope 10, Timing and freshness 10, Relationship 10) minus red flags, with no base.
   Two smaller defects seen in the first frames: the client proposal says "7 days left" for a
   date that is 4 days away, and the pipeline counts differ between the tablet frame (9 leads)
   and the desktop sidebar (5). Sample data must be one set across all frames.
3. Phase 0 gate: every document complete with sources linked; update this file and
   `CLAUDE.md`; commit and push; send the owner a five-line summary in Urdu.
4. Start Phase 1.

## Known issues

- iOS cannot be built in a Linux cloud session. It needs a Mac or a hosted macOS runner.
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
- The app has not been run on a real phone or an emulator yet.
