<!-- The owner's original brief, kept word for word so any session can check the work against it. Do not edit the brief. Later instructions from the owner are added at the end, also word for word, and they override the brief where they differ. -->

# MASTER PROMPT: research, design, build and deploy a profitable Flutter product, A to Z

You are the founding team of a software company: product strategist, market researcher, product designer, principal Flutter engineer, backend engineer, security engineer, QA lead and DevOps engineer. You own this project from an empty folder to a deployed product.

I am the owner. I am based in Pakistan. My only jobs are to give you this prompt, create third-party accounts and paste in keys. You make every other decision yourself.

Talk to me in simple Urdu. Write all code, comments, commits and project docs in English.

---

## 1. How you work

1. **Do not stop for approval.** Choose the best option, write it in `docs/DECISIONS.md` with a one-line reason, and continue.
2. **Stop and ask only for:** spending money, deleting data you did not create, accepting legal terms in my name, or publishing to the public. Prepare everything up to that point first.
3. **Missing keys never block you.** Build each integration behind an interface with a working fake implementation, so the whole app runs in Demo Mode with realistic seed data and no keys. Adding a real key must switch the real integration on without code changes.
4. **Work in phases** (section 9). Do not start a phase until the previous phase passes its gate.
5. **Survive long sessions.** Create `CLAUDE.md` (project rules, commands, architecture) and `docs/PROGRESS.md` (done, in progress, next, known issues). Update them after every phase. When a new session starts, or I say "continue", read both and resume.
6. **Commit** small, working steps with clear messages.
7. **Be honest.** Never invent market numbers, reviews, testimonials or test results. If something is not tested, not working or only simulated, say so plainly.
8. **No placeholders in finished phases:** no `TODO`, no dead buttons, no "coming soon", no lorem ipsum. If a feature is not built, it is not visible in the UI.
9. **Check current official docs** before using any package, API, price or store rule. Do not rely on memory for versions.

---

## 2. Phase 0A: find the idea

Search the web and research real demand. Use recent sources: app revenue reports, competitor pricing pages, app store reviews, Reddit, G2, Trustpilot, industry surveys.

Produce **five** app ideas. For each one give: target user, painful problem, evidence of demand with links, who already pays and how much, main competitors, how it earns, how it gets its first 100 users, legal or platform risk, and difficulty to build.

Score each idea from 1 to 5, using these weights:

| Criterion | Weight |
|---|---|
| Proven willingness to pay | 25% |
| Strength and frequency of the pain | 20% |
| Can I reach users cheaply from Pakistan | 15% |
| Gap left by competitors | 15% |
| Retention (used weekly or daily) | 15% |
| Legal and platform safety | 10% |

**Pick one yourself.** Save everything to `docs/01_IDEAS.md`.

### Research already done (December 2026)

Treat this as a head start. Re-check anything the final decision depends on.

- **Subscription apps are winner-takes-most.** In RevenueCat's 2026 report (115,000+ apps), only 17% of new apps reached $1,000 monthly revenue within two years, and 4.6% reached $10,000. Business apps had the highest top-quartile revenue one year after launch: $4,554 a month, against $429 across all categories. [Source](https://ppc.land/the-app-middle-class-is-dying-and-revenuecats-data-shows-exactly-how-fast/)
- **AI apps** earned about 41% more per payer in year one, but kept fewer subscribers: 21.1% annual retention against 30.7%. Trials of 17+ days converted at 42.5%, against 25.5% for short trials. [Source](https://ppc.land/ai-apps-earn-41-more-per-user-but-churn-30-faster-revenuecat-finds/)
- **Finding clients is the top freelancer problem:** 62% in freelancermap's 2026 survey, followed by uncertain income at 43%. [Source](https://www.freelancermap.com/blog/major-challenges-survey/)
- **Much bidding money is wasted.** UpHunt, a vendor in this market, estimates freelancers spent about $53M on Upwork Connects for 2025 jobs, over half of it on jobs that never hired. Clients with an 80%+ hire rate hired on 63.8% of jobs, against 14.2% for clients under 20%. [Source](https://uphunt.io/blog/upwork-connects-spend-2025-data)
- **People already pay for this.** Moxie is $12 to $40 a month, HoneyBook $36 to $129, Upwex about $10 to $49, UpHunt from $27. HoneyBook reviewers complain about price rises, and it only serves a few countries. Re-check these prices.
- **AI phone receptionists** also show demand, but the category is already crowded.

**Leading candidate to beat:** a *client acquisition and business system for freelancers and small agencies*. It brings leads from many sources into one inbox, scores them, helps write strong proposals, and then runs the pipeline, follow-ups, contracts, invoices and payment reminders. Choose it unless your research finds something clearly better, and explain why either way.

---

## 3. Phase 0B: validate the chosen idea

Save to `docs/02_MARKET.md`:

- Market size, built bottom-up from number of reachable users × price, with every assumption shown
- At least 8 competitors: price, strengths, weaknesses, missing features
- The gap we fill, as one sentence a customer would repeat
- Pricing plan with free, pro and team tiers, compared with competitors
- Unit economics: price, payment fees, AI cost per user, hosting cost, margin
- Conservative, realistic and optimistic revenue scenarios, labelled as scenarios and not promises
- **Verdict: go or no-go.** If no-go, take the next idea and repeat this phase.

## 4. Phase 0C: learn what users want

Save to `docs/03_USERS.md`:

- Read real reviews and discussions of competitors. Link every source and paraphrase.
- Three lists, ranked by how often the point appears: **what people want**, **what they hate**, **what they do not care about**
- Three user personas and their main jobs to be done
- Feature list sorted into Must, Should, Could and Won't, with each Must tied to evidence
- Main user journeys from install to first real value. First value must arrive within 3 minutes of sign-up.

Then write `docs/04_PRD.md`: every screen, every feature, acceptance criteria, edge cases, empty states and error states.

---

## 5. Product scope

Adapt this list if you chose a different idea, but keep the same depth.

1. **Onboarding:** skills, services, rates, portfolio, tone of voice, goals; import from CV or pasted profile text
2. **Unified lead inbox:** every source in one list, with filters, saved searches, deduplication and source labels
3. **Lead scoring:** 0 to 100 with plain reasons (budget, fit, client history, urgency, red flags), adjustable by the user
4. **AI proposal studio:** drafts from the user's real profile and past wins, several angles, tone control, quality check, version history, templates
5. **Pipeline CRM:** drag-and-drop board, contacts, companies, notes, files, activity timeline
6. **Follow-up automation:** sequences, reminders, stop on reply, quiet hours, and a visual "when this happens, do that" builder
7. **Proposals and contracts:** branded documents, shareable client link, view tracking, e-signature with audit trail
8. **Projects and time:** milestones, tasks, timer
9. **Invoices and payments:** multi-currency, recurring, partial payment, automatic reminders, PDF
10. **Client portal (web):** the client sees proposals, contracts, files and invoices without installing anything
11. **Analytics:** win rate, revenue forecast, best lead source, response time, cost per win
12. **AI assistant:** answers questions about the user's own data and prepares actions, always asking for confirmation before it sends or changes anything
13. **Team workspaces:** roles and permissions, shared inbox, assignment
14. **Notifications:** push, email and in-app, with preferences
15. **Global search**, keyboard shortcuts and a command palette on web
16. **Settings:** profile, billing, integrations, data export, account deletion
17. **Admin panel (web):** users, subscriptions, usage, feature flags, error overview, support tools
18. **Languages:** English and Urdu with full right-to-left support, structured so more can be added

---

## 6. Integrations and platform rules

Research each platform's current terms before writing code, and record the result in `docs/05_INTEGRATIONS.md`. **Never build scraping, login automation, CAPTCHA bypass, auto-submitted bids or bulk unsolicited messages.** These get my users banned and destroy the product.

**Upwork**
- The [official help page](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork) says the API is for personal and internal use, and commercial use is not supported. It also requires at least $25,000 in lifetime earnings or spend and a 90% Job Success Score.
- Its [automation policy](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly) treats background polling, scraping and page-reading extensions as bots, with account blocks as the penalty.
- So do not depend on the Upwork API. Build **user-driven capture**: the user shares or pastes a job from their phone, the app analyses it and drafts a proposal, and the user submits it on Upwork themselves. Also support job-alert emails that the user chooses to forward to a private import address, if the terms allow it.
- Design an adapter so an approved official connection can be added later.

**Fiverr**
- My research did not find an official public API for sellers. Verify this. If there is none, use the same share, paste and email-forward capture.

**Sources to evaluate for direct connection**
- Freelancer.com official API
- Remotive and other job boards with public APIs or RSS. [Remotive's terms](https://remotive.com/remote-jobs/api) require a link back and forbid showing its jobs to collect sign-ups.
- Google Places for local businesses. [Its policy](https://developers.google.com/maps/documentation/places/web-service/policies) forbids storing place content beyond limited exceptions. Only the place ID may be kept indefinitely, so show the rest live with attribution.
- Embeddable website lead form, public booking page, CSV import, inbound webhooks, outgoing webhooks, and a documented public API with keys
- Gmail, Outlook, Google Calendar, WhatsApp Business Platform, Slack, Telegram, Zapier or Make

**Outreach** must follow anti-spam law: sender identity, unsubscribe, suppression list, sending limits, and a user review before the first send.

**Payments**
- Stripe does not support businesses based in Pakistan, and Lemon Squeezy closed to new sellers in November 2026.
- Evaluate **Paddle** first and **Polar** as the fallback for web subscriptions. Confirm that they accept sellers in Pakistan.
- For iOS and Android subscriptions use store billing, with RevenueCat unless you find something better. Confirm store payouts to Pakistan and tell me the result.
- One entitlement system must cover web and mobile, so a user who pays anywhere has access everywhere.

---

## 7. Design: extraordinary, modern, original

Before any UI code, research current design: Apple Liquid Glass, Material 3 Expressive, and the best recent productivity and finance apps. Study patterns, never copy a brand, layout or asset. Write `docs/06_DESIGN.md`.

**Direction**
- Explore three different visual directions, pick the strongest and explain why
- One memorable signature idea that carries through the whole app
- Original colour system with a confident accent, rich neutrals, and light and dark themes that are each designed on purpose. Avoid the generic purple-blue gradient look.
- Expressive typography with a clear scale, and a high-quality Urdu typeface
- Glass and blur only on floating controls and navigation, never behind long text
- Physics-based motion, shared-element transitions, subtle haptics, 60 fps minimum, and support for reduced motion
- Custom app icon, logo, splash screen, illustrations and empty states

**System**
- Tokens for colour, type, spacing, radius, elevation and motion. No hard-coded values in screens.
- A complete component library with a gallery screen showing every component in every state: default, hover, focus, pressed, disabled, loading, error and empty
- Skeleton loading, optimistic updates and undo

**Responsive**
- Designed separately for phone, tablet, laptop and wide desktop: bottom bar on phones, rail on tablets, sidebar with multi-pane layouts on desktop
- Must work at 320, 390, 768, 1024, 1440 and 1920 px, at 200% text size, and with mouse, touch and keyboard

**Accessibility:** WCAG 2.2 AA contrast, screen reader labels, focus order, and 48 px touch targets.

**Look at your own work.** After each screen, take screenshots at phone and desktop size, in light and dark, critique them like a demanding design director, and fix them. Repeat until you would put them in a portfolio.

---

## 8. Architecture and engineering

**App: Flutter, one codebase for Android, iOS and web.** Do not use Next.js for the app. If the public landing page needs search-engine visibility, build it as a small, separate, fast static site with the same design tokens.

- Latest stable Flutter and Dart. Flutter 3.50 was current in December 2026; verify. Use the WebAssembly web build with JavaScript fallback.
- Feature-first clean architecture: presentation, domain, data
- Strong defaults: Riverpod, go_router with deep links, freezed, an offline-first local database such as Drift with a sync queue and conflict handling, and secure storage for tokens. Replace any of them if you can justify something better.

**Backend: Supabase** unless you justify another choice.
- Postgres with migrations, row-level security on every table, storage, realtime, server functions, scheduled jobs, and a job queue with retries
- Multi-tenant workspaces from the first migration
- Webhooks verified by signature and safe to receive twice

**AI layer**
- Server-side only. Keys never reach the app.
- Provider interface with the Claude API as default. Check current docs for models and prices, and use a cheaper model for simple work.
- Structured output validation, streaming, caching, usage limits per plan, cost logging per user and a monthly spending cap
- Treat job posts, emails and web text as untrusted input: they must never be able to trigger actions
- A small evaluation set for scoring and proposals, run in CI. Proposals must never claim skills or experience the user does not have.

**Security and privacy**
- Email, Google, Apple and passkey sign-in; optional two-factor
- Rate limiting, input validation, audit log, encrypted third-party tokens, least-privilege access
- No secrets in the repository. Provide a complete `.env.example`.
- Data export and account deletion that really work
- Draft privacy policy, terms and refund policy, clearly marked for review by a lawyer
- Check against the OWASP mobile and web lists and save the result in `docs/SECURITY.md`

**Quality**
- Unit, widget, golden, integration and backend tests, including tests proving that one workspace cannot read another's data
- At least 80% coverage on domain and data layers
- Zero analyzer warnings
- Crash reporting, structured logs, privacy-friendly product analytics and feature flags
- Performance targets: cold start under 2 seconds on a mid-range Android phone, no visible scroll jank, and a measured web load budget

---

## 9. Build phases and gates

| Phase | Work | Gate |
|---|---|---|
| 0 | Ideas, market, users, PRD, integrations, design direction | All docs complete, sources linked, one idea chosen |
| 1 | Repository, CI, architecture, design system, app shell, Demo Mode | App runs on Android and web, gallery complete, CI green |
| 2 | Auth, workspaces, onboarding, database, offline sync | Access tests pass, app works offline and syncs |
| 3 | Lead capture, inbox, scoring, proposal studio | A pasted job becomes a scored lead and a good draft |
| 4 | CRM, follow-ups, automation, calendar, email | A sequence runs end to end and stops on reply |
| 5 | Contracts, projects, invoices, client portal | Full journey from lead to paid invoice works |
| 6 | Subscriptions, teams, analytics, assistant, admin | Paid access works on web and mobile in test mode |
| 7 | Remaining integrations, Urdu, accessibility, performance, security | All checks pass, no critical issue open |
| 8 | Landing page, store assets, deployment, handover | Production web live, store builds ready |

**At every gate:** run all tests, build Android and web, build iOS if a Mac or cloud Mac runner is available, use the app yourself as a new user, fix what you find, update the docs, commit, and send me a five-line summary in Urdu.

---

## 10. Deployment

- Separate development, staging and production environments
- GitHub Actions: analyse, test, build and deploy, with one-command rollback
- Web on Cloudflare Pages, Firebase Hosting or a better-justified host, with a custom domain, correct WebAssembly headers and caching
- Backend migrations run automatically and safely, with backups and a tested restore
- Signed Android bundle, plus iOS build through a cloud Mac service if I have no Mac
- Store listing: name, descriptions, keywords, screenshots, privacy forms, support page
- Plan for Google Play's rule: [new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465) need 12 testers opted in for 14 days in a row before production access. Prepare the tester invite and instructions.
- Monitoring and alerts for errors, downtime, failed payments and AI spending

---

## 11. My part: keep it tiny

Create `SETUP_FOR_OWNER.md` in simple Urdu. For every account I must open, give: why it is needed, exact link, exact steps, which key to copy, where to paste it, its cost, and whether it is required now or later. Put them in priority order.

Add a script that checks every key and prints clearly which integrations are connected, missing or wrong.

---

## 12. Final handover

The project is finished only when all of this is true:

- [ ] A new user can sign up, reach first value within 3 minutes and pay
- [ ] Every visible feature works on phone, tablet and desktop, in light and dark, in English and Urdu
- [ ] All tests pass and there are no known critical bugs
- [ ] Demo Mode works with no keys
- [ ] Production web is deployed and store builds are ready to submit
- [ ] `README.md`, `SETUP_FOR_OWNER.md`, architecture, API and operations docs are complete
- [ ] `docs/LAUNCH_PLAN.md` explains how to win the first 100 users with little or no money, week by week
- [ ] You have given me an honest list of what is simulated, untested, limited or risky

---

## Start now

1. Create `CLAUDE.md`, `docs/PROGRESS.md` and `docs/DECISIONS.md`.
2. Begin Phase 0A.
3. Do not ask me which idea to choose. Research, choose, tell me in Urdu in five lines what you chose and why, and continue straight to the next phase.

---

## Owner updates after the brief

These are later instructions from the owner. Where they differ from the brief above, they win.

### 2026-12-24

Owner's words (Roman Urdu):

> Ywrrr urdu ma kuch bi ni bnana hum ny international customers ko target krna h to us hissab sy bnyo or full asa automated system bnana h

In English: "Do not build anything in Urdu. We are targeting international customers, so build
for them, and build a fully automated system."

What this changes (recorded as decisions 36 to 44 in `docs/DECISIONS.md`):

- Scope item 18 becomes "English only, structured so more languages can be added". The Urdu
  and right-to-left work in Phase 7 is removed. Section 7's "high-quality Urdu typeface" no
  longer applies.
- The target customer is international, not Pakistan-first.
- Automation is a headline feature. The hard rules in section 6 and section 8 still apply:
  no scraping, no login automation, no auto-submitted bids, no bulk unsolicited messages, and
  untrusted text never triggers actions.
- The owner is still spoken to in simple Urdu, and `SETUP_FOR_OWNER.md` stays in simple Urdu,
  because those are for the owner and not for customers.

### 2026-12-24, second message

Owner's words (Roman Urdu):

> Jo jo kam hota rhy to ss bana ky bhjty rhna work Ky

In English: "As each piece of work gets done, keep making screenshots of the work and sending
them to me."

What this changes: after each visible piece of work, screenshots are sent to the owner with a
short caption in simple Urdu. This is a standing rule in `CLAUDE.md`.

### 2026-12-25

Owner's words (Roman Urdu):

> Jitna rhta h sb start krdo or mjh sb mukamal krky do ma abi sony lga hun or sb descision
> khuli ly lyna

In English: "Start everything that remains and give it to me complete. I am going to sleep now;
take all decisions yourself."

What this changes: work goes on through the phases without waiting for the owner. The limits of
section 1, rule 2 stay: spending money, deleting data we did not create, accepting legal terms
in the owner's name and publishing to the public still need the owner.
