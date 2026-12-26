# Architecture

## The parts

```
 phone app / web app (Flutter)          pages without Flutter (forms, booking, documents, staff)
        │  local database (drift)                     │
        │  sync                                       │
        ▼                                             ▼
 Supabase: Auth ── Postgres (all rules, RLS, timers) ── Edge Functions
                                                        │
             Anthropic · Resend · Paddle · RevenueCat · Slack · Telegram · push · calendars
```

| Part | Does | Why there |
|---|---|---|
| Postgres | Holds the data and every rule: who may do what, sending limits, plans, sequences, automations, numbering | One place that nobody can go around, tested with 1,400 checks |
| Edge Functions | Talk to the outside world. They hold the keys | Keys never reach an app |
| Flutter app | Shows, edits, works offline | One code for three platforms |
| Pages without Flutter | What a client of a user opens | Open at once on any phone, no 4 MB engine |
| `site/` | Website, help, legal texts | Search engines read it |

## The app

- `lib/core`: design, formats, addresses, local database, sync, platform. `lib/features/<name>` has
  `domain` (plain Dart), `data` (repositories with a real and a sample version) and `presentation`.
- State: Riverpod. Navigation: go_router. Local database: drift (SQLite; on the web WebAssembly).
- **Demo Mode** is the same app with sample repositories. It makes no network request.
- **Offline**: a change is written to the local database and to a queue, and shown at once. Sync sends
  the queue to `public.push_changes` and pulls what changed. Each change has an id, so sending it twice
  does nothing. When two people change the same record, fields are merged; the older value stays in
  `public.change_history`.

## The database

- Schema `public`: tables a signed-in person may read through row-level security, and functions they may
  call. Schema `private`: everything else, reachable only from functions.
- Every table has a `workspace_id` and a policy through `private.my_role(workspace)`. Columns are
  granted one by one. Tests try to read and write across workspaces.
- `public.check_request` runs before each request and refuses ended sessions and sessions that owe the
  second step of the sign-in.
- Timers (`pg_cron`) do due work: sequences, reminders, automations, leads, alerts, calendars, cleaning.
  They call the functions through `pg_net` with a shared secret from `private.server_settings`.
- Migrations only add. An older app and older functions keep working with a newer database.

## The functions

| Function | Job | Who may call it |
|---|---|---|
| `ai` | Drafts, summaries, reading, assistant. Streams answers, checks them against the person's profile, counts cost | Signed-in people |
| `mail` | Sends what the database releases, takes reports of Resend and answers of clients | Timer, Resend, email worker, links in emails |
| `papers` | Makes PDFs, shows a document to a client | Links with a key |
| `billing` | Paddle and RevenueCat | Signed-in people, signed webhooks |
| `leads` | Forms, webhooks, emails and job boards become leads, are read and scored | Links with a key, signed webhooks, timer |
| `api` | Public API and outgoing webhooks | API keys, timer |
| `alerts` | Push, Slack, Telegram | Timer, Telegram |
| `calendar` | Private calendar address, reads other calendars | Links with a key, timer |

Every webhook is checked by its signature and counted once.

## Text from outside

Job posts, emails and forms are data. They go to the model between marks, with an instruction that they
hold no orders. Reading has no tools, only a fixed form to fill. The assistant can propose an action;
it happens after a person presses a button that shows exactly what will happen. AI-written text
is sent only after a person approved that very text.

## Shared code

`packages/lead_engine` (scoring) and `packages/paper` (amounts, PDFs) are Dart and run in the app. The
same code is compiled to JavaScript for the functions. The SQL sums are tested with the same cases.

## Integrations and their stand-ins

Each integration sits behind an interface and is off without its key; the app then does not show it or
says what is missing. Tests use written answers of the services.
