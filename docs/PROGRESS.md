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
| 7 | Remaining integrations, Urdu, accessibility, performance, security | Not started |
| 8 | Landing page, store assets, deployment, handover | Not started |

## Done

- Project rules, progress log and decision log created.
- Toolchain installed and checked in a cloud session with `tool/cloud_setup.sh`: Flutter
  3.50.4, Android SDK 36. A web (WebAssembly) build and an Android debug build both succeed.
- Phase 0A: five ideas researched and fact-checked, one chosen. See `docs/01_IDEAS.md`.
- Research for market, users, integrations, payments, stack, backend, hosting and design is
  finished and fact-checked. Raw output and fact-checks are in `docs/research/raw/`.
- Decisions 1 to 35 recorded in `docs/DECISIONS.md` (idea, positioning, name, pricing,
  billing, capture, email, AI, sync, Urdu typography and more).
- Technical spikes run in a scratch folder (not in the repository):
  - The planned package set resolves, generates code, passes analysis, builds for web with
    WebAssembly and builds an Android debug APK.
  - In headless Chromium the web build ran with cross-origin isolation, the local database
    used its fastest storage mode, and Supabase initialised.
  - A local Supabase stack starts in the cloud session with Docker.
  - Urdu: Flutter web shapes Noto Nastaliq Urdu correctly. The `pdf` package joins Noto
    Naskh Arabic correctly but cannot shape Nastaliq. Evidence is in `docs/design/evidence/`.
- `docs/04_PRD.md` Part 1 (foundation) written.

## In progress

- `docs/02_MARKET.md`, `docs/03_USERS.md`, `docs/05_INTEGRATIONS.md`: being written from
  the research, each followed by an independent audit against the raw files.
- `docs/prd/*.md`: six module files being written, then audited for consistency, safety
  rules and scope coverage.
- `docs/design/explorations/`: three visual directions built as static boards with
  screenshots, to be scored and one chosen for `docs/06_DESIGN.md`.

## Next

1. Review the audited documents. Apply decision 32 (job-board feeds) to the PRD module on
   leads. Add the module index to `docs/04_PRD.md` Part 2.
2. Look at the three design boards, pick one, write `docs/06_DESIGN.md`.
3. Phase 0 gate: every document complete with sources linked; update this file and
   `CLAUDE.md`; commit and push; send the owner a five-line summary in Urdu.
4. Start Phase 1.

## Known issues

- iOS cannot be built in a Linux cloud session. It needs a Mac or a hosted macOS runner.
- Reddit, G2 and Capterra could not be opened during research, and nobody was interviewed.
  There is no first-hand evidence from Pakistani freelancers yet.
- Payout from Apple to a Pakistani bank account is not confirmed. Paddle's approval of a
  Pakistan-based seller is not certain.
- Maven Central is unreliable from cloud sessions; `tool/cloud_setup.sh` routes Gradle
  through Google's mirror.
- The app has not been run on a real phone or an emulator yet.
