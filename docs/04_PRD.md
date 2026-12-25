# Product requirements: Tapish

Date: 2026-12-24. Status: version 1 scope, written before any code.

Tapish takes a freelancer or small agency from a lead to a paid invoice in one app. A lead
can come from anywhere. The app says which leads are worth the time and why, prepares an
honest proposal, keeps the follow-ups going, and gets the contract signed and the invoice
paid. The routine work runs by itself; the user decides and approves.

It is built for freelancers and small agencies anywhere in the world who work in English.
The app is in English only (decisions 36 and 37).

This document has two parts. Part 1 is the foundation that every feature follows. Part 2
describes each module: its screens, what each screen does, the states it can be in, and the
tests it must pass. The evidence behind the priorities is in `docs/03_USERS.md`. The reasons
for the big choices are in `docs/DECISIONS.md`.

---

# Part 1: Foundation

## 1. Principles

These settle arguments. When two features conflict, the earlier principle wins.

1. **Never put the user's accounts at risk.** No scraping, no logging in to other sites, no
   browser extension, no automatic bids, no bulk messages to strangers. Leads from a
   marketplace stay on that marketplace for messages and payment. The app never submits
   anything on a marketplace; the user does that by hand.
2. **The app does the routine work; the user stays in charge.** Capturing, reading, scoring,
   sorting, drafting, reminding and billing run by themselves (section 6, Autopilot). What
   reaches a person outside the workspace is either approved by the user with one tap, or is
   a message the user wrote and approved in advance for a rule. Words written by AI are never
   sent until the user has approved those exact words. Everything done automatically is
   listed, can be paused with one switch, and can be undone where undoing is possible.
3. **Tell the truth.** A proposal may only use skills, results and clients that are in the
   user's profile. A score always shows its reasons. A number the app cannot know is shown as
   unknown, never guessed.
4. **Every lead ends in one of three ways:** won, lost, or dropped on purpose. The app's job
   is to make sure none is simply forgotten.
5. **Works on a phone, works offline.** Every core job can be done on a phone with a weak
   connection. The web app and the phone app can do the same things.
6. **The client must never struggle.** A client opens a proposal, contract or invoice from
   one link, with no account and no app.
7. **Simple first.** A new user gets a scored lead within three minutes. Automation starts
   with safe defaults that need no setup. Extra power (the rule builder, team roles, API)
   stays out of the way until it is wanted.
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
| Draft line | The score at or above which the app prepares a proposal draft by itself. It is 80 (Hot) until the user changes it |
| Dismiss line | The score below which the app dismisses a lead that arrived by itself. It is off until the user sets it, and it is always lower than the draft line |
| Client | A person or company the user works for. Created by hand or when a lead is won |
| Proposal | A document offering work for a price. Draft, Sent, Viewed, Accepted, Declined or Expired |
| Contract | An agreement both sides sign. Draft, Sent, Viewed, Signed by client, Fully signed, Declined or Voided |
| Invoice | A request for payment. Draft, Sent, Viewed, Partially paid, Paid, Overdue or Void |
| Payment | A record that money arrived. The user enters it. Tapish never moves money |
| Project | The work after a win: tasks, milestones, time, files |
| Sequence | A set of follow-up steps with waits between them. It stops when the client replies |
| Automation | A rule: when something happens, and conditions are met, do these steps |
| Autopilot | The automation system as a whole, and the name of its highest level. Levels: Manual, Assisted, Autopilot (section 6) |
| Approvals | The list of things the app has prepared that wait for the user's yes: drafts to send, documents to send, changes proposed by the assistant |
| Approved template | A message or document template the user has marked "may be sent automatically". Only these can be sent by a rule without a tap |
| Done for you | The log of everything the app did by itself, newest first, each with its reason and, where possible, Undo |
| Cancel window | The wait between an automatic send being scheduled and going out, during which the user can stop it. 10 minutes by default |
| Share link | A private web address for one document or one client portal. It can be turned off |
| Assistant | The chat helper. It can read the workspace and propose changes. It asks before it changes or sends anything |
| Demo Mode | The full app running on sample data stored on the device, with no account and no network |

## 4. Plans and limits

Prices and reasons are in `docs/02_MARKET.md`. Every new workspace has all Pro features for
21 days with no card, then moves to Free by itself.

| | Free | Pro | Team |
|---|---|---|---|
| Price per month (yearly price) | $0 | $15 ($144) | $39 ($372) |
| People | 1 | 1 | Up to 5 |
| Leads, pipeline, clients, scoring | Unlimited | Unlimited | Unlimited |
| Proposals, contracts and invoices sent per month | 3 in total | Unlimited | Unlimited |
| AI proposal drafts per month | 5 | 40 | 150, shared |
| Assistant messages per month | 10 | 80 | 300, shared |
| AI reading of pasted or forwarded leads per month | 30 | 500 | 2,000 |
| Follow-up sequences running | 1 | Unlimited | Unlimited |
| Automation level | Manual or Assisted | Manual, Assisted or Autopilot | Manual, Assisted or Autopilot |
| Own automation rules (rule builder) | No | Yes | Yes |
| Automatic proposal drafts for strong leads | Counts in the 5 drafts | Counts in the 40 drafts | Counts in the 150 drafts |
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
- AI limits are values in server settings, so they can change without an app update. The
  numbers in the table are provisional until the real cost is measured (decision 46). At the
  request sizes assumed so far, the Team numbers are already above the cost ceiling and the
  Pro numbers pass only if reasoning adds little (`docs/02_MARKET.md`, unit economics), so
  expect them to fall. No screen, store listing or page shows an allowance as a promise
  before that measurement.
- Work the app does by itself uses the same limits as work the user starts. The user sets a
  daily cap for automatic drafts, and automatic drafting stops, with a notice, when the
  month's allowance is nearly used (the last 20% is kept for drafts the user asks for).
- The score does not use the AI limit. It is calculated on the device and always works.
  When the "AI reading" limit is used up, the user fills in the lead's fields by hand.

## 5. Navigation and layout

**Main places**

| Place | What it shows | Phone | Tablet | Desktop |
|---|---|---|---|---|
| Today | What needs the user now: approvals waiting, hot leads, follow-ups due, proposals viewed, invoices overdue, bookings, and a short "Done for you" summary | Bottom bar | Rail | Sidebar |
| Leads | The inbox | Bottom bar | Rail | Sidebar |
| Pipeline | Leads from Contacted onward, as a board or a list | Bottom bar | Rail | Sidebar |
| Money | Invoices, payments, recurring invoices | Bottom bar | Rail | Sidebar |
| More | Everything else | Bottom bar | Rail | Not needed |
| Clients, Proposals, Contracts, Projects, Time, Autopilot (Approvals, Scheduled, "Done for you" and the rules, at `/approvals` and `/automations`; decision 51), Analytics, Settings | | Inside More | Inside More | Sidebar |

Always available: search (Ctrl or Cmd + K on a keyboard, a search button on touch), a
capture button to add a lead, the assistant, the workspace switcher, notifications, and the
Autopilot switch (shows the level and pauses all automatic work with one tap).

**Window sizes**

| Width | Layout |
|---|---|
| Under 600 | One pane. Floating bottom bar with five places. Detail opens as a new page |
| 600 to 839 | One pane with a navigation rail |
| 840 to 1199 | Rail plus list and detail side by side |
| 1200 to 1599 | Sidebar plus list and detail |
| 1600 and over | Sidebar, list, detail and a third pane (assistant or activity) |

Every screen must be usable at 320, 390, 768, 1024, 1440 and 1920 wide, and with text at
200% (test COMMON-AC-01, section 7).

**Addresses.** Every screen has its own address so it can be linked, bookmarked and opened
from a notification. Each module's screen table gives the exact address of every screen. A
record's panels and steps sit under the record's address, for example `/leads/:id/messages`
and `/money/invoices/:id/send`.

- Signed in, the main places: `/today`, `/today/tasks`, `/today/calendar`, `/leads`,
  `/leads/new`, `/leads/import`, `/leads/held`, `/leads/suggestions`, `/leads/:id`,
  `/leads/:id/proposal`, `/pipeline`, `/pipeline/forecast`, `/money`,
  `/money/invoices/:id`, `/money/payments`, `/money/recurring`.
- Signed in, the other places: `/clients`, `/clients/:id`, `/proposals`, `/proposals/:id`,
  `/contracts`, `/contracts/:id`, `/projects`, `/projects/:id`, `/time`, `/approvals`,
  `/approvals/:itemId`, `/automations`, `/automations/:id`, `/automations/built-in/:key`,
  `/automations/sequences`, `/automations/activity`, `/analytics/...`, `/assistant`,
  `/search`, `/notifications`, `/settings/...` (templates are at `/settings/templates`),
  `/workspaces/...`, `/onboarding/...`, `/getting-ready`.
- No account needed, for starting and help: `/welcome`, `/sign-up`, `/sign-in/...`,
  `/auth/callback`, `/reset-password/...`, `/invite/:token`, `/help/...`,
  `/email-preferences/:token`, `/delete-account`. Demo Mode uses the signed-in addresses
  with `/demo` in front.
- No account needed, for clients and visitors: `/p/:token` (proposal), `/c/:token`
  (contract), `/i/:token` (invoice), `/portal/:token` (client portal), `/f/:formId` (lead
  form), `/b/:slug` (booking page), `/u/:token` (stop follow-up emails).
- Staff: `/admin/...`.

## 6. Autopilot: what the app does by itself

The product is meant to be a fully automated system (decisions 39 and 40). This section is
the rule for all of it. Every module follows it.

**Levels.** Each workspace has one level. The Owner or an Admin sets it in Settings and can
change it at any time.

| Level | What happens |
|---|---|
| Manual | The app captures, reads and scores. It prepares nothing and sends nothing unless the user asks |
| Assisted (default) | The app also prepares the next step for every lead and puts it in Approvals. The user sends each one with one tap, or edits it first |
| Autopilot (Pro and Team) | As Assisted, and messages and documents built from approved templates are sent by rules without a tap |

**What runs at every level, with no approval, because it stays inside the workspace:**

- Capture from every connected source: the private forwarding address, the web form, the
  booking page, webhooks and the API, job-board searches, imports.
- Reading a lead into fields, finding duplicates, scoring, red flags. One exception: the text
  of a job-board listing is sent to the AI only when that board's terms allow it. At launch
  that is Jobicy. Listings from Himalayas and Remote OK arrive as fields and are scored
  without AI; their text goes to the AI only when the user asks for that one listing, and
  automatic drafting skips them (decision 49).
- Matching a reply to its lead, and stopping that lead's follow-ups when a reply arrives.
- Status changes that are facts: an invoice becomes Overdue on its due date, a proposal
  becomes Expired, a share link that was opened becomes Viewed.
- The Today list, notifications, the weekly summary.
- Things the user switched on for one record: a sequence the user started, reminders on an
  invoice, a recurring invoice. These were approved when the user set them up.

**What Assisted adds.** Two kinds of work.

Sorting, done at once inside the workspace, listed in "Done for you" with one-tap Undo:

- A lead that scores below the user's dismiss line is moved to Dismissed with the reason
  shown. This is off until the user sets a dismiss line.
- Team: a new lead is assigned by the workspace's rule (round robin, by skill, or by source).

Preparing, which then waits in Approvals for one tap:

| When | The app prepares |
|---|---|
| A lead scores at or above the user's draft line (default: Hot, 80) | A proposal draft, within the daily cap |
| A new enquiry arrives from the form, booking page or email | A reply draft |
| A follow-up is due and the step is "write a personal note" | The note, as a draft |
| A proposal is accepted | The contract, filled from the proposal |
| A contract is fully signed | The project with its milestones, and the first invoice |
| A milestone is marked done | The invoice for that milestone |
| A project is marked finished | A request for a testimonial |

Pro and Team: a rule the user built in the rule builder follows the same split. It runs its
steps that stay inside the workspace. Each message it would send, and each sequence it would
start, waits in Approvals.

**What Autopilot adds.** Messages and documents built from approved templates go out by
rule, without a tap:

| When | The app does |
|---|---|
| A new enquiry arrives from the form, booking page or email | Sends an acknowledgement |
| A proposal or contract is sent | Starts the follow-up sequence chosen for that kind of document |
| A proposal is accepted | Sends the contract, built from the approved contract template and the accepted proposal's terms |
| A contract is fully signed | Creates the project and sends the first invoice, with the amounts from the signed contract |
| An invoice is sent | Turns on the workspace's reminder schedule for it |
| A payment is recorded in full | Sends a receipt and thank-you |
| A rule the user built fires | Its messages from approved templates go out without a tap |

The user's own signature is never applied by a rule. When a client signs, the user
countersigns with one tap.

**Three things are never automatic, at any level (decision 40):**

1. **Nothing happens on a marketplace.** The app never submits a proposal, sends a message or
   fetches a page on a marketplace. For a marketplace lead the app prepares the text and the
   user pastes and submits it there. Leads tagged as from a marketplace are skipped by every
   rule that would email the client, invoice the client or open a portal; they go to
   Approvals with the on-platform warning instead.
2. **AI-written words are not sent unapproved.** A proposal draft, a reply draft or a
   personal note written by AI always waits in Approvals. Automatic sends use approved
   templates only. A template may fill in fields from the user's own records (name, amount,
   date, link). It may not include text taken from a job post, an email or a form.
3. **No cold or bulk messages.** An automatic message goes only to a person who contacted
   the user first or whom the user added as a client. There is no "send to this list".

**Safeguards on every automatic send:**

- **First-send review.** The first time any rule would send, the message is held in
  Approvals so the user sees a real example. After the user approves it the rule runs by
  itself. The review shows a short note when the recipient's country asks for consent before
  such a message, or when the country is not known (decision 50).
- **Cancel window.** Each automatic send waits 10 minutes (the user can set 0 to 60) in
  "Scheduled", where it can be stopped.
- **Limits.** Each workspace has a daily limit for automatic emails and a limit per
  recipient. Hitting a limit pauses the rule and tells the user.
- **Public routes.** A form entry, a booking, an email to the capture address, an acceptance
  or a payment notice on a client page, and a portal message can come from anyone. Four
  rules stop an outsider from using them against the workspace. Modules 2 and 4 set the
  numbers.
  1. An address typed on a public page is unverified until that person replies, passes an
     email code, or a member confirms it.
  2. The app sends only two kinds of email by itself to an unverified address: an email
     code the person asked for, and the fixed acknowledgement or one booking confirmation,
     once for each address in 30 days.
  3. These emails, and the rule runs, AI drafts and notifications that public-route events
     cause, have their own daily caps, apart from the daily limit for automatic emails.
     Reaching one never pauses another rule and never holds back an invoice, a receipt or a
     reminder.
  4. Bounces and spam reports on these emails switch off acknowledgements only, never all
     sending.
- **Quiet hours.** Nothing is sent to a client at night or at the weekend in the client's
  time zone when known, otherwise the workspace's. It waits for the next allowed hour.
- **Stop conditions.** A reply, an unsubscribe, an objection, a bounce, a lead marked Lost
  or a client marked "do not contact" stops everything queued for that person. A suppression
  list blocks future automatic sends and cannot be bypassed by an import.
- **Sender identity.** Every automatic and sequence email carries the sender's name, the
  business name, the sender's real email, the workspace's postal address and a way to stop
  further messages. The stop link never expires. While the workspace has no postal address,
  the user cannot start a sequence or switch on anything that sends email by itself. That
  includes the Autopilot level, the mark "May be sent automatically" and a "Send
  automatically" step (decision 50). It is the same address the workspace puts on its
  invoices.
- **Pause.** One switch pauses all automatic sending for the workspace. The app pauses it by
  itself if bounces or complaints pass a safe level, if the AI spending cap is reached, or
  if the plan ends, and says why. Bounces and complaints on public-route emails are counted
  apart (see "Public routes").
- **Record.** Every automatic action is written to "Done for you" with what was done, which
  rule did it and why. Undo is offered wherever it is possible. A sent email cannot be
  unsent; the log says so.

**Untrusted text cannot steer Autopilot.** Rules act on events (a form was submitted, a date
passed) and on fields in the workspace. Text inside a job post, email or form is never read
as an instruction, cannot change a rule, and cannot choose a recipient other than the
person who wrote in. An acknowledgement never repeats what the sender typed.

**Roles.** Owner and Admin set the level, approve templates for automatic sending and build
rules. A Member can approve items in Approvals for leads they may edit. A Viewer sees the
log only.

**Setup.** Onboarding ends with one screen, "What should Tapish do for you?", with the
Assisted defaults already on and a plain list of what that means. Nothing needs to be built
before the app starts working.

## 7. Rules every screen follows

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
key. Approving an item in Approvals is that confirmation; it is one tap and is not asked
twice.

**Saving.** Edits save by themselves. The screen shows "Saved" or "Waiting to sync". There
is no Save button except on forms that send something.

**Changes show at once.** A change the user makes is shown immediately, before the server
answers, on phone and web. If the server refuses it, the screen goes back to the stored
value and says why (SYNC-07, Module 6). The exceptions are actions the server must do
first: issuing a number, sending, signing and recording a payment. These show progress
until the server answers.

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

**Language.** English only. All interface text lives in translation files, none is written
inside screens, and layouts use start and end instead of left and right, so another language
can be added later. The user can type in any language in their own content.

**Regional formats.** Dates, numbers, currency, first day of the week and time zone follow
the user's region, which the app takes from the device and the user can change. PDF paper
size is Letter for the United States and Canada and A4 elsewhere, and can be changed.

**Money and time.** An amount always shows its currency. Each lead, proposal and invoice has
its own currency. Totals across currencies are shown per currency. Money is converted in
three places only, always marked "about" with the date of the rates: the money parts of the
score (budget fit and a client's total spent), the Value sort of the inbox, and the optional
pipeline total in the workspace currency (Module 6, "Exchange rates for comparisons").
Documents, payments and reports are never converted. Times are shown in the user's time
zone; a client page shows the client's time zone. An invoice can carry tax lines (VAT, GST
or sales tax) with their rates, a tax ID for each side and a reverse-charge note. The app
does not work out which tax applies; the user chooses.

**Privacy.** Client pages show only what was shared. Notifications on a locked phone never
show amounts or client names unless the user turns that on.

### Tests every screen must pass

These tests apply to every screen of every module, client pages and dialogs included. Each
module's acceptance section lists them as applying to every one of its screen IDs. The gate
of Phase 7 runs them on every screen ID of every module, and one failing screen blocks the
gate.

- **COMMON-AC-01** Given any screen, when it is shown at each of the widths 320, 390, 768,
  1024, 1440 and 1920, at 100% and 200% text, in light and in dark, then nothing is cut off
  and nothing scrolls sideways, and a signed-in screen has the panes that the "Window sizes"
  table of section 5 gives for that width.
- **COMMON-AC-02** Given a keyboard and no pointer, when the user moves through the screen,
  then every action can be reached and done, the focus moves in a logical order, and the
  focus ring is always visible and never under a floating bar.
- **COMMON-AC-03** Given a screen reader, when it reads the screen, then every control,
  icon, chart and state has a spoken name, role and state.
- **COMMON-AC-04** Given the design gallery, when the automated contrast check runs on every
  screen in it, in light and in dark, then text contrast is at least 4.5:1 and controls and
  focus rings are at least 3:1.
- **COMMON-AC-05** Given any screen, then every touch target is at least 48 by 48.
- **COMMON-AC-06** Given any screen, then no information is given by colour alone.
- **COMMON-AC-07** Given "reduce motion" is on, when anything on the screen changes, then
  the change shows at once or with a short fade, and nothing else moves.
- **COMMON-AC-08** Given any screen, then each of its loading, empty, error, offline and
  no-permission states exists and can be opened in the design gallery.

## 8. Priorities

The full list with evidence is in `docs/03_USERS.md`. In short:

- **Must** (strong evidence, the brief, or the owner's requirement; `docs/03_USERS.md` says
  which is which; built first and polished most): capture from anywhere in two
  taps; a score with reasons and user-set rules, including red flags; an honest proposal
  draft the user edits and sends; a pipeline with follow-ups that stop on reply; proposal to
  contract to invoice in one flow; invoices with deposits, part payments, reminders and the
  user's own payment details; phone and web doing the same things, with offline for core
  work; setup in minutes with sample data; client pages with no login; export, deletion and
  honest billing; a way to reach a real person; Autopilot at the Assisted level (the app
  prepares the next step for every lead and the user approves it), with Approvals, "Done for
  you" and the pause switch.
- **Should** (asked for in the brief or by the owner): the Autopilot level (automatic sending
  from approved templates) and the visual rule builder; team workspaces and roles; reports
  on what converts; the assistant; projects and time; the client portal; recurring invoices;
  booking page; CSV import; alerts to Slack and Telegram; the admin panel. Four more are
  required by the brief: "viewed" tracking on client pages, built in Phase 5; and inbound
  and outgoing webhooks with a documented public API, Zapier and Make through those
  webhooks, and passkey sign-in, built in Phase 7.
- **Could** (built last and kept quiet, because each depends on an approval from outside):
  job-board feeds, board by board; Google Calendar sync; sending through Gmail or Outlook.
- **Will not build:** automatic bidding; scraping or any browser extension; connections to
  marketplace accounts; sending AI-written text without approval; holding or moving client
  money; bulk or cold outreach; prospect lists from maps or purchased lists; client "health
  scores"; heavy project planning; Urdu or any second language at launch.

Every Must and Should item is on for all users at launch, within their plan (section 4).

## 9. Build order

| Phase | Contains |
|---|---|
| 1 | App shell, navigation, design system and gallery, Demo Mode with sample data |
| 2 | Sign-in, workspaces, onboarding, database, offline sync |
| 3 | Capture, inbox, scoring, proposal studio, Approvals, automatic drafts |
| 4 | Pipeline, clients, follow-ups, Autopilot rules and safeguards, calendar, email |
| 5 | Proposals and contracts with signing, projects and time, invoices, client portal |
| 6 | Subscriptions, team features, analytics, assistant, admin panel |
| 7 | Remaining connections, accessibility, speed, security |
| 8 | Landing page, store listings, deployment, handover |

---

# Part 2: Modules

Each module below lists its screens with an ID. Each screen gives: who can open it, what it
shows, what the user can do, its loading, empty, error and offline states, and edge cases.
Each module ends with numbered acceptance tests in the form "Given, When, Then".

| Module | File | What it covers |
|---|---|---|
| 1 | [Starting, account and settings](prd/01_start_account_settings.md) | Welcome, sign-in, onboarding, profile, workspaces, team, settings, plans and billing, notifications, help |
| 2 | [Leads, inbox and scoring](prd/02_leads_inbox_scoring.md) | Today, capture, forms, import, job-board suggestions, inbox, lead detail, scoring, search |
| 3 | [Proposals and contracts](prd/03_proposals_contracts.md) | Proposal studio, proposals, contracts, signing, templates, public client pages |
| 4 | [Pipeline, clients and follow-ups](prd/04_pipeline_clients_followups.md) | Pipeline, clients, tasks, email, sequences, automations, Approvals, "Done for you", calendar, booking |
| 5 | [Projects, time, invoices and portal](prd/05_projects_time_invoices_portal.md) | Projects, time, invoices, payments, recurring invoices, client portal |
| 6 | [Analytics, assistant, admin and platform](prd/06_analytics_assistant_admin_platform.md) | Analytics, assistant, admin panel, Demo Mode, AI service, regional formats, sync, exchange rates |

