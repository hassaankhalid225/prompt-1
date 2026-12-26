# Store listings

Everything to copy into the Play Console and App Store Connect. The rules were read in the official
help pages on 2026-12-26. Nothing has been submitted. Every sentence below describes something that is
built. Before submitting, the legal pages must be in force on the website (`site/company.json`).

## Texts for both stores

**Name** (30 characters at most): `Tapish: Leads to Invoices` (25)

**Subtitle, Apple** (30): `CRM, proposals and invoices` (27)

**Short description, Google** (80): `Score leads, write honest proposals, follow up, get signed and get paid.` (72)

**Promotional text, Apple** (170): `See why a lead is worth your time, answer with a proposal you can stand behind, and let Tapish do the follow-up until the invoice is paid.` (138)

**Keywords, Apple** (100 bytes): `freelancer,crm,proposal,invoice,client,lead,contract,follow up,agency,pipeline,booking,quote,tasks` (98)

**Full description** (4,000 at most):

```
Tapish takes a freelancer or a small agency from a new lead to a paid invoice.

KNOW WHICH LEADS DESERVE YOUR TIME
Paste a job post, forward an email, share a text from another app, or put a form on your website. Tapish reads it and gives it a score from 0 to 100. Every point has a reason you can read, and the rules are yours to change.

ANSWER WITH A PROPOSAL THAT IS TRUE
A draft is written from your own profile: your skills, your projects, your prices. Tapish never claims experience that you do not have. You read it, change it and send it.

NEVER FORGET A FOLLOW-UP
Tapish prepares the next message and waits for your tap. If you like, it sends the messages you approved by itself, at a good hour for your client, and stops when they answer.

GET SIGNED
Your client opens a proposal or contract as a link, asks questions, accepts and signs. No account needed for them.

GET PAID
Turn accepted work into a project and invoices. Send reminders, note payments and see what is still open. Clients pay you directly, by the ways you choose.

ALSO IN TAPISH
- A pipeline and a list of clients with everything you agreed
- A booking page and your calendar
- Projects, tasks and time tracking
- Rules that do routine work, with a log of all they did
- An assistant that answers from your own data and asks before it changes anything
- Team roles and shared work
- Works offline, on phone, tablet and web, in light and dark
- Export of all your data at any time

WHAT TAPISH NEVER DOES
It does not send bids on marketplaces, does not sign in to your marketplace accounts, and does not write to strangers.

Look around first: the sample workspace needs no account.

Text drafts and summaries use AI. You are asked before anything of yours is sent to the AI service, and the app works without it.
```

No prices, rankings, awards or "best" and "free now": both stores refuse them in listings.

## Pictures

| Store | Files | Size |
|---|---|---|
| Google, icon | `store/graphics/icon-512.png` | 512 × 512 |
| Google, feature graphic | `store/graphics/feature-graphic.png` | 1024 × 500 |
| Google, phone | `store/play-phone/` | 1080 × 1920 |
| Google, tablet | `store/play-tablet/` | 2560 × 1440 |
| Apple, iPhone | `store/apple-iphone/` | 1206 × 2622 |
| Apple, iPad 13 inch | `store/apple-ipad/` | 2064 × 2752 |

They show the real app with the sample workspace. `node store/screens.js` takes them again.

| Picture | Alternative text (140 at most) |
|---|---|
| 1-today | The Today page: what needs an answer, a follow-up or an approval, in order of importance |
| 2-lead | A lead with its score and one sentence that says what the score means |
| 3-why | The reasons behind a score, each with the points it adds or takes away |
| 4-proposal | A proposal with its parts, prices and total |
| 5-automations | Rules that do routine work, with what each one does and when it last ran |
| 6-pipeline | The pipeline with leads in stages from new to won |
| 7-invoice | An invoice with its lines, total and what is still open |
| 8-today-dark | The Today page in the dark appearance |

## Google Play: forms

- **App or game**: app. **Category**: Business. **Free**, with purchases in the app.
- **Contact**: the address of `company.json`. **Website** and **privacy policy**: the website, `/privacy`.
- **Ads**: no. **Target audience**: 18 and over. **News, COVID, government, health**: no.
- **Financial features**: the app writes invoices and notes payments. It moves no money, lends none and
  keeps none. Choose "My app doesn't provide any financial features" only if the list has no fitting
  entry for invoices; read the list when filling it in.
- **Content rating**: business tool. No violence, sex, drugs or gambling. People can write to their own
  clients and team. No public content, no location sharing.
- **Delete account**: in the app under Settings, Account, "Delete my account"; on the web `/delete-account` of
  the website.
- **App access for the reviewer**: "All or some functionality is restricted". Give the test account
  below and say that "Try with sample data" on the first page needs none.

### Data safety

Collects data: **yes**. Shares with third parties: **no**. (Services that work for us on our orders are
not "sharing" by Google's definition. When a person connects Slack or sends a document to a client, that
is their own action.) Encrypted in transit: **yes**. People can ask for deletion: **yes**. Tracking or
advertising: **none**.

| Type of data | Required | Why |
|---|---|---|
| Name, email address | Required | Account, app functionality |
| User IDs | Required | Account, app functionality |
| Address, phone number (of the person's business and clients) | Optional | App functionality |
| Emails (those sent and received in Tapish) | Optional | App functionality |
| Other in-app messages (questions to support, to the assistant, notes) | Optional | App functionality |
| Contacts: **no**. The phone's address book is never read; clients are typed or imported from a file | – | – |
| Calendar events (bookings, and busy times of a connected calendar) | Optional | App functionality |
| Files and docs (a spreadsheet to import, documents that are written) | Optional | App functionality |
| Other user-generated content (leads, proposals, contracts, invoices, projects, time) | Optional | App functionality |
| Purchase history (the plan) | Optional | App functionality |
| Crash logs, diagnostics (errors, without what was typed) | Required | App functionality |
| Device or other IDs (push address, only after a yes) | Optional | App functionality |

Not collected: location, photos, voice, health, web history, list of installed apps, bank or card data
(the store or Paddle takes the payment). The person can type their own bank details for invoices; that
is "Other financial info", optional, app functionality.

## Google Play: 12 testers for 14 days

A new personal developer account may publish only after a closed test with **at least 12 people who stay
opted in for 14 days in a row**. Aim for 20, because some leave.

| Day | Do |
|---|---|
| Before | Make a Google Group, for example `tapish-testers`. Upload the bundle to **Closed testing**, add the group, write the listing, fill in all forms. The first review can take some days |
| 0 | Send the invitation. Note who joined |
| 1 | Write to everybody who did not install it |
| 3, 7, 11 | One small task each (below). Fix what they report and upload a new version |
| 14 or later | Look in the console whether 12 people were in for 14 days, then **Apply for production** |

Invitation:

> Hello! I am looking for 20 people with an Android phone who try my app Tapish for two weeks. It helps
> freelancers keep track of clients, proposals and invoices. It costs nothing and needs about ten minutes
> a week.
>
> 1. Join the group with the Google account of your phone: [address of the group]
> 2. Open this page and press "Become a tester": [address from the console]
> 3. Install the app from the Play Store with the link on that page.
> 4. Please keep it installed and stay a tester for at least 14 days, or Google does not count the test.
>
> Tell me what confused you: in the app under Settings, Help, "Contact us", or here. Thank you!

Tasks: day 0, look around with the sample data; day 1, make an account and add one lead; day 3, change a
scoring rule and see the score change; day 7, write a proposal and send it to yourself as a link; day 11,
make an invoice and note a payment; also once in flight mode.

Do not pay for testers or use testing services: Google looks at whether the test was real.

**Application for production.** Answer from your own test. Notes to start from, not finished answers:

- *About the test*: how you found the people, what each task was, which parts nobody used, what they
  said (keep a list from day 0).
- *About the app*: for freelancers and agencies of up to five people who find work in several places and
  write in English. It joins the steps from lead to payment and explains each score.
  Installs in the first year: our careful case is under 1,000.
- *Readiness*: what you changed after the test, with version numbers; the automatic tests; no open crash.

## App Store: forms

- **Bundle ID** `app.tapish`, **primary category** Business, second Productivity, **age** by the
  questionnaire: no to everything.
- **Privacy**: "Data linked to you", purpose "App functionality" for each: name, email address, phone
  number, other contact info, emails or text messages, other user content, customer support, user ID,
  device ID, purchase history, other financial info, and crash data. **Data used to track you: none.**
  The same list is in `app/ios/Runner/PrivacyInfo.xcprivacy`; keep both alike.
- **Encryption**: only the standard one of the system; `ITSAppUsesNonExemptEncryption` is false.
- **Support URL**: `/help` of the website. **Privacy URL**: `/privacy`.
- **Purchases**: subscription group "Tapish" with `tapish_pro_month`, `tapish_pro_year`,
  `tapish_team_month`, `tapish_team_year`. Apple reviews them with the first version.
- **AI** (guideline 5.1.2): the app asks before anything goes to the AI service, names it, and works
  without a yes.
- **Sign-in** (4.8): with Google only together with Apple. Email always works.

Review notes:

```
Tapish is a client manager for freelancers. You can look at everything without an account: on the first page press "Try with sample data".

Test account (does not expire): [address] / [password]. It has a filled workspace on the Pro plan.

- The app does not read marketplaces and does not send anything to them.
- Emails go only to people who wrote first or whom the user added as a client, after the user approved the text.
- AI: Settings > AI help. The app asks for consent before the first use. The provider is Anthropic.
- Invoices are for services the user performs outside the app. Their clients pay the user directly. Digital content is not sold; our own plans are sold with In-App Purchase.
- Delete an account: Settings > Account > Delete my account.
```
