# Tapish

A "lead to paid" system for freelancers and small agencies: leads arrive from any source, are scored
with plain reasons, get an honest proposal draft, are followed up, and end in a signed contract and a
paid invoice. One Flutter app for Android, iOS and the web, with a Supabase backend.

**Try it:** <https://tapish-one.vercel.app> (sample data, no account needed).

## State

The product is built and tested on local servers. No server for real customers exists yet: that needs
accounts and keys of the owner (`SETUP_FOR_OWNER.md`). What was never tried for real is listed in
`docs/HANDOVER.md`.

## Where things are

| Folder | What |
|---|---|
| `app/` | The Flutter app, and the pages without Flutter in `app/web` (booking, forms, documents, staff panel) |
| `packages/` | Code that the app and the server share: scoring of leads, amounts and PDFs |
| `supabase/` | Database migrations and tests, Edge Functions, walks through the whole system (`e2e`) |
| `site/` | The public website, help centre and legal drafts, a small static site |
| `store/` | Pictures for the app stores and the scripts that take them |
| `tool/` | Deployment, rollback, backup, restore, key check |
| `ai_evals/` | The set that measures drafting and reading by the AI |
| `docs/` | Research, requirements, design, decisions, operations |

## Start

```
tool/cloud_setup.sh            # a fresh Linux machine; or install Flutter 3.50.4 yourself
cd app && flutter pub get
flutter run -d chrome          # Demo Mode, no key needed
flutter test
```

The database tests need Postgres 16: `supabase/tests/run.sh`. Every other command is in `CLAUDE.md`.

## Read next

- `docs/ARCHITECTURE.md`: how it fits together
- `docs/API.md`: the public API, webhooks and the functions
- `docs/OPERATIONS.md`: put it online, go back, back up, restore, what to do when it breaks
- `docs/SECURITY.md`: how it was checked and which risks remain
- `docs/STORE.md`: texts and forms for Google Play and the App Store
- `docs/LAUNCH_PLAN.md`: the first 100 users
- `docs/DECISIONS.md`: every choice with its reason

## Rules

No scraping, no login automation, no bids sent by the app, no unsolicited bulk messages. AI runs on the
server only. No secret belongs into this repository.
