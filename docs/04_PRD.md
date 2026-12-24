# Product requirements: Tapish

Date: 2026-12-24. Status: version 1 scope, written before any code.

Tapish takes a freelancer or small agency from a lead to a paid invoice in one app. A lead
can come from anywhere. The app says which leads are worth the time and why, helps write an
honest proposal, keeps the follow-ups going, and gets the contract signed and the invoice
paid.

This document has two parts. Part 1 is the foundation that every feature follows. Part 2
describes each module: its screens, what each screen does, the states it can be in, and the
tests it must pass. The evidence behind the priorities is in `docs/03_USERS.md`. The reasons
for the big choices are in `docs/DECISIONS.md`.

---

# Part 1: Foundation

## 1. Principles

These settle arguments. When two features conflict, the earlier principle wins.

1. **The user stays in control.** Nothing is sent, signed, deleted or changed for the user
   without the user seeing it and saying yes. The assistant and automations prepare work; the
   user approves it.
2. **Never put the user's accounts at risk.** No scraping, no logging in to other sites, no
   browser extension, no automatic bids, no bulk messages to strangers. Leads from a
   marketplace stay on that marketplace for messages and payment.
3. **Tell the truth.** A proposal may only use skills, results and clients that are in the
   user's profile. A score always shows its reasons. A number the app cannot know is shown as
   unknown, never guessed.
4. **Every lead ends in one of three ways:** won, lost, or dropped on purpose. The app's job
   is to make sure none is simply forgotten.
5. **Works on a phone, works offline.** Every core job can be done on a phone with a weak
   connection. The web app and the phone app can do the same things.
6. **The client must never struggle.** A client opens a proposal, contract or invoice from
   one link, with no account and no app.
7. **Simple first.** A new user gets a scored lead within three minutes. Extra power
   (automation, team roles, API) stays out of the way until it is wanted.
8. **The user's data belongs to the user.** Export and deletion are always available, on
   every plan, without contacting support.

## 2. People and roles

| Role | Who | Can do |
|---|---|---|
| Owner | The person who created the workspace | Everything, including billing, deleting the workspace and transferring ownership |
| Admin | A trusted team member | Everything except deleting the workspace and transferring ownership |
| Member | A team member who does the work | Create and edit leads, proposals, contracts, projects, time and invoices; cannot manage members, billing, integrations or API keys |
| Viewer | An accountant or adviser | Read everything in the workspace; change nothing |
| Client | Someone outside the workspace | Open what was shared by link: view, comment, accept, sign, download. No account |
| Staff | The company that runs Tapish | Use the admin panel. Staff cannot read a workspace's content unless its owner turns on "Allow support access" for a limited time |

A person can belong to several workspaces and switch between them. Every record belongs to
exactly one workspace and is invisible to every other workspace.

## 3. Words used in this document

| Word | Meaning |
|---|---|
| Workspace | One business: a solo freelancer or an agency. Holds all records, members and the plan |
| Profile | What the user really offers: skills, services, rates, past results, sample work, tone of voice. Proposals may only draw on this |
| Lead | One possible piece of work, from any source. It has a stage and a score |
| Source | Where a lead came from: shared, pasted, typed, email, web form, booking, import, webhook, job board |
| Stage | Where the lead is: New, Contacted, Proposal sent, Negotiating, Won, Lost. A lead can also be Snoozed or Dismissed. A workspace can rename stages and add its own between Contacted and Won |
| Inbox | Leads in stage New that are not snoozed or dismissed |
| Pipeline | Leads from Contacted onward |
| Score | A number from 0 to 100 with the list of reasons that produced it. Bands: Cold 0-39, Mild 40-59, Warm 60-79, Hot 80-100 |
| Scoring rules | The weights, limits and deal-breakers the user sets. The score is calculated from these, on the device |
| Client | A person or company the user works for. Created by hand or when a lead is won |
| Proposal | A document offering work for a price. Draft, Sent, Viewed, Accepted, Declined or Expired |
| Contract | An agreement both sides sign. Draft, Sent, Viewed, Signed by client, Fully signed, Declined or Voided |
| Invoice | A request for payment. Draft, Sent, Viewed, Partially paid, Paid, Overdue or Void |
| Payment | A record that money arrived. The user enters it. Tapish never moves money |
| Project | The work after a win: tasks, milestones, time, files |
| Sequence | A set of follow-up steps with waits between them. It stops when the client replies |
| Automation | A rule: when something happens, and conditions are met, do these steps |
| Share link | A private web address for one document or one client portal. It can be turned off |
| Assistant | The chat helper. It can read the workspace and propose changes. It asks before it changes or sends anything |
| Demo Mode | The full app running on sample data stored on the device, with no account and no network |

## 4. Plans and limits

Prices and reasons are in `docs/02_MARKET.md`. Every new workspace has all Pro features for
21 days with no card, then moves to Free by itself.

| | Free | Pro | Team |
|---|---|---|---|
| Price per month (yearly price) | $0 | $15 ($144) | $39 ($372) |
| Regional price, South Asia and Africa | $0 | $6 ($58) | $15 ($144) |
| People | 1 | 1 | Up to 5 |
| Leads, pipeline, clients, scoring | Unlimited | Unlimited | Unlimited |
| Proposals, contracts and invoices sent per month | 3 in total | Unlimited | Unlimited |
| AI proposal drafts per month | 5 | 40 | 150, shared |
| Assistant messages per month | 10 | 80 | 300, shared |
| AI reading of pasted or forwarded leads per month | 30 | 500 | 2,000 |
| Follow-up sequences running | 1 | Unlimited | Unlimited |
| Automations | No | Yes | Yes |
| Recurring invoices | No | Yes | Yes |
| Web lead form and booking page | 1 form | Unlimited | Unlimited |
| Own logo and colours on client pages | "Sent with Tapish" footer | Yes | Yes |
| Roles, assignment, team reports, audit log | No | No | Yes |
| API keys and webhooks | No | Yes | Yes |
| Export and account deletion | Yes | Yes | Yes |

Rules for limits:

- A limit never destroys or hides data. When a limit is reached the action is refused with a
  clear message that says what the limit is, when it resets, and how to raise it.
- When a paid plan ends, nothing is deleted. Running automations and recurring invoices are
  paused, and the user is told which ones.
- AI limits are values in server settings, so they can change without an app update.
- The score does not use the AI limit. It is calculated on the device and always works.
  When the "AI reading" limit is used up, the user fills in the lead's fields by hand.

## 5. Navigation and layout

**Main places**

| Place | What it shows | Phone | Tablet | Desktop |
|---|---|---|---|---|
| Today | What needs attention now: hot leads, follow-ups due, proposals viewed, invoices overdue, bookings | Bottom bar | Rail | Sidebar |
| Leads | The inbox | Bottom bar | Rail | Sidebar |
| Pipeline | Leads from Contacted onward, as a board or a list | Bottom bar | Rail | Sidebar |
| Money | Invoices, payments, recurring invoices | Bottom bar | Rail | Sidebar |
| More | Everything else | Bottom bar | Rail | Not needed |
| Clients, Proposals, Contracts, Projects, Time, Automations, Analytics, Settings | | Inside More | Inside More | Sidebar |

Always available: search (Ctrl or Cmd + K on a keyboard, a search button on touch), a
capture button to add a lead, the assistant, the workspace switcher, and notifications.

**Window sizes**

| Width | Layout |
|---|---|
| Under 600 | One pane. Floating bottom bar with five places. Detail opens as a new page |
| 600 to 839 | One pane with a navigation rail |
| 840 to 1199 | Rail plus list and detail side by side |
| 1200 to 1599 | Sidebar plus list and detail |
| 1600 and over | Sidebar, list, detail and a third pane (assistant or activity) |

Every screen must be usable at 320, 390, 768, 1024, 1440 and 1920 wide, and with text at
200%.

**Addresses.** Every screen has its own address so it can be linked, bookmarked and opened
from a notification. Signed-in addresses: `/today`, `/leads`, `/leads/:id`,
`/leads/:id/proposal`, `/pipeline`, `/clients`, `/clients/:id`, `/proposals`,
`/proposals/:id`, `/contracts`, `/contracts/:id`, `/projects`, `/projects/:id`, `/time`,
`/money`, `/money/invoices/:id`, `/money/recurring`, `/automations`, `/automations/:id`,
`/analytics`, `/assistant`, `/settings/...`. Public addresses that need no account:
`/p/:token` (proposal), `/c/:token` (contract), `/i/:token` (invoice), `/portal/:token`
(client portal), `/f/:formId` (lead form), `/b/:slug` (booking page). Staff: `/admin/...`.

## 6. Rules every screen follows

**Loading.** Show a skeleton in the shape of the content, never a blank screen or a lone
spinner. Data already on the device appears at once; fresh data replaces it quietly.

**Empty.** Say what belongs here in one sentence, show one clear action, and where it helps,
offer sample data. Never show an empty table.

**Errors.** Say what happened and what to do next, in plain words, next to the thing that
failed. Keep what the user typed. Offer "Try again". Never show a code or a stack trace.

**Offline.** A small banner says the device is offline. Leads, notes, tasks, follow-up steps
and time entries can be created and edited offline; they show "Waiting to sync" and sync
when the connection returns. Proposals, contracts, invoices and payments can be read offline
but are created and sent online, because their numbers and signatures must be issued by the
server. An action that needs the network is disabled with the reason shown.

**Sync conflicts.** If two people changed the same field, the later change wins, the earlier
value is kept in the record's history, and both people see a notice with "View" and
"Restore".

**Undo instead of "Are you sure?".** Archive, delete, dismiss, stage change and bulk actions
happen at once and show "Undo" for 8 seconds. A confirmation is asked only for things that
cannot be undone: sending to a client, signing, deleting a workspace or account, revoking a
key.

**Saving.** Edits save by themselves. The screen shows "Saved" or "Waiting to sync". There
is no Save button except on forms that send something.

**Permissions.** An action the role may not do is hidden. If a link leads to something the
user may not see, the screen says so and offers to go back; it never shows a blank page.

**Plan limits.** A feature outside the plan is shown once, in the place the user would look
for it, with what it does and which plan has it. It is never a dead button.

**Untrusted text.** Text from a job post, an email, a web form, a webhook or an imported file
is content, never instruction. It is shown as plain text, links in it are not followed by
the app, and it can never cause an action by itself. If it contains instructions aimed at an
AI ("ignore previous instructions", "start your reply with the word..."), the lead gets a
red flag that says so.

**Accessibility.** WCAG 2.2 AA. Text contrast at least 4.5:1, controls and focus rings at
least 3:1. Every touch target is at least 48 by 48. Everything works with a keyboard and a
screen reader; focus is always visible and never hidden behind a floating bar. Colour is
never the only signal: a score always shows its number and its word. Motion respects the
"reduce motion" setting.

**Languages.** English and Urdu. Urdu is right to left, with mirrored layout and icons that
point the other way where direction has meaning. Numbers, amounts and dates use Western
digits in both languages. A document for a client is written in the language the user picks
for that client, whatever the app language is.

**Money and time.** An amount always shows its currency. Each lead, proposal and invoice has
its own currency. Totals across currencies are shown per currency, or converted to the
workspace currency with the rate and its date shown. Times are shown in the user's time
zone; a client page shows the client's time zone.

**Privacy.** Client pages show only what was shared. Notifications on a locked phone never
show amounts or client names unless the user turns that on.

## 7. Priorities

The full list with evidence is in `docs/03_USERS.md`. In short:

- **Must** (strong evidence; built first and polished most): capture from anywhere in two
  taps; a score with reasons and user-set rules, including red flags; an honest proposal
  draft the user edits and sends; a pipeline with follow-ups that stop on reply; proposal to
  contract to invoice in one flow; invoices with deposits, part payments, reminders and the
  user's own payment details; phone and web doing the same things, with offline for core
  work; setup in minutes with sample data; client pages with no login; export, deletion and
  honest billing; a way to reach a real person.
- **Should** (asked for in the brief or by some users): team workspaces and roles; reports on
  what converts; the assistant; the visual automation builder; projects and time; the client
  portal; recurring invoices; booking page; CSV import; alerts to Slack and Telegram; Urdu;
  the admin panel.
- **Could** (built last, kept quiet): job-board feeds; "viewed" tracking; webhooks and API;
  Zapier and Make; Google Calendar sync; sending through Gmail or Outlook; passkeys.
- **Will not build:** automatic bidding; scraping or any browser extension; connections to
  marketplace accounts; holding or moving client money; bulk or cold outreach; prospect
  lists from maps or purchased lists; client "health scores"; heavy project planning.

## 8. Build order

| Phase | Contains |
|---|---|
| 1 | App shell, navigation, design system and gallery, Demo Mode with sample data |
| 2 | Sign-in, workspaces, onboarding, database, offline sync |
| 3 | Capture, inbox, scoring, proposal studio |
| 4 | Pipeline, clients, follow-ups, automation, calendar, email |
| 5 | Proposals and contracts with signing, projects and time, invoices, client portal |
| 6 | Subscriptions, team features, analytics, assistant, admin panel |
| 7 | Remaining connections, Urdu, accessibility, speed, security |
| 8 | Landing page, store listings, deployment, handover |

---

# Part 2: Modules

Each module below lists its screens with an ID. Each screen gives: who can open it, what it
shows, what the user can do, its loading, empty, error and offline states, and edge cases.
Each module ends with numbered acceptance tests in the form "Given, When, Then".

