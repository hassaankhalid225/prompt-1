# How to use the API
group: account
open: /settings/api | Open API and webhooks | manage
related: api-keys-and-webhooks, connect-other-tools

## Before you start
Make a key in [[apiTitle]] and choose what it may do:
- **Read**: every GET below.
- **Add and change leads**: leads with their notes and tasks.
- **Add and change clients**: clients and people.

A key is for one workspace. Keep it like a password, and only on a server. Never put it into a web page or an app that other people have.

## The basics
The base address is shown in [[apiTitle]]. Every path below comes after it. Send the key in a header, and JSON in the body.

```
curl "$BASE/leads?limit=2" \
  -H "Authorization: Bearer tap_live_EXAMPLE"
```

- A date is `2027-01-07`, a time is `2027-01-07T09:30:00Z`.
- An amount is a text such as `"1500.00"`, with its currency in a field of its own.
- A field without a value is `null`.
- 60 requests a minute are allowed for each key, and 2,000 new leads a day.
- New fields can be added at any time. Ignore the ones you do not know.

## Create something once
Every POST needs a header `Idempotency-Key` with up to 100 characters of your choice. When you send the same request again within a day with the same key, you get the first record back and no second one is made.

```
curl -X POST "$BASE/leads" \
  -H "Authorization: Bearer tap_live_EXAMPLE" \
  -H "Content-Type: application/json" \
  -H "Idempotency-Key: crm-10482" \
  -d '{"title":"Website redesign","budget_kind":"fixed","budget_min":"3000.00","currency":"USD","client_name":"Dana Ortiz","client_email":"dana@example.com"}'
```

The answer has the code 201 and the whole lead. A new lead is read and scored a moment later.

## Pages
A list gives the newest first. `limit` is 1 to 100, and 50 without it.

```
{"data": [ … ], "has_more": true, "next_cursor": "MjAyNy0…"}
```

For the next page send the same request with `after` set to `next_cursor`. On the last page `has_more` is `false`. A cursor works for a day.

## Leads
- `GET /leads` and `GET /leads/{id}`
- `POST /leads`
- `PATCH /leads/{id}`

You can send `title`, `description`, `link`, `budget_kind` (`fixed` or `hourly`), `budget_min`, `budget_max`, `currency`, `deadline`, `skills_asked`, `tags`, `client_name`, `client_company`, `client_email`, `client_phone`, `client_country` and `contact_kind` (`past_client`, `referral`, `contacted_me`, `invited` or `public_post`). A new lead needs a `title` or a `description`.

A PATCH can also set `stage` to `New`, `Contacted`, `Proposal sent` or `Negotiating`. A lead is won or lost in the app.

## Notes and tasks of a lead
- `GET /leads/{id}/notes` and `POST /leads/{id}/notes`
- `PATCH /notes/{id}`
- `GET /leads/{id}/tasks` and `POST /leads/{id}/tasks`
- `PATCH /tasks/{id}`

A note has `text`. A task has `title`, `due_date` and `due_time`, and a PATCH can set `done`.

## Clients and people
- `GET /clients`, `GET /clients/{id}`, `POST /clients` and `PATCH /clients/{id}`
- `GET /people`, `GET /people/{id}`, `POST /people` and `PATCH /people/{id}`

A client has `name`, `type` (`company` or `individual`), `company_name`, `country`, `time_zone`, `currency`, `billing_address`, `tax_id` and `tags`. A person has `name`, `role`, `email` and `phone`, and a new one needs the `client_id` it belongs to.

A person who came through the API gets no automatic email before they write to you.

## Only to read
- `GET /proposals`, `GET /contracts` and `GET /invoices`
- `GET /payments`
- `GET /projects`
- `GET /time-entries`

Each of them also gives one record with `/{id}`.

## When a request is refused
The answer has `error`, a fixed code for your program, and `message`, a sentence for you.
- 400 `bad_request`: the body, `limit`, the cursor or the `Idempotency-Key` is not right.
- 401 `key_missing`, `key_unknown`, `key_revoked` or `key_expired`: use a key that works.
- 403 `not_allowed_for_key`: the key may not do this, or no key may.
- 403 `plan_required`: the plan has no API.
- 404 `not_found`: no such address or record.
- 409 `duplicate`: the client already has a person with this email address.
- 413 `too_large`: the body is over 256 KB.
- 422 `invalid`: `fields` lists what is wrong.
- 429 `rate_limited`: wait `retry_after_seconds`, then try again.
- 500 `server_error`: try again, a POST with the same `Idempotency-Key`.

## What the API cannot do
It cannot send, sign or delete anything, record a payment, or change settings, automations or the do-not-contact mark. What reaches a client goes out by your own tap, or by a rule you set up in the app.

## Events sent to you
An endpoint under [[apiHooks]] gets a POST for each event you ticked: `lead.created`, `lead.scored`, `lead.stage_changed`, `proposal.sent`, `proposal.viewed`, `proposal.accepted`, `proposal.declined`, `contract.signed`, `invoice.sent`, `invoice.viewed`, `invoice.paid`, `invoice.overdue`, `payment.recorded`, `booking.created`, `client.created` and `automation.ran`.

```
{
  "id": "6f1c…",
  "event": "lead.created",
  "created_at": "2027-01-07T09:30:00Z",
  "workspace_id": "0b7e…",
  "automatic": false,
  "data": {"id": "91aa…", "title": "Website redesign", "score": null}
}
```

Answer with a code from 200 to 299 within 10 seconds. Otherwise Tapish tries again later. The same event can come twice, so keep its `id` and skip the ones you know.

## Check the signature
The header `Tapish-Signature` looks like `t=1799314200,v1=5a7c…`. Work out the HMAC-SHA256 of `t`, a dot and the raw body with your secret, and compare it with `v1`. While you change the secret there are two `v1`; one of them has to match. Refuse a message whose `t` is more than 5 minutes old.

```
import { createHmac, timingSafeEqual } from "node:crypto";

function isFromTapish(header, body, secret) {
  const parts = header.split(",").map((p) => p.split("="));
  const t = parts.find(([k]) => k === "t")?.[1];
  if (!t || Math.abs(Date.now() / 1000 - Number(t)) > 300) return false;
  const mark = createHmac("sha256", secret).update(`${t}.${body}`).digest();
  return parts.some(([k, v]) => {
    const given = Buffer.from(v ?? "", "hex");
    return k === "v1" && given.length === mark.length && timingSafeEqual(given, mark);
  });
}
```
