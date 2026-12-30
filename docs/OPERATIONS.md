# Operations

How to put Tapish online, go back, back up, restore, and what to do when something breaks. Tried here:
the restore, the key check, the watch, the signed Android bundle, and deployment and rollback of the web
app on the demo. The deployment to a hosted Supabase was done on staging on 2026-12-30 (with `--https`).
**Not tried yet: `db push` over the database port, the workflow on GitHub with real keys, backup, restore and the
rollback of functions on a hosted Supabase.** Try them on staging first.

## Servers

| | Development | Staging | Production |
|---|---|---|---|
| Supabase | Local, with Docker | A project of its own | A project of its own |
| Web | `flutter run` | Vercel project `tapish-staging` | Vercel project `tapish` |
| Settings | `.env.example` | Secret `STAGING_ENV` | Secret `PRODUCTION_ENV` |
| Goes online | – | By itself after green tests on the default branch | By hand |

The settings are one text, the filled-in `.env.example`, kept as a repository secret on GitHub and in a
password manager. (Environment secrets of GitHub need a paid plan in a private repository.)

## Before the first time

1. Make the settings: copy `.env.example` to `.env.production` (Git ignores it) and fill it in.
   `OWN_SECRET` is a long random word: `openssl rand -hex 24`.
2. `node tool/check_keys.js .env.production` says what is connected, missing or wrong.
3. Make the repository private. The backup before each change is kept with the run on GitHub.
4. GitHub, Settings, Secrets and variables, Actions: secret `PRODUCTION_ENV` with the whole text.

## Put it online

GitHub, Actions, **Deploy**, Run workflow, `production`. Or `node tool/deploy.js production .env.production`.
`--dry-run` only shows what would happen.

It checks the tests of this version, checks the keys, makes a backup, applies new migrations, writes the
server settings, deploys functions, sign-in settings and web app, then looks from outside whether
everything answers. It stops at the first problem. The very first time tick "The very first time", or add `--no-backup`.

After the first time:

- `select private.first_staff('address', 'Name');` in the SQL editor of Supabase, then sign in at
  `/admin` within 48 hours. The address must not have a workspace.
- Variables on GitHub: `WATCH_SITE`, `WATCH_SERVER`, `WATCH_KEY` (publishable key), `NIGHTLY_BACKUP=on`.

## Go back

GitHub, Actions, **Roll back**. Or `node tool/rollback.js production .env.production`.

The web app returns to the deployment before, then the functions of that version follow. The database
stays. It only ever goes forward, and migrations only add, so the older version works with it. One step
back is possible; on the free plan of Vercel no more than one. To go forward again: Deploy (it also
promotes the new version, which Vercel does not do by itself after a rollback).

A migration that removes or renames something breaks this. Do it in two versions: first stop using it,
remove it in a later one.

## Backups

- Before each deployment to production, and each night (`backup.yml`), an encrypted file is kept for 30
  days with the run on GitHub. Longer is not allowed: the privacy policy promises that erased data is
  gone from backups within 30 days.
- By hand: `BACKUP_PASSWORD=… SUPABASE_ACCESS_TOKEN=… tool/backup.sh --remote=<project>`.
- Supabase Pro keeps seven daily backups of its own. The free plan has none.
- The password follows from `OWN_SECRET`. **Without `OWN_SECRET` a backup cannot be opened.**
- Files: the product stores no files in Supabase Storage, so the database is everything.

### Restore

Use the version of the code that the backup was made with.

1. New Supabase project. Put its address and keys into the settings.
2. `node tool/deploy.js production .env.production --only=database --no-backup`
3. `node -p "require('./tool/server/env').load('.env.production').BACKUP_PASSWORD"` shows the password.
4. `BACKUP_PASSWORD=… tool/restore.sh <file> <address of the database>`. The address is under Connect in
   Supabase. It refuses when accounts are there.
5. Run step 2 again, so the server settings are those of the new project, then deploy everything.

Tried on 2026-12-26 with a local Supabase: 149 accounts and 125 workspaces were saved, the database was
emptied and filled again. Every table was the same, row by row, except Supabase's own list of when its
storage was set up. A person from before could sign in with a code and saw their workspace.
People stay signed in only when the project keeps its signing keys; in a new project they sign in again.

Do this once every three months on a throwaway project. A backup nobody restored is a hope.

## Watching

| What | How | Who is told |
|---|---|---|
| Site, sign-in, database, functions do not answer | `watch.yml`, each hour from outside | GitHub emails the person who last changed the schedule |
| Timers stand still, mail or automations are late | `service_state`, asked by the same watch | The same |
| AI spending at 50, 80 and 100% of the monthly budget; at 100% it stops | Database, every 10 minutes | Email to Super admins and Operators |
| Failed payments, late or failed emails, bounces, spam marks | The same | The same |
| Unexpected errors in app and functions | Staff panel, Problems. An email when one hits five workspaces in an hour | The same |
| Support messages older than a working day | The same | The same |

Once an hour because a private repository has limited free minutes. For a check each minute, add a free
outside monitor for the address of the app.

The emails of the staff need the mail function. If email itself is down, only the outside watch tells you.

## When something breaks

| Sign | Look | Do |
|---|---|---|
| "web app answers 5xx" | Vercel status, last deployment | Roll back |
| "database: no answer" | Supabase dashboard. A free project sleeps after a week | Wake it up; restore if lost |
| "behind with timers" | `select * from cron.job_run_details order by start_time desc limit 20` | Is `pg_cron` on? Run the deployment again |
| "behind with mail" | Staff panel, Queues. Resend dashboard | Key, domain, daily limit. Mail waits and is sent later |
| Many bounces or spam marks | Staff panel, workspace | Suspend the workspace that causes them |
| AI spending jumps | Staff panel, AI | Pause AI there, look which workspace |
| A key leaked | – | Make a new one at the service, change the settings, deploy, delete the old one |
| `OWN_SECRET` leaked | – | Change it and deploy. Keep the old one until the last old backup is gone. Browsers must allow push again |
| Data of customers seen by others | – | Take the app offline (Vercel, pause the project), write down times, call a lawyer the same day: the GDPR gives 72 hours |

## Phone apps

- **Android**: `tool/make_android_key.sh` once, its two files become secrets, then Actions, **Android
  release**. The bundle is under the run. Raise `version` in `app/pubspec.yaml` for a visible new version;
  the build number grows by itself.
- **iOS**: Codemagic, workflow **iOS release** (`codemagic.yaml`). It goes to TestFlight.
- A phone app cannot be rolled back. Stop the staged rollout in the Play Console and upload a repaired one.

## Every month

Look at the costs (Anthropic, Supabase, Vercel, Resend), the problems and the oldest support message.
`python3 tool/known_problems.py` names packages with known holes; CI runs it too.
