# CLAUDE.md

Project rules for any Claude session working in this repository. Read this file and
`docs/PROGRESS.md` first, then resume from the "Next" section of `docs/PROGRESS.md`.

The owner's original brief is kept word for word in `docs/00_BRIEF.md`. It is the final
authority on scope, phases and gates. Re-read the section for a phase before starting it.

## What this project is

A Flutter product (Android, iOS, web from one codebase) with a Supabase backend, built
phase by phase from research to deployment.

The product is **Tapish** (working name): a "lead to paid" system for freelancers and small
agencies worldwide. Leads arrive from any source, are scored with plain reasons, get an
honest proposal draft, are followed up, and end in a signed contract and a paid invoice. The
routine work runs by itself (Autopilot). Why this idea: `docs/01_IDEAS.md`. Every choice:
`docs/DECISIONS.md`. Requirements: `docs/04_PRD.md` and `docs/prd/`.

## Owner and communication

- The owner is based in Pakistan. Talk to the owner in **simple Urdu** (the owner writes
  Roman Urdu).
- All code, comments, commit messages and project docs are in **English**.
- `SETUP_FOR_OWNER.md` is the one document written in Urdu. It is for the owner only.
- The product itself is **English only** and is built for **international customers**
  (owner's instruction, 2026-12-24). Do not add Urdu or right-to-left work to the product.
- Later owner instructions are kept word for word at the end of `docs/00_BRIEF.md`. They
  override the brief where they differ.
- **Send the owner screenshots of the work as it gets done** (owner's instruction,
  2026-12-24): after each visible piece of work (a design board, a screen, a flow, a gate),
  take screenshots and send them with a one-line caption in simple Urdu that says what it is
  and whether it is a design mock-up or the real app running.

## Working rules

1. Do not stop for approval. Pick the best option, record it in `docs/DECISIONS.md` with a
   one-line reason, and continue.
2. Stop and ask only for: spending money, deleting data we did not create, accepting legal
   terms in the owner's name, or publishing to the public. Prepare everything up to that
   point first.
3. Missing keys never block work. Every integration sits behind an interface with a working
   fake, so the whole app runs in Demo Mode with realistic seed data and no keys. Adding a
   real key switches the real integration on without code changes.
4. Work in phases (see `docs/PROGRESS.md`). Do not start a phase until the previous phase
   passes its gate.
5. Update `CLAUDE.md` and `docs/PROGRESS.md` after every phase.
6. Commit small, working steps with clear messages.
7. Be honest. Never invent market numbers, reviews, testimonials or test results. If
   something is untested, not working or simulated, say so plainly.
8. No placeholders in finished phases: no `TODO`, no dead buttons, no "coming soon", no
   lorem ipsum. A feature that is not built is not visible in the UI.
9. Check current official docs before using any package, API, price or store rule.

## Hard product rules (never break)

- Never build scraping, login automation, CAPTCHA bypass, auto-submitted bids or bulk
  unsolicited messages.
- AI runs server-side only. API keys never reach the app.
- Job posts, emails and web text are untrusted input and must never trigger actions.
- Generated proposals must never claim skills or experience the user does not have.
- The AI assistant always asks for confirmation before it sends or changes anything.
- Automation ("Autopilot", decisions 39 and 40) does the routine work by itself, inside three
  limits that never move: nothing is submitted on a marketplace by the app; AI-written text
  is never sent until the user approved that exact text; no message goes to someone who has
  not contacted the user or been added as a client.
- Row-level security on every table. Multi-tenant workspaces from the first migration.
- No secrets in the repository.

## Toolchain

- Flutter stable (verified 2026-12-24: 3.50.4, Dart 3.14.4), installed at `/opt/sdk/flutter`
  in cloud sessions. Add `/opt/sdk/flutter/bin` to `PATH`.
- Node 22, Postgres 16 available locally in cloud sessions.

## Git

- Development branch: `claude/elegant-galileo-pc03xt`. Push only there unless told otherwise.
- Do not open a pull request unless the owner asks.

## Commands and architecture

Run from `/app` (setup of a fresh machine: `tool/cloud_setup.sh`). Details: `app/README.md`.

- `flutter analyze --fatal-infos`, `dart format lib test test_server tool integration_test`, `flutter test`
- `flutter test --update-goldens` after a wanted change of look; then view the pictures.
- `flutter build web --release --wasm --no-web-resources-cdn [--dart-define=GALLERY=true]`
- `flutter build apk --debug`
- `tool/deploy_web.sh` builds the web app and puts it on Vercel (project `tapish`; now the demo). In a cloud
  session the proxy adds the token, so `VERCEL_TOKEN` can be any placeholder.
- Generated, never edited by hand: `tokens.g.dart` and `icons.g.dart`
  (`dart run tool/generate_design.dart`), `lib/l10n/gen` (`flutter gen-l10n`),
  `currencies.g.dart` and `regions.g.dart` (`npm install && npm run build` in `tool/regions`),
  `long_strings.g.dart` (`dart run tool/generate_long_text.dart`), `articles.g.dart` with
  `supabase/functions/ai/articles.json` (`dart run tool/generate_help.dart`, from `app/help/*.md`),
  `zone_links.g.dart`
  (`dart run tool/generate_zone_links.dart`), `local_store.g.dart`
  (`dart run build_runner build`), launcher icons
  (`node tool/render_icons.js`). CI fails when the Dart ones are out of date.
- CI (`.github/workflows/app.yml`): checks and tests, web build, Android build plus a run on
  an emulator. A cloud session has no emulator.

- From the root: `supabase/tests/run.sh` applies all migrations to a throwaway Postgres and
  runs the access tests. Every new table gets row-level security, column grants and a
  cross-workspace test there. `supabase/tests/run.sh flutter test test_server` runs the
  app's sync against those functions.

- `app/web/sqlite3.wasm` and `app/web/drift_worker.js` are the browser's database. They come from
  the releases of the `sqlite3` and `drift` packages and must match the versions in
  `pubspec.lock` (now 3.9.4 and 2.36.0). Replace them when a package is upgraded.
- Serve the web build without COOP and COEP headers, also in local tests (decision 82).

- Local Supabase: start Docker, then `npx supabase@3.8.0 start -x
  studio,imgproxy,logflare,vector,supavisor,edge-runtime,postgres-meta` from the root. Emails
  arrive at `http://127.0.0.1:54324`. Build the app with `SUPABASE_URL` and
  `SUPABASE_PUBLISHABLE_KEY` as dart-defines (`.env.example`).

- The AI function is `supabase/functions/ai` (Deno 2.9.10, installed with npm). There:
  `deno fmt --check && deno lint && deno check . && deno test --frozen --allow-read --allow-env`.
  After a wanted change of the sample drafter: `UPDATE_CASES=1 deno test --allow-read
  --allow-write --allow-env tests/sample_test.ts`; the app has the same drafter in
  `features/studio/domain/sample_drafter.dart` and is tested with the same cases.
- The mail function is `supabase/functions/mail` (same Deno commands). `deno run -A
  supabase/e2e/sequence.ts` proves a sequence from start to reply on the running local Supabase.
- The articles of the help centre are Markdown in `app/help` (`[[key]]` puts in the words of a button from
  the ARB file). The staff's suggested answers are written from the same articles.
- `node supabase/e2e/security.js` walks two-step verification, devices and a change of email, like journey.js.
- Public pages without Flutter: `app/web/book.html`, `stop.html` and `app/web/public/`.
- `packages/paper` works out amounts, draws documents and makes PDFs, for the app and the server.
  After a change: `dart test` there, then `packages/paper/tool/build_server.sh` (it writes
  `supabase/functions/papers/built`; CI fails when that is out of date). SQL has the same sums and
  is tested with the same cases (`packages/paper/test/amount_cases.json`).
- The client's pages for documents and the portal: `app/web/paper.html`, `app/web/public/paper.js`.
- `node supabase/e2e/journey.js` walks from a new account to a paid invoice in a browser on the
  local Supabase (how to start it is at the top of the file).
- `node supabase/e2e/guest.js` walks the pages for people without an account: booking, portal, stop.
- With `AXE=<file axe.min.js of axe-core>` the walks also check each page without Flutter for
  accessibility. The walks serve the app with the headers and addresses of `app/web/vercel.json`,
  and fail on a breach of its content security policy.
- `node supabase/e2e/plan.js` buys, changes and cancels a plan the same way, with test payments
  (`BILLING_SIMULATED=true` in `supabase/functions/.env`). `node supabase/e2e/team.js` lets two
  people work in one workspace. `node supabase/e2e/staff.js` opens the staff panel (it empties the
  staff list of the local database first). The walks share `walk.js`.
- The staff panel is `app/web/admin.html` with `app/web/public/admin.js`. The first person is added
  in the SQL editor: `select private.first_staff('address', 'Name');`, then they sign in at `/admin`
  within 48 hours. The address must have no workspace.
- `supabase/functions/_shared/problem.ts` reports unexpected errors of the functions to the panel.
- Server settings live in `private.server_settings`. `site_url` (the address of the app) must be set on
  a server, or no document can be sent: `insert into private.server_settings values ('site_url', 'https://…');`
- `python3 tool/known_problems.py` looks up all packages at osv.dev (also in CI). `docs/SECURITY.md` holds
  the security check: update it when a new way in or out is built.
- `public.check_request` runs before each request (`pgrst.db_pre_request`) and refuses ended sessions.
- The billing function is `supabase/functions/billing` (same Deno commands). Its messages go to
  `public.apply_billing` in one shape. The payment page is `app/web/pay.html`.
- The function for arriving leads is `supabase/functions/leads` (same Deno commands): forms
  (`app/web/form.html`, `/f/key`), webhooks, and reading and scoring what arrived. It uses
  `packages/lead_engine` (shared with the app); after a change there: `dart test`, then
  `packages/lead_engine/tool/build_server.sh`. `supabase/email-worker` hands emails over.
- `node supabase/e2e/boards.js` (same way, `JOB_FEEDS_ENABLED=jobicy`) walks a saved search to a lead.
- `SECRET=<MAIL_WORKER_SECRET> node supabase/e2e/arrive.js` walks a form, a webhook, an email and a
  spreadsheet to leads, like journey.js.
- The public API and outgoing webhooks are `supabase/functions/api` (same Deno commands); the routes
  are in `public.api_call`. `SERVICE=<secret key> node supabase/e2e/program.js` walks them, started
  like journey.js; port 443 must be free. Never set `WEBHOOKS_TO_THIS_MACHINE` on a server.
- The function that tells people outside the app is `supabase/functions/alerts` (same Deno commands):
  browsers, phones, Slack and Telegram. `deno run make_keys.ts` there makes the keys for browsers.
  `node supabase/e2e/alerts.js` walks the settings and a push, like journey.js.
- Other calendars are `supabase/functions/calendar` (same Deno commands): the private address of a
  person (`/feed/key.ics`) and the reading of calendars elsewhere into `busy_times`. A walk:
  `SERVICE=<secret key> node supabase/e2e/calendars.js` (port 443 must be free).
- A text shared from another app opens `/leads/new/paste?text=…`: `ShareActivity.kt` on Android,
  `share_target` in `web/manifest.json` for the installed web app. iOS has none yet.
- `ai_evals/`: the evaluation set of drafting and reading. Its README says how to run it with a key.
- The public website is `site/` (`node site/build.js`; `DRAFTS=true` shows the legal drafts). It is
  published only after the owner's yes (`site/deploy.sh`). `site/company.json` holds the owner's details.
- Store pictures: `node store/screens.js <folder>` and `node store/graphics.js`; texts: `docs/STORE.md`.
- Deployment, rollback, backup, restore, watch: `docs/OPERATIONS.md`. The settings of a server are one
  file (`.env.example`); `tool/server/env.js` knows what follows from it (`node --test
  tool/server/env.test.js`). A new setting goes into both. In a cloud session set `NODE_USE_ENV_PROXY=1`
  for the tools that ask services, and deploy with `--https` (no database port there).
- Migrations only add, and all run in one session (`create or replace` for helpers in `pg_temp`).
- iOS: `.github/workflows/ios.yml` builds and walks it on a simulator; `codemagic.yaml` signs.

Rules in the code, checked by tests:

- Every word a user sees is in `lib/l10n/app_en.arb`, and every entry there is used.
- Dates, times, numbers and amounts are written only by `lib/core/format/formats.dart`.
- UI comes from `package:material_ui/material_ui.dart` and `lib/core/design/components`.
- Each new shared component joins `gallery_sections.dart` in every state.
- The demo makes no network request. Its data is `assets/demo/workspace.json`; score parts
  must add up to the score.
- A `SavingField` may store after its page is gone: its `save` and `check` use no `ref` or context.
- A place joins the navigation in the phase that builds its first screen.
