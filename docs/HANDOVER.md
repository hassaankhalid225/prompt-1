# Handover: what is true today

2026-12-26. An honest list. "Works" means it was used here on local servers with automatic walks and
tests, not by real customers.

## The checklist of the brief

| Item | State |
|---|---|
| A new user can sign up, reach first value within 3 minutes and pay | Works locally: `supabase/e2e/journey.js` and `plan.js` with a simulated payment. A real payment was never made |
| Every visible feature works on phone, tablet, desktop, light and dark | Tested by pictures and by one test that opens every screen. On a real phone: never. English only, by your decision |
| All tests pass, no known critical bug | See the run at the end of `docs/PROGRESS.md` |
| Demo Mode works with no keys | Yes, online at <https://tapish-one.vercel.app> |
| Production web is deployed | **Only the demo.** The real one needs your accounts, items 1 to 6 of `SETUP_FOR_OWNER.md` |
| Store builds ready to submit | The signed Android bundle builds with a throwaway key; the real key is made by `tool/make_android_key.sh`. iOS builds and passes the walk on a simulator (GitHub's Mac); never signed, never on an iPhone |
| Documents complete | Yes |
| Launch plan | `docs/LAUNCH_PLAN.md`; untested, like every plan |

## Simulated

- **Payments**: a stand-in plays Paddle and the stores. The code for the real ones was written from
  their documents and tested with written messages.
- **AI**: without a key a fixed pattern writes a sample that is marked as such. The real model was never
  asked. The quality of drafts, their cost and the monthly allowances of the plans are therefore
  estimates. `ai_evals/README.md` tells how to measure them with a key; do it before selling.
- **Email**: caught by a local mailbox.

## Never tried for real

- A hosted Supabase: deployment, timers, region, speed, rollback.
- Email that leaves through Resend, and whether it reaches the inbox. Answers through the Cloudflare worker.
- Paddle, RevenueCat, Google Play, App Store. Slack, Telegram, push on phones and in browsers over the
  internet. Google, Outlook and Apple calendars. Sign-in with Google and Apple. An authenticator app
  other than our own test. Turnstile. Job boards from a server, apart from reading them once here.
- A real phone (Android or iPhone): speed, smooth scrolling, sharing from other apps, screen readers. The cold start on the
  slow emulator of GitHub was 1.9 to 2.4 s after the first one (5.1 s).
- Many users at once. No load test was made.

## Limits

- One person works from one device after the other without trouble; two people changing the same field
  at once keep the later one, the other stays in the history.
- No iPhone share extension, no passkeys, no WhatsApp sending, no marketplace connection (their rules).
- Tax: the app writes the tax lines the user enters. It does not know which tax applies.
- Invoices are paid outside the app; the user notes the payment.
- One language. The texts are in one file, so others can be added.
- The outside watch looks once an hour.

## Risks

1. **Payment from Pakistan.** Paddle may refuse; whether Apple pays out to a Pakistani bank is
   unconfirmed. Ask before spending on stores.
2. **Law.** The terms, privacy policy and data agreement are drafts by an AI. A lawyer has to read them,
   above all the access to data of EU people from Pakistan and the representative in the EU.
3. **The name.** No trademark search was made for "Tapish".
4. **Demand.** Nobody outside was asked. The market numbers are estimates with wide ranges.
5. **The repository is public** until you change it. It holds no secrets, but the whole product.
6. **AI cost.** Capped per person, per workspace and for the whole product ($400 a month, in the staff
   panel). Set a limit at Anthropic too.
7. **One person.** Support, security messages and repairs all land on you.
