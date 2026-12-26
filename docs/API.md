# API

## For customers

The public API and the outgoing webhooks are documented for customers in one place, the help article
`app/help/how-to-use-the-api.md`. It is in the app and on the website, and
`supabase/e2e/program.js` walks what it describes. Base address:
`https://<project>.supabase.co/functions/v1/api`. The routes are in the SQL function `public.api_call`.

## Addresses that services call

Base: `https://<project>.supabase.co/functions/v1`

| Address | Who | Proof |
|---|---|---|
| `POST /mail/events` | Resend: delivered, bounced, complained | Signature (`RESEND_WEBHOOK_SECRET`) |
| `POST /mail/inbound` | Our Cloudflare worker with an answer by email | HMAC (`MAIL_INBOUND_SECRET`) |
| `POST /billing/paddle` | Paddle: subscriptions, payments, refunds | Signature (`PADDLE_WEBHOOK_SECRET`) |
| `POST /billing/stores` | RevenueCat: purchases in the phone apps | `Authorization: Bearer` with `REVENUECAT_WEBHOOK_SECRET` |
| `POST /alerts/telegram` | Telegram: messages to our bot | `TELEGRAM_WEBHOOK_SECRET` |
| `POST /leads/hook/<key>` | Programs of customers: a new lead | Key in the address, and a signature if the customer wants |
| `GET /calendar/feed/<key>.ics` | Calendars of customers | Key in the address |

## Addresses that only the timers call

`/mail`, `/leads`, `/api/work`, `/alerts/work` and `/calendar/work`, with `MAIL_WORKER_SECRET`.

## Is it running?

`POST /rest/v1/rpc/service_state` with the publishable key answers `{"ok": true, "late": []}`. `late`
names `timers`, `mail` or `automations` when one of them is behind.

## What the app calls

The app reads tables through PostgREST under row-level security and changes them through the functions
of the schema `public`. This is not a public interface and changes without notice.
`supabase/tests/foundation_test.sql` lists what each role may call.
