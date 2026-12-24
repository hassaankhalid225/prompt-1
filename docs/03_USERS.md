# User research: Tapish

Date: 2026-12-24. Status: desk research only. Nobody was interviewed.

Revised on 2026-12-24 after the owner's instruction of that date: English only, customers
anywhere in the world, and a fully automated system inside fixed limits (decisions 36 to
47).

This document says what freelancers and small agencies want, hate and shrug at, what they
say for and against automation, who we are building for, what we build first, and how the
main journeys should go. It is built from two user-research passes and their fact-checks,
with competitor and idea research from the same folder, `docs/research/raw/`. The product
scope it feeds is in `docs/04_PRD.md`. The decisions it refers to by number are in
`docs/DECISIONS.md`.

Tapish is for freelancers and small agencies in any country who work in English. The
research was planned for a narrower group: freelancers in Pakistan who sell to clients
abroad. Where it has no data for the wider group, this document says so and leaves the gap
open.

---

## 1. Summary

Seven findings shape what we build.

1. **Support is the most common complaint and the most common praise. Features come second.**
   141 complaint voices say they could not reach a person when money or an account was at
   stake ([H1](#h1-support-you-cannot-reach)). 89 praise voices say a person answered fast
   ([W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup)), but the praise rests on
   seven company review pages and is weak. So "a way to reach a real person" is a Must, and
   setup has to work without help, because Tapish has no support team: help pages and a
   contact form, with a person approving every reply (decision 41).
2. **The worst harm comes from tools that hold the user's money or account.** 95 voices
   describe held payouts, closed accounts and lost documents
   ([H3](#h3-my-money-is-held-or-my-account-is-closed)). Tapish never holds or moves client
   money (decision 13). The other side of this: some clients expect a pay button. Software
   firms in Pakistan say they lose Western clients who expect PayPal or Stripe
   ([W9](#w9-it-works-where-i-live)). An invoice can carry the user's own payment link, but
   Tapish has no pay button of its own, and an invoice without one is weaker for clients who
   are used to paying by card.
3. **On marketplaces the pain is paying to apply and hearing nothing. What helps is choosing
   fewer, better jobs, not writing faster.** 77 voices
   ([H4](#h4-paying-to-apply-and-hearing-nothing)). So the score with plain reasons leads,
   and the proposal writer follows (decisions 20 and 22). The evidence that scoring is the
   answer is thinner than the evidence for the pain, and part of it comes from people who
   sell scoring tools ([W8](#w8-knowing-which-leads-are-worth-the-time)).
4. **Happy users of business suites describe one job: proposal, signed contract, invoice,
   paid, in one inexpensive place that does not embarrass them in front of a client.** 53
   voices want it ([W2](#w2-one-light-place-from-proposal-to-paid)). 29 voices describe
   clients who could not open, sign or pay ([H9](#h9-it-embarrasses-me-in-front-of-clients)).
   So client pages need no login and every email carries the PDF (decision 21).
5. **Trust is lost through price rises, broken price promises and billing traps.** 98 voices
   ([H2](#h2-price-rises-broken-price-promises-and-billing-traps)). So the trial needs no
   card (decision 10) and the billing promises are built into the product (decision 11). A
   price promise we later break would hurt more than no promise.
6. **The brief asks for several things users shrug at, and lead-tool users praise two things
   we will not or cannot fully do.** Users shrug at "client opened it" tracking, a client
   portal as a selling point, AI as the headline, dashboards and heavy project planning
   ([section 5](#5-what-people-do-not-care-about)). We build those quietly or not at all.
   Lead-tool users praise fresh job alerts on the phone and automatic bidding
   ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)). We refuse automatic
   bidding and can serve alerts only in part.
7. **People want chores done for them. They fear tools that act in their name.** 20 voices
   praise or ask for follow-ups, payment reminders and billing that go out by themselves
   ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves)). 25 voices
   describe automatic bidding that burned their credits or tools that got an account
   restricted
   ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted)),
   23 describe marketplaces flooded with generated proposals
   ([B2](#b2-generated-proposals-flooding-marketplaces)), and 17 shrug at or resent AI that
   is pushed at them ([B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline)). So the app
   prepares the next step and the user approves it. Automatic sending is limited to
   templates the user approved, sent only to people who wrote in first or whom the user
   added as a client, with a review of the first send and a cancel window (decisions 39 and
   40).

Four limits sit over all seven. Nobody anywhere was interviewed. The people who review
suites are mostly in the US, Canada, the UK and Europe, and first-hand voices from other
countries are few: scattered reviews with a country flag. No source shows that anyone wants
the lead side and the money side in one app; each pain is documented on its own
(`docs/01_IDEAS.md`, section 4, idea 1). And nobody was asked whether they want to hand
this work to an automatic system.

How the evidence sits with the product's four main choices:

- **A fully automated system inside fixed limits (decisions 39 and 40).** This is the
  owner's requirement. The evidence for full automation is mixed
  ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)). It
  supports the default level, Assisted, better than it supports automatic sending. The name
  "Autopilot" needs care: an agency that wants hands-off bidding will read it as the thing
  we refuse.
- **Customers anywhere who work in English (decision 37).** The reviewers of suites and the
  commenters on Hacker News are mostly Western, so the evidence describes freelancers in
  the US, Canada, the UK and Europe best. In those countries the suites already work and
  cost $12 to $36 a month
  ([W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan)). The freelancers the
  suites turn away are the ones this research heard least. One large suite serves only four
  countries; that is shown. That freelancers elsewhere are badly served by the other suites
  is not shown ([H10](#h10-built-for-the-us)).
- **One price in every country (decisions 38 and 47).** Pro at $15 a month is an assumption
  to test. Cheaper tools exist and the large suites cost more
  ([W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan)). No source shows what a
  freelancer in any country will pay for this product. The one estimate the research has
  for a lower-income country puts what an individual in Pakistan would pay at $5 to $9 a
  month (researcher's estimate, `docs/01_IDEAS.md`). $15 is above that.
- **English only (decision 36).** This is the owner's requirement. No community that writes
  in another language was reached, so the research says nothing for or against a second
  language.

---

## 2. How to read this

Read this section before trusting any number below.

### What the research was planned for

The research was planned for freelancers in Pakistan who sell to clients abroad. Tapish is
for freelancers and small agencies in any country who work in English, with automation as
a headline feature (decisions 36 to 40). No research was done for the wider group. So,
before the detail:

- **Countries.** The research looked hardest at how money reaches Pakistan and at bidding
  on marketplaces. For most other countries it has no facts on which suites accept users,
  which payment services work, what a tax invoice must show, or what tools cost against
  local income. The voices it did hear on suites and on Hacker News are mostly from the US,
  Canada, the UK and Europe.
- **Which tools turn people away.** This is shown for HoneyBook (four countries) and Wave
  (the US and Canada). Whether Moxie, Bonsai, Plutio or Indy accept sign-ups from every
  country was not checked ([H10](#h10-built-for-the-us)).
- **Automation.** Nobody was asked about it. The research has reviews of workflows inside
  suites and of automatic bidding tools. It has nothing on an automatic acknowledgement, a
  list of approvals, a cancel window or a log of what was done
  ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)).
- **Price.** No source shows what freelancers in any country will pay for this product.
- **The personas** in section 8 are set in three countries. Each point says what it rests
  on. None rests on an interview.
- **The priority lists** in section 9 follow `docs/04_PRD.md`. Automation at the
  "Assisted" level is a Must there because the owner requires it, and section 9 says how
  much evidence it has.

### What was read

Two researchers read public reviews, discussion threads and articles on 2026-12-24.

| | Suites pass | Leads pass |
|---|---|---|
| Covers | All-in-one business tools: HoneyBook, Bonsai, Moxie, Plutio, Indy, Dubsado, Wave, FreshBooks, Bloom | Marketplaces (Upwork, Fiverr, Freelancer.com, Contra, OnlineJobs.ph) and lead tools (GigRadar, Vollna, browser extensions) |
| Raw file | `0bc_research_voice-suites.json` | `0bc_research_voice-leads.json` |
| Themes | 26 (10 want, 11 hate, 5 do not care) | 34 (13 want, 12 hate, 9 do not care) |
| Source entries | 205 | 255 |
| Entries that are Trustpilot pages | 108, which is 108 / 205 = 53% | 106, which is 106 / 255 = 42% |
| Entries seen only as a search snippet | 14 | 10 |
| Sum of "want" counts | 230 | 210 |
| Sum of "hate" counts | 441 | 308 |
| Sum of "do not care" counts | 34 | 52 |

Across both passes there are 111 separate places: 17 company profiles on Trustpilot, 26
Hacker News threads, 9 app-store or browser-extension listings, 6 vendor forum threads and 53
articles, blogs and other pages.

### The limits

- **Mostly Trustpilot.** The suites researcher estimates that about 80% of the roughly 330
  individual reviews read were on Trustpilot. One Trustpilot entry stands for many reviews,
  so Trustpilot's share of voices is far higher than its 53% and 42% share of entries.
  Seventeen company pages supply most of what follows.
- **The review samples lean to unhappy users, so "hate" counts are inflated.** Both
  researchers opened the one-, two- and three-star pages on purpose. That is why hate
  counts are about twice want counts (441 / 230 = 1.9 and 308 / 210 = 1.5). Do not compare a
  hate count with a want count. The table below shows the overall scores, which are much
  kinder than the low-star pages.
- **Praise is inflated too.** HoneyBook's and Moxie's Trustpilot profiles show that the
  company invites reviews. On GigRadar and Plutio the reviews are labelled unprompted, but
  they are written by customers who chose to write, and they arrive in bursts: 20 of Plutio's
  32 reviews in the last 12 months came in five weeks, and one reviewer there alleges fake
  reviews ([Plutio reviews](https://www.trustpilot.com/review/plutio.com)). The page of
  positive HoneyBook reviews that was read is also a burst, from 30 July to 5 August 2026
  ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6)).
  GigRadar's page is 90% five-star
  ([GigRadar reviews](https://www.trustpilot.com/review/gigradar.io)).
- **Could not be opened:** Reddit (all of it), G2, Capterra (one Dubsado page was opened
  later by a fact-checker), Indie Hackers, the Upwork Community forum, Google Play reviews,
  Facebook groups and YouTube comments. Every Reddit voice below is second-hand, through a
  vendor's blog.
- **Few first-hand voices from outside the US, Canada, the UK and Europe.** For countries
  such as Nigeria, India, the Philippines and Pakistan, what exists is scattered reviews
  with a country flag (mostly low-star reviews of Upwork and Fiverr), one India-based
  commenter on Hacker News, a few news articles and vendor blogs. Only sources written in
  English were read. No community that writes in another language was reached.
- **Nobody was interviewed.** No freelancer, agency owner or client was asked anything.
- **Nobody was asked about automation.** There is no evidence yet on whether users want to
  hand this work to an automatic system.
  [Section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear) sorts what
  the reviews say for and against.
  [Section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply) says what five to
  ten interviews should test first.
- **Suite reviewers are mostly Western, and Hacker News commenters are mostly Western and
  senior.** Hacker News commenters are mainly senior developers in the US and Europe.
  Marketplace reviewers are the exception. Their country flags include Pakistan, Bangladesh,
  India, the Philippines, Nigeria, Turkey, Brazil, Ukraine and Vietnam, as well as the US
  and Europe. Only three or four comments come from the client's side.
- **Pages were read through a tool that summarises them.** The paraphrases below are
  paraphrases of those summaries. Amounts inside reviews are the reviewers' own claims.
- **Trustpilot page numbers drift** as new reviews arrive. A link below opens the right
  company and filter, but the review may have moved to another page.

### What the counts mean

- A **voice** is one review or one comment as the researcher counted it. The raw files call
  this field "distinct sources"; the fact-check found that label wrong, because the numbers
  count individual reviews and comments.
- A **place** is one company's review profile, one discussion thread, one store listing or
  one article. Places are closer to independent sources.
- One review can be counted under more than one theme. Both researchers read some of the
  same pages: the HoneyBook, Bonsai, Moxie and Plutio profiles, three Hacker News threads
  and two articles. So when two counts are added below, the total is an upper limit.
- **Counts are numbers of things read. They are not measurements of the market.**

### How the lists are ranked

Each list is ranked by voices, added across the two files, with the arithmetic shown. Where
the rank is misleading (few places, unchecked sources, people selling something), the item
says so.

Section 6 ranks the same way. It sorts voices from sections 3 to 5 again by one question,
so its counts must not be added to theirs.

### What the fact-checkers covered

| Fact-check file | Verdicts | Verified | Partly verified | Could not verify | Wrong | Gap |
|---|---|---|---|---|---|---|
| `0bc_verify_voice-suites.json` | 47 | 31 | 13 | 2 | 1 | Its copy of the research was cut off inside hate theme 7. The rest of that theme, hate themes 8 to 11 (billing traps, built for the US, lock-in, AI) and all five "do not care" themes were not checked. |
| `0bc_verify_voice-leads.json` | 53 | 35 | 12 | 5 | 1 | Its copy was cut off inside the seventh hate theme. Five later hate themes (billing traps, auto-bidders, tools that get accounts restricted, cold outreach, scope creep) and all nine "do not care" themes were not checked as themes. Some of their sources were checked under earlier themes. |

Every item below has a "Fact-check" line. "Not fact-checked" means the theme fell in one of
the gaps above. Where a verdict was "wrong" the correction is used. Where it was "partly
verified" or "could not verify" the narrower wording is used and labelled.

### Overall scores behind the low-star pages

As shown on Trustpilot on 2026-12-24.

| Company | Score | Reviews | Note |
|---|---|---|---|
| [Upwork](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=5) | 4.2 | 17,632 | Only one- to three-star pages were read |
| [Freelancer.com](https://www.trustpilot.com/review/www.freelancer.com?stars=1&stars=2&sort=recency) | 4.4 | 20,346 | 82% five-star; only one- and two-star pages were read |
| [Fiverr](https://www.trustpilot.com/review/www.fiverr.com?stars=1&stars=2&stars=3&sort=recency) | 3.3 | 16,336 | Only one- to three-star pages were read |
| [HoneyBook](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2) | 4.1 | 778 | Invites reviews |
| [Bonsai](https://www.trustpilot.com/review/hellobonsai.com) | 4.4 | 645 | 9% one-star; two reviews are about a restaurant with the same name |
| [Moxie](https://www.trustpilot.com/review/withmoxie.com) | 4.5 | 555 | Invites reviews; 88% five-star; some reviews are about unrelated businesses |
| [FreshBooks](https://www.trustpilot.com/review/freshbooks.com?stars=1&stars=2) | 3.7 | 1,082 | |
| [Wave](https://www.trustpilot.com/review/waveapps.com?stars=1&stars=2) | 2.9 | 596 | 50% one-star |
| [OnlineJobs.ph](https://www.trustpilot.com/review/onlinejobs.ph?sort=recency) | 3.5 | 300 | |
| [GigRadar](https://www.trustpilot.com/review/gigradar.io) | 4.4 | 214 | 90% five-star, 8% one-star |
| [Plutio](https://www.trustpilot.com/review/plutio.com) | 4.4 | 108 | Praise came in a five-week burst |
| [Contra](https://www.trustpilot.com/review/contra.com?sort=recency) | 2.1 | 80 | |
| [Vollna](https://www.trustpilot.com/review/vollna.com) | 4.6 | 34 | Small base |
| [Indy](https://www.trustpilot.com/review/weareindy.com) | 2.1 | 15 | Very small base |
| [Bloom](https://www.trustpilot.com/review/bloom.io) | 2.8 | 3 | Too few to support a theme |
| [Dubsado](https://www.trustpilot.com/review/dubsado.com) | 3.8 | 2 | Too few to support a theme |
| [Payoneer](https://www.trustpilot.com/review/payoneer.com?stars=1&stars=2) | Withheld | 63,585 | Trustpilot says guidelines were breached and fake reviews removed; 69% five-star, 16% one-star |

### Words and labels

| Word | Meaning here |
|---|---|
| Suite | An all-in-one business tool for freelancers: proposals, contracts, invoices and often payments |
| Marketplace | A site where clients post work and freelancers apply or sell: Upwork, Fiverr and others |
| Lead tool | A paid tool that finds, filters or bids on marketplace jobs for the user |
| Connects | Upwork's paid credits. Each proposal costs some. One Connect costs $0.15 and expires after a year ([Upwork help](https://support.upwork.com/hc/en-us/articles/211062898-About-Connects-costs-uses-balances-and-expiration)) |
| Hacker News | A discussion site used mostly by software developers |
| Voice, place | Defined above |

Labels, as defined in `docs/01_IDEAS.md` section 2:

- **(vendor claim)**: the number comes from a company that sells something related. Nobody
  independent has checked it.
- **(search-snippet only)**: the page could not be opened. The claim rests on the short text
  a search engine showed.
- **not confirmed**: we looked and found no reliable source, or the sources disagree.
- **(modelled estimate)**: a third party's estimate of another company's figures.
- **(researcher's estimate)** and **(proposal, not tested)**: our own judgement, arithmetic
  or suggestion. Not a sourced fact.
- **Prices** are as read on 2026-12-24. Promotions are noted where the research flagged them.

Reviews are paraphrased and reviewers are not named.

---

## 3. What people want

Twelve wants, ranked by voices. The two research files are merged into one list.

| # | Want | Voices (suites + leads) | Places | Fact-check |
|---|---|---|---|---|
| W1 | A real person who answers fast and helps with setup | 45 + 44 = 89 | 7 | Partly verified; praise is weak |
| W2 | One light place from proposal to paid | 36 + 17 = 53 | 9 | Verified, with corrections |
| W3 | Getting paid on time and in full | 15 + 16 + 16 = 47 | 23 | Mostly verified |
| W4 | Follow-ups that run themselves, and a record of what converts | 20 + 19 = 39 | 18 | Verified, but savings are self-reported |
| W5 | A fair, predictable price with a complete cheap plan | 20 + 13 = 33 | 14 | Mostly verified |
| W6 | Real work on the phone | 23 + 10 = 33 | 13 | Verified; many reviews are old |
| W7 | Leads brought to me: fresh alerts and automatic bidding | 0 + 18 + 13 = 31 | 5 | Verified; all from customers of lead tools |
| W8 | Knowing which leads are worth the time | 16 + 14 = 30 | 18 | Partly verified; thin |
| W9 | It works where I live | 16 + 10 = 26 | 21 | Partly verified; two sources dropped |
| W10 | Simple, quick setup | 23 + 0 = 23 | 6 | Verified |
| W11 | A client pipeline I own | 0 + 15 = 15 | 15 | Partly verified |
| W12 | Proposal help that sounds like me | 0 + 13 = 13 | 10 | Mostly verified |

Where three numbers are added, two themes from one file were merged. W5 and W6 tie on
voices; the one with more places is listed first.

### W1. A real person who answers fast and helps with setup

The most common reason for a five-star review of Plutio and Bonsai is that a person answered
quickly and fixed the problem. Reviewers of lead tools say the same about onboarding calls and
staff who adjusted their settings.

- **How many:** 45 + 44 = 89 voices, all Trustpilot reviews, on 7 company profiles (Plutio,
  Bonsai, Moxie, HoneyBook, FreshBooks, GigRadar, Vollna). Both researchers read the Plutio,
  Bonsai and Moxie pages, so 89 double-counts some reviews.
- **Fact-check:** partly verified. The claim holds for the Plutio and Bonsai pages only. On
  Moxie's page about 4 of 15 five-star reviews mention support, and on HoneyBook's about 4 of
  14. Of the 45 suites voices, 16 + 18 = 34 come from two vendor pages. Plutio's praise
  arrived in a five-week burst, and Plutio's own replies admit that a support change in July
  2026 left messages unanswered. Treat this as weak evidence.
- **Examples:**
  - Plutio reviewers praise personal replies from the founder and fixes within a day; several
    say they forgive rough releases because of it
    ([Plutio reviews](https://www.trustpilot.com/review/plutio.com)).
  - A Bonsai reviewer valued help that did not come from an AI that misread the question;
    another wished for instant messaging support
    ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com)).
  - A freelancer in Panama had months of weak results from a lead tool until support staff
    changed the settings
    ([GigRadar reviews, page 2](https://www.trustpilot.com/review/gigradar.io?page=2)).
  - Vollna reviewers praise prompt support and features shipped days after they asked
    ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)).
  - Three FreshBooks reviewers rate it highly because support staff were friendly and
    patient, although the software confused them
    ([FreshBooks reviews](https://www.trustpilot.com/review/freshbooks.com?stars=1&stars=2)).
- **What this means for Tapish:** "a way to reach a real person" is a Must. The harder
  lesson is from the lead tools: their users needed a human to set the tool up. Tapish has
  no support team, so setup must succeed alone: sample data, default scoring rules that work
  on day one, and plain words. Support is help pages and a contact form; the admin panel
  drafts a reply and a person approves it (decision 41). How one founder can answer users
  in every time zone quickly was not researched.

### W2. One light place from proposal to paid

Happy suite users describe the same job: send a proposal or contract, get it signed, send the
invoice, keep the history in one place. Several say it replaced other subscriptions and cost
less.

- **How many:** 36 + 17 = 53 voices on 9 places: 6 Trustpilot profiles (HoneyBook, Bonsai,
  Moxie, Plutio, Wave, Contra), 2 App Store listings and TrustRadius.
- **Fact-check:** verified, with corrections. One reviewer was said to have replaced three
  tools; the review only says the reviewer tried them and prefers HoneyBook. Claims that
  income "nearly doubled" or that conversion rose from 65% to 95% are self-reports. The
  reviews are from self-selected customers, mostly in the US, Canada and the UK.
- **Examples:**
  - HoneyBook reviewers like sending a contract fast and collecting signature and payment in
    one place ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6)).
  - Moxie reviewers call it a tool built for one person running a business, and say the
    cheapest plan feels complete ([Moxie reviews](https://www.trustpilot.com/review/withmoxie.com)).
  - Plutio reviewers have time tracking, contracts, proposals, invoices and scheduling in one
    tool, and one dropped several subscriptions for a lower total
    ([Plutio reviews](https://www.trustpilot.com/review/plutio.com)).
  - A Bonsai reviewer values multi-currency invoices next to contracts and time tracking
    ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com)).
  - A reviewer in Turkey likes contracts, invoices and milestones together on Contra
    ([Contra reviews](https://www.trustpilot.com/review/contra.com?sort=recency)).
- **Counter-evidence:** in a small Hacker News thread (13 comments), three of four
  experienced commenters say a spreadsheet and a PDF invoice are enough
  ([thread](https://news.ycombinator.com/item?id=42607269)).
- **What this means for Tapish:** proposal to contract to invoice in one flow is a Must.
  E-signature is part of the flow, not a reason to buy: the researcher found it was not
  discussed in a 55-comment thread about freelancer contracts
  ([thread](https://news.ycombinator.com/item?id=45330198), not fact-checked). The evidence
  is for the money half on its own. No source shows demand for the money half joined to a
  lead inbox.

### W3. Getting paid on time and in full

People want deposits, milestones, part payments, payment schedules they can change, clear
terms and polite reminders. The aim is to be paid without an awkward conversation.

- **How many:** 15 + 16 (suites: protection from late payment, flexible invoicing) + 16
  (leads) = 47 voices on 23 places: 7 Trustpilot profiles, 7 Hacker News threads, 1 forum
  thread and 8 articles. The researcher saw three entries only as search snippets. The
  fact-checker later opened one of them (the UK and Remote surveys below). The other two are
  not used.
- **Fact-check:** mostly verified. Two claims were removed: a sentence that getting paid is
  harder than finding work (a misreading of one thread), and a comment about clients
  disputing "done" (not found). One advice post is one author's opinion with no reactions.
  One experienced developer reports never having had a client who needed a reminder
  ([thread](https://news.ycombinator.com/item?id=42607269)).
- **Examples:**
  - In a 142-comment thread about a client who would not pay, advice centres on 50% or full
    payment up front for new clients, milestones, late fees written into the contract,
    pausing work at the first delay, and keeping code back until the last payment
    ([thread](https://news.ycombinator.com/item?id=40943343)).
  - An Indy reviewer says invoicing cannot record a part payment
    ([Indy reviews](https://www.trustpilot.com/review/weareindy.com)).
  - HoneyBook reviewers cannot change an amount once set or split a payment across dates;
    one wants a deposit followed by monthly payments; one finds no report of outstanding
    balances ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  - Two Bonsai reviewers cannot download invoices in bulk. One switched tools; the other says
    getting a year of invoices out for tax is slow and broken
    ([Bonsai low-star reviews](https://www.trustpilot.com/review/hellobonsai.com?stars=1&stars=2&stars=3)).
  - One commenter uses a kill fee, small milestones and a clause that work counts as accepted
    unless rejected within a set number of days
    ([thread](https://news.ycombinator.com/item?id=47822940)).
- **Surveys** (the Netherlands, the UK, and one that names no country):
  - Netherlands: in a bank's survey of just over 600 freelancers, 48% were paid late in the
    past year, 18 days late on average, and 19% sometimes had money problems because of it
    ([NL Times](https://nltimes.nl/2025/10/26/nearly-fifth-freelancers-face-financial-problems-due-late-payments)).
  - UK: one in three freelancers is paid late every year
    ([IPSE](https://www.ipse.co.uk/articles/why-freelancers-dont-get-paid-and-what-you-can-actually-do-about-it)).
  - 85% of freelancers have invoices paid late at least some of the time; the sample size is
    not stated ([Remote](https://remote.com/en-au/blog/reversing-late-payment-culture),
    vendor claim).
- **What this means for Tapish:** invoices with deposits, part payments, schedules and
  reminders are a Must. Late fees need care: the UK's legal interest is 8% plus the Bank of
  England rate and cannot be claimed if the contract sets another rate
  ([gov.uk](https://www.gov.uk/late-commercial-payments-interest-debt-recovery/charging-interest-commercial-debt)),
  so no rate may be built in. Late-fee limits elsewhere, and whether our contract clauses
  hold up in any country, were not researched.

### W4. Follow-ups that run themselves, and a record of what converts

People want follow-ups and payment reminders that go out without them remembering, and a
simple record of every lead and what happened to it.

- **How many:** 20 + 19 = 39 voices on 18 places: 5 Trustpilot profiles, 4 Hacker News
  threads, 3 store listings and 6 articles (one entry was a search snippet, not used).
- **Fact-check:** verified, but the benefits are self-reported ("10 to 12 hours a week",
  "the equivalent of an employee"). The claim that advice "converges" on one reminder
  schedule rests on two promotional posts.
- **Examples:**
  - HoneyBook reviewers say automated follow-ups and reminders give them back hours each week
    (self-reported) ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6)).
  - A venue manager gave three stars because the tool is weak at following up unanswered
    enquiries and does not track communication
    ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  - A freelancer tracks every proposal by hand in a spreadsheet to see which jobs convert and
    what the Connects earned back
    ([DEV post](https://dev.to/itsmstfbysl/my-6-month-upwork-journey-what-i-learned-becoming-top-rated-g8j);
    the post has affiliate links).
  - A Vollna reviewer says studying the data took the reply rate from 5.3% to over 11%
    (self-reported, one person) ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)).
  - A long-time freelancer says the most common client complaint is slow or missing replies,
    so answering promptly puts you ahead of most
    ([thread](https://news.ycombinator.com/item?id=43104884)).
- **Counter-evidence:** one commenter says silence after one personal follow-up is itself
  the answer ([thread](https://news.ycombinator.com/item?id=49110248)).
- **What this means for Tapish:** a pipeline with follow-ups that stop on reply is a Must.
  This theme is also the best evidence for Autopilot (decision 39): the automation people
  praise is follow-ups and reminders that go out by themselves
  ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves)). Decision
  40 sets its limits.
  "Reports on what converts" is a Should: solo users do this in a spreadsheet today, and
  agencies want it more (see persona B). A default reminder schedule of one day before the
  due date, then 1, 7, 14 and 21 days after, comes from one promotional post
  ([DEV post](https://dev.to/landolio/the-awkward-truth-about-chasing-unpaid-invoices-and-a-script-that-fixes-it-50o6))
  and is a starting point only (proposal, not tested).

### W5. A fair, predictable price with a complete cheap plan

People want a low plan that does the whole job, a free plan or trial, and a price that does
not jump. Freelance income comes in bursts, so fixed monthly fees feel heavy in a quiet month.

- **How many:** 20 + 13 = 33 voices on 14 places: 8 Trustpilot profiles, 2 forum threads, 2
  Hacker News threads, 1 extension listing and 1 maker post.
- **Fact-check:** mostly verified. One forum thread has no replies. One "free plan" a
  HoneyBook user was eyeing is a photo gallery tool, not a business suite. A maker's claim
  that rival tools cost more than many freelancers earn in a month names no prices.
- **Examples:**
  - Three HoneyBook reviewers ask for more plan levels so they stop paying for parts they
    never use; a fourth says a simpler plan made the cost manageable
    ([HoneyBook low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2)).
  - Moxie reviewers say the cheapest plan feels complete and the yearly discount makes it
    affordable ([Moxie reviews](https://www.trustpilot.com/review/withmoxie.com)).
  - Wave reviewers say the free plan suits a new one-person business; one chose it to avoid
    rising monthly fees ([Wave four- and five-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=4&stars=5)).
  - A GigRadar reviewer in Ukraine asks for cheaper plans for solo freelancers
    ([GigRadar reviews, page 3](https://www.trustpilot.com/review/gigradar.io?page=3)).
  - At least four commenters praise pay-as-you-go top-ups because income is uneven; two
    dislike paying per task ([thread](https://news.ycombinator.com/item?id=43386745)).
- **Prices people compare against**, as read on 2026-12-24:

  | Product | Cheapest paid plan a month | Note |
  |---|---|---|
  | [Upwex](https://upwex.io/pricing) | $7.99 | Upwork helper |
  | [Workup](https://useworkup.com/pricing) | $9; $19 with 5 seats | Free plan too; live since 2026-12-08 |
  | [Moxie](https://www.withmoxie.com/pricing) | $12 ($10 if billed yearly) | Teams plan $40 |
  | [Indy](https://weareindy.com/pricing) | $12.50, billed $300 every 2 years (300 / 24 = 12.50); $25 if billed monthly | Free plan: 3 proposals, 3 contracts, 3 invoices and 3 clients a month |
  | [Bonsai](https://www.hellobonsai.com/pricing) | $15 per user ($9 if billed yearly) | Proposals, contracts and invoices start on the next plan: $25 per user ($19 if billed yearly) |
  | [SnipeWork](https://snipework.com/pricing) | $15 | Free plan with a 60-minute delay |
  | [Plutio](https://www.plutio.com/pricing) | $19 | Lowest plan capped at 9 active clients |
  | [Wave](https://www.waveapps.com/pricing) | $19 | Starter plan is $0 |
  | [Dubsado](https://www.dubsado.com/pricing) | $35 ($335 a year, which is 335 / 12 = $27.92 a month) | The page shows the yearly price. The $35 monthly price comes from a price tracker |
  | [HoneyBook](https://www.honeybook.com/pricing) | $36 ($29 billed yearly; a promotion showed $30) | US, Canada, UK and Australia only |
  | [Vollna](https://www.vollna.com/pricing) | $39 | A Christmas promotion (50% off the first month) was showing |
  | [GigRadar](https://gigradar.io/pricing) | $129 | Agency tool |

- **What this means for Tapish:** decision 38 sets one price in every country: Pro at $15 a
  month or $144 a year (144 / 12 = $12 a month), and Team at $39 a month or $372 a year
  (372 / 12 = $31 a month) for up to 5 people. Pro at $15 is not the cheapest: Upwex, Workup
  and Moxie are lower, and Indy is lower when two years are paid at once. Bonsai's cheapest
  plan is the same $15, or $9 against our $12 when billed yearly, but it leaves out
  proposals, contracts and invoices. Its plan that has them is $25, or $19 billed yearly.
  The larger suites cost more: HoneyBook $36 and Dubsado $35. Decision 47 keeps $15 as an
  assumption to test. Our Free plan sends 3 documents a month in total; Indy's free plan
  sends 3 of each. Pay-as-you-go is praised and we do not offer it. No source shows what a
  freelancer in any country will pay for this product. The one estimate the research has
  for a lower-income country is for Pakistan: individuals there would probably pay $5 to $9
  a month (researcher's estimate, `docs/01_IDEAS.md`, section 4, idea 1). $15 is above
  that. Decision 9 calls the prices assumptions to test on the first 500 sign-ups, and the
  AI allowances inside each plan are provisional too (decision 46).

### W6. Real work on the phone

People like approving, signing and checking work from the phone. They complain when the app
is a cut-down companion and one task needs a phone, a browser and a laptop.

- **How many:** 23 + 10 = 33 voices on 13 places: 5 Trustpilot profiles, 5 store listings, 1
  forum thread, TrustRadius and one page seen only as a search snippet.
- **Fact-check:** verified. Most App Store reviews are from 2019 to 2024. The leads
  researcher calls this evidence "indirect but consistent".
- **Examples:**
  - A HoneyBook reviewer (November 2026) needed a phone browser, the app and a laptop to send
    one invoice from a template
    ([HoneyBook low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2)).
  - Dubsado app reviewers like countersigning and scheduling without a laptop; another says
    many website features are missing
    ([Dubsado on the App Store](https://apps.apple.com/us/app/dubsado/id6447585549?see-all=reviews)).
  - FreshBooks app reviewers (2019 to 2022) say the app does less than the desktop version
    ([FreshBooks on the App Store](https://apps.apple.com/us/app/freshbooks-invoicing-app/id1052884030?see-all=reviews)).
  - A Moxie customer paid for a plan and the app did not work. The company said the customer
    was on an outdated version of its Android app, and gave a refund
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - A browser-extension user gets job alerts only while the PC is on and asks for email
    instead ([extension reviews](https://chromewebstore.google.com/detail/gcjmekbfkkmaccloaoccfiohjnmgkddm/reviews?hl=en)).
- **What this means for Tapish:** phone and web doing the same things is a Must. Offline is
  a different matter: no reviewer asked for offline use. The only support is indirect:
  FreshBooks users locked out for days in December 2026
  ([FreshBooks reviews](https://www.trustpilot.com/review/freshbooks.com?stars=1&stars=2))
  and the 2024 internet disruption in Pakistan
  ([Express Tribune](https://tribune.com.pk/story/2488471/pak-e-lancers-in-a-quandary)).
  Offline for core work is our judgement (decision 23), not a finding. Connection quality in
  the countries where Tapish is sold was not researched.

### W7. Leads brought to me: fresh alerts and automatic bidding

Customers of lead tools praise two things most: filtered job alerts that reach the phone
while a job is fresh, and bidding that runs without them. We will not build the second and
can only partly serve the first.

- **How many:** 18 (alerts) + 13 (automatic bidding) = 31 voices on 5 places: the Vollna and
  GigRadar Trustpilot profiles, two browser-extension listings and one Hacker News comment.
  All are customers of tools that get jobs by methods Tapish must not copy.
- **Fact-check:** verified. Upwork's own rule is stricter than the researcher wrote: any
  script, extension or outside service that sends requests or collects data automatically is
  covered, "job alert or watcher tools that scrape or run searches" are named, and the
  penalty is a temporary restriction or a permanent block
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)).
- **Examples:**
  - Vollna reviewers value fine filters and instant Telegram alerts while jobs are fresh
    ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)).
  - One user moved to an extension after Upwork ended its RSS feeds; another claims 70% less
    search time (self-reported)
    ([extension reviews](https://chromewebstore.google.com/detail/ogkpippnjeanpefmaahcmokejkaeipjo/reviews?hl=en)).
    Upwork ended RSS after 20 August 2024
    ([Upwork help](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation)).
  - Users of another extension complain that alerts arrive 2 to 10 hours late
    ([extension reviews](https://chromewebstore.google.com/detail/gcjmekbfkkmaccloaoccfiohjnmgkddm/reviews?hl=en)).
  - GigRadar reviewers say automatic bidding saves one to two hours a day
    ([GigRadar reviews, page 2](https://www.trustpilot.com/review/gigradar.io?page=2)) and
    costs less than hiring a person to bid
    ([GigRadar reviews, page 1](https://www.trustpilot.com/review/gigradar.io)). Several add
    that it needs effort and tuning.
- **What this means for Tapish:** automatic bidding and scraping are on the Will-not list
  (hard product rules; decision 5). For fresh leads we offer share or paste, forwarded alert
  emails and three permitted job boards: Jobicy, Himalayas and Remote OK (decisions 14 and
  32). Autopilot captures from sources the user connects and never fetches anything from a
  marketplace (decisions 39 and 40). That is weaker than what these reviewers praise.
  Upwork's instant job alerts need its paid Freelancer Plus plan
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/36001273797907-How-to-get-instant-job-alerts)),
  and its job digest emails go only to members with a Rising Talent or Top Rated badge
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation)).
  So forwarding alert emails works only for some users. Whether free Upwork members get
  saved-search emails is not confirmed. This is the widest gap between what lead-tool users
  praise and what we build.

### W8. Knowing which leads are worth the time

People want to know before they spend money or an evening whether a job is worth it: is the
brief clear, is the budget real, does this client hire.

- **How many:** 16 + 14 = 30 voices on 18 places: 5 Trustpilot profiles, 3 Hacker News
  threads, 4 store listings and 6 articles. Two entries were seen only as search snippets and
  are not used.
- **Fact-check:** partly verified, and thin. The clearest statement comes from an author who
  is building a scoring tool of their own. The job-scoring extension has 10 ratings and was last
  updated in November 2023. An old request for client filters has since been met by that
  vendor. A maker's post saying freelancers fear wasting Connects more than writing could not
  be opened and is not used.
- **Examples:**
  - One freelancer went from about 20 applications a day to 5 to 7 by filtering out vague
    posts and low budgets
    ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817);
    the author is building a scoring tool).
  - Four Vollna reviewers single out the step that filters weak job posts
    ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)).
  - A three-year GigRadar user in Portugal says the job-fit filter removes unqualified leads
    in most cases; an older one-star review says the filters let wrong jobs through and
    wasted Connects ([GigRadar reviews, page 2](https://www.trustpilot.com/review/gigradar.io?page=2)).
  - A Contra reviewer complains that no applicant counts are shown before applying
    ([Contra reviews](https://www.trustpilot.com/review/contra.com?sort=recency)).
  - A developer's blog advises applying selectively and skipping vague or crowded jobs
    ([blog post](https://www.vincentschmalbach.com/why-no-one-reads-your-upwork-proposals-anymore/)).
- **What this means for Tapish:** a score with reasons, user-set rules and red flags is a
  Must and the lead feature (decision 20). Be honest about its base: the pain it answers
  ([H4](#h4-paying-to-apply-and-hearing-nothing)) is far better documented than the cure.
  Job scoring is also already sold by several Upwork tools, from $7.99 to $39 a month:
  Upwex at $7.99 ([Upwex](https://upwex.io/pricing)), UpHunt at $27
  ([UpHunt](https://uphunt.io/)) and Vollna at $39
  ([Vollna pricing](https://www.vollna.com/pricing)) (vendor pages). Our difference has to
  be any source, rules the user sets, and reasons in plain words.

### W9. It works where I live

Outside the US, people want to pick the invoice currency for each client, offer ways to pay
other than a card, and have time zones and week start behave. In some countries the hard
part is receiving the money at all. The research shows that best for Pakistan.

- **How many:** 16 + 10 = 26 voices on 21 places: 6 Trustpilot profiles, 3 forum threads, 4
  Hacker News threads and 8 articles. Two entries were seen only as search snippets; the
  fact-check below deals with both.
- **Fact-check:** partly verified. Two sources were dropped: a post about Nigeria (unsourced
  figures) and a claim about Indian freelancers' losses (the cited article does not say it).
  What holds for Pakistan: Stripe's country list has no Pakistan
  ([Stripe](https://stripe.com/global)); residents cannot sign up for Wise directly
  ([TechJuice](https://www.techjuice.pk/wise-raast-integration-pakistan-freelancers/));
  PayPal's status is not confirmed, because sources conflict. For other countries the
  fact-checker read the same Stripe list: it has no Egypt or Bangladesh, marks India as
  "Preview", and puts Nigeria, Kenya, Ghana and South Africa under an "Extended network"
  through a partner. What each status means for one freelancer was not checked.
- **Examples:**
  - A Canadian HoneyBook user wants to choose the invoice currency per client; in May 2026
    another with clients in several countries was thinking of leaving
    ([HoneyBook community](https://community.honeybook.com/money-talk-143/how-to-charge-clients-in-different-currencies-using-honeybook-4084)).
  - A Canadian user wants a way to pay that is not a card, because the user's clients send
    bank e-transfers
    ([HoneyBook community](https://community.honeybook.com/talk-product-7/hb-i-love-you-but-can-we-stop-changing-things-that-arent-broken-5183)).
  - Staff at Pakistani software firms say they lose high-value Western clients who expect
    PayPal or Stripe, and that local banks hold incoming payments for days. An industry
    chairman says freelancers who find clients on their own have the hardest time collecting
    ([Arab News](https://www.arabnews.pk/pakistan/pakistani-freelancers-small-tech-firms-lose-clients-over-payment-gateway-restrictions-3007653);
    statements by industry figures, not measured data).
  - In May 2025 Payoneer raised its fee for withdrawals to foreign-currency accounts in
    Pakistan from 2% to 3% and began charging to receive money; current rates were not
    checked
    ([Express Tribune](https://tribune.com.pk/story/2543768/payoneer-imposes-3-withdrawal-fee-on-pakistani-users-raising-concerns-among-freelancers)).
  - A commenter notes that larger companies seldom pay by card; they use bank transfer or
    their own payment process ([thread](https://news.ycombinator.com/item?id=42897336)).
- **What this means for Tapish:** currency per client, and invoices that show the user's own
  payment details: bank, Payoneer, Wise or any payment link (decision 13). Dates, numbers,
  paper size and tax lines follow the user's region (decision 44). This fits a freelancer
  whose country the card processors leave out. It does not solve the problem in the Arab
  News report: a client who insists on PayPal or a card cannot pay that way unless the user
  has a payment link of their own. Where card processors do work, the user's own link goes
  on the invoice. Tapish has no pay button of its own and never holds money, and for a
  client who is used to a pay button that is weaker. Tax-invoice and e-invoicing rules were
  not researched for any country.

### W10. Simple, quick setup

People choose tools they can understand in an afternoon and reject "complicated apps".

- **How many:** 23 voices, suites file only, on 6 places: 5 Trustpilot profiles and one
  Hacker News thread.
- **Fact-check:** verified. The Hacker News thread is small (13 comments).
- **Examples:**
  - Twelve Wave reviewers call it easy and fine for people who are not bookkeepers
    ([Wave four- and five-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=4&stars=5)).
  - A Moxie reviewer moved from a complicated tool and was set up in hours
    ([Moxie reviews](https://www.trustpilot.com/review/withmoxie.com)).
  - A Bonsai reviewer likes that the timer starts before every detail is filled in
    ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com)).
  - Solo freelancers say a proposed feature list felt overwhelming and that they want a
    simple PDF with a few fields ([thread](https://news.ycombinator.com/item?id=42607269)).
- **What this means for Tapish:** setup in minutes is a Must (PRD principle 7). "With sample
  data" is our answer to the want. No reviewer asked for sample data.

### W11. A client pipeline I own

Established freelancers say their work comes from referrals, former colleagues and long-term
clients. Marketplaces are one channel among several, or just a place to find leads.

- **How many:** 15 places, leads file only: 10 Hacker News threads and 5 articles. Each
  thread counts once however many people commented.
- **Fact-check:** partly verified. Thread titles, dates and scores are confirmed. Two survey
  figures were corrected (below). The voices are mostly senior developers in the US and
  Europe.
- **Examples:**
  - Asked how they landed first projects, most answer former colleagues and referrals, then
    niche communities (302 points) ([thread](https://news.ycombinator.com/item?id=47822940)).
  - About 15 commenters say short-term work comes from their personal network
    ([thread](https://news.ycombinator.com/item?id=43354115)).
  - A senior developer with strong marketplace profiles cannot win work there; replies say
    the best work comes from referrals and that marketplaces are for finding leads only
    ([thread](https://news.ycombinator.com/item?id=49856000)).
  - A PHP developer now treats Upwork as one channel among several
    ([DEV post](https://dev.to/otavio99/why-upwork-isnt-enough-anymore-and-thats-okay-361b)).
- **Surveys:**
  - 62% of freelancers registered on freelancermap, a job platform, name winning clients as
    their top obstacle. 83% of respondents are in Germany. The figure is from one of four
    surveys of about 1,310 to 1,392 people each, not from 5,412 people as first reported
    ([freelancermap report](https://freelancermap.de/files/survey/freelancer-kompass-2026.pdf)).
  - Among 2,250 US workers, the channels used to find freelance work were LinkedIn-type
    sites 51.5%, word of mouth 49.7%, job boards 47.4% and marketplaces 21.5%
    ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)).
- **What this means for Tapish:** this supports decision 4: a pipeline for any source, not
  an Upwork tool. One limit: a lead that came from a marketplace cannot simply be moved into
  a pipeline the user owns. Upwork says work and payment with a client found there must stay
  on Upwork for two years unless a fee is paid; its own example is $8,424 for a $30-an-hour
  freelancer (0.135 x 30 x 2,080 = 8,424)
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/360043723533-What-is-the-Upwork-Conversion-Fee)).
  Sharing contact details before a contract starts counts as "circumvention" and can close
  the account
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/360052511133-Circumvention-and-why-it-s-against-the-rules)).
  Taking payment off the platform can lead to suspension
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/34385274054547-Scams-Frequently-Asked-Questions)).
  So Tapish tags marketplace leads and asks before helping with off-platform steps (decisions
  16 and 34). The pipeline the user fully owns is the one fed by referrals, forms and direct
  enquiries.

### W12. Proposal help that sounds like me

People want help to write faster. What wins, they say, is a short opening that restates the
client's problem, written or edited by the freelancer.

- **How many:** 13 voices, leads file only, on 10 places.
- **Fact-check:** mostly verified. One consultant's blog claims most AI proposals trigger
  spam filters; that claim is unsupported and is not used. Two of the posts carry affiliate
  links or sell a service.
- **Examples:**
  - A consultant wrote proposals as small free consultations on the client's problem and got
    five reviews in about six weeks (one person's account)
    ([thread](https://news.ycombinator.com/item?id=47822940)).
  - A freelancer says clients see only the first one or two sentences, and advises writing
    early cover letters by hand before using AI for volume
    ([DEV post](https://dev.to/itsmstfbysl/my-6-month-upwork-journey-what-i-learned-becoming-top-rated-g8j)).
  - Three Vollna reviewers value the AI cover-letter writer, mainly with their own prompts
    ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)).
  - Another author says a generated draft beats a blank page but edits every one
    ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817)).
- **What this means for Tapish:** an honest draft the user edits and sends is a Must. It
  draws only on the user's profile (PRD principle 3). Text written by AI is never sent
  until the user has approved that exact text, at every automation level (decision 40).
  Drafting alone is not a reason to pay: Upwork now lets a freelancer's own AI assistant
  draft a proposal for free, with the user confirming each submission
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP)).
  That supports decision 22: AI is not the headline.

---

## 4. What people hate

Twelve hates, ranked by voices. Remember that low-star pages were read on purpose, so these
counts are inflated compared with section 3.

| # | Hate | Voices (suites + leads) | Places | Fact-check |
|---|---|---|---|---|
| H1 | Support you cannot reach | 87 + 54 = 141 | 16 | Verified; one detail not found |
| H2 | Price rises, broken price promises and billing traps | 51 + 29 + 18 = 98 | 14 | Price rises verified; billing traps not fact-checked |
| H3 | My money is held or my account is closed | 51 + 44 = 95 | 15 | Partly verified; narrower than the title |
| H4 | Paying to apply and hearing nothing | 0 + 48 + 29 = 77 | 21 | Mostly verified; several sources second-hand |
| H5 | Bugs, outages and changes that break things | 73 + 0 = 73 | 8 | Verified |
| H6 | Fees I cannot avoid | 30 + 28 = 58 | 15 | Partly verified; several figures corrected |
| H7 | Too complicated | 35 + 23 = 58 | 14 | Partly verified |
| H8 | AI spam, and AI pushed on me | 13 + 23 = 36 | 22 | Leads side partly verified; suites side not fact-checked |
| H9 | It embarrasses me in front of clients | 29 + 0 = 29 | 8 | Partly checked |
| H10 | Built for the US | 27 + 0 = 27 | 14 | Not fact-checked as a theme |
| H11 | Tools that put my account at risk | 0 + 15 + 10 = 25 | 8 | Not fact-checked as themes; main sources confirmed elsewhere |
| H12 | Lock-in and lost data | 16 + 8 = 24 | 11 | Suites side not fact-checked; leads items confirmed |

H6 and H7 tie on voices; the one with more places is listed first.

### H1. Support you cannot reach

The most frequent complaint in everything read. A chatbot answers first, there is no phone,
tickets close by themselves or wait for weeks, and nobody can step in when money or the
account is blocked.

- **How many:** 87 + 54 = 141 voices on 16 places: 15 Trustpilot profiles and one App Store
  listing. Almost all are from low-star pages.
- **Fact-check:** verified. Two details are not used: an Indy reviewer said to have waited
  six months (not seen), and Upwork reviewers said to need a paid plan to escalate (not
  found on the pages opened).
- **Examples:**
  - Sixteen Wave reviewers describe no phone, a bot only, and tickets unanswered for a month
    or more, even on paid support; one reports an 81-day wait
    ([Wave low-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=1&stars=2)).
  - HoneyBook reviewers say support starts with a bot and has no phone line; one says a chat
    ticket closes if not answered within four hours (one reviewer's account, not a confirmed
    policy) ([HoneyBook low-star reviews, page 4](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=4)).
  - Fifteen Fiverr sellers, three of them in Pakistan, describe template or AI-style replies
    and tickets closed without a fix
    ([Fiverr low-star reviews](https://www.trustpilot.com/review/www.fiverr.com?stars=1&stars=2&stars=3&sort=recency)).
  - A Moxie customer's two emails got no reply; the company answered that it does not usually
    give support by email and pointed to live chat and an AI bot
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - Freelancer.com reviewers say support asks for a paid plan before it will help
    ([Freelancer.com low-star reviews](https://www.trustpilot.com/review/www.freelancer.com?stars=1&stars=2&sort=recency)).
- **What this means for Tapish:** a way to reach a real person is a Must, on every plan. A
  bot must never be the only door. Decision 41 sets support as help pages and a contact
  form; the admin panel drafts a reply and a person approves it. One caution from these
  reviews: template and AI-style answers are part of the complaint, so an approved draft
  must answer the question that was asked. Complaints are worst when money or access is
  blocked, and Tapish holds neither the user's money nor their marketplace account, so it
  should cause fewer such emergencies (our reasoning, not a finding). What it costs one
  founder to answer every user was not researched.

### H2. Price rises, broken price promises and billing traps

Three linked complaints: the price jumps for existing customers, a written price promise is
not honoured, and the billing itself is a trap (silent renewal, a charge after cancelling,
no refund).

- **How many:** 51 (price rises) + 29 (billing traps), both suites file, + 18 (leads file) =
  98 voices on 14 places: 11 Trustpilot profiles, 1 forum thread, 1 news article and
  TrustRadius.
- **Fact-check:** the price-rise part is verified with one correction (below). The suites
  billing-trap theme and the leads billing theme were **not fact-checked**; two of their
  items were seen by a fact-checker under other themes.
- **Examples:**
  - HoneyBook raised its monthly prices in February 2025: $19 to $36, $39 to $59 and $79 to
    $129. That is (36 - 19) / 19 = 89%, (59 - 39) / 39 = 51% and (129 - 79) / 79 = 63%. The
    old prices and the date, 4 February, come from a news report of 24 January 2025
    ([Fstoppers](https://fstoppers.com/business/honeybooks-price-hike-coming-heres-what-need-know-and-how-save-690584)).
    HoneyBook's own article on the change could not be opened. Its price page shows the new
    prices ([HoneyBook pricing](https://www.honeybook.com/pricing)). The research first gave
    $125 for the top plan. The price page says $129. One fact-checker read $129 in the
    report; another saw $125 in a search snippet of it. Reviews about the rise were still
    arriving in December 2026.
  - Reviewers report their own jumps: about $200 to over $600 for the same product, and $35
    to $129 a month (self-reports)
    ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  - Indy reviewers bought on a written price lock and left when it was not honoured; one says
    the yearly price went from about $53 to over $200. Indy has only 15 reviews in total
    ([Indy reviews](https://www.trustpilot.com/review/weareindy.com)).
  - A reviewer was charged $399 by a lead tool after asking for auto-renewal to be turned
    off. The researcher notes that the founder later refunded it
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
  - A HoneyBook reviewer was charged for a full year with no warning, and a Bonsai reviewer
    was billed for about ten months on a forgotten test account (not fact-checked)
    ([HoneyBook low-star reviews, page 4](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=4),
    [Bonsai low-star reviews](https://www.trustpilot.com/review/hellobonsai.com?stars=1&stars=2&stars=3)).
- **What this means for Tapish:** the 21-day trial needs no card, so it cannot end in a
  surprise charge (decision 10). The billing promises are part of the product: the price
  stays the same while subscribed, a reminder comes 7 days before a yearly renewal, cancelling
  is done inside the app, access lasts to the end of the paid period, and export is never
  locked (decision 11). A plan limit never deletes or hides data (PRD section 4). One
  warning: Indy's reviewers are angriest about a promise that was made and then broken. Our
  promise that the price stays the same must be one we can keep.

### H3. My money is held or my account is closed

The most damaging complaints. A suite that is also the payment processor, or a marketplace
that holds earnings, can delay a payout, freeze it, refund the client or close the account.
Sometimes the documents go with it.

- **How many:** 51 + 44 = 95 voices on 15 places: 10 Trustpilot profiles, 2 App Store
  listings, 1 Hacker News thread and 2 articles.
- **Fact-check:** partly verified, and narrower than the title. Of 18 HoneyBook reviewers in
  this theme, about half describe a real freeze or closure; the rest describe slow payouts.
  Thirteen of the 51 suites voices are Payoneer reviews, and Payoneer's low-star page is a
  minority view (16% one-star among 63,585 reviews). Two Upwork items and one Fiverr item
  could not be found again and are not used. Fiverr presented its 2024 "unavailable" label
  on Pakistani sellers as temporary protection during internet trouble, and reports were
  mixed ([Express Tribune](https://tribune.com.pk/story/2488471/pak-e-lancers-in-a-quandary)).
- **Examples:**
  - In December 2026 a HoneyBook user's business was flagged by the payment system, the
    account was shut and the documents were lost
    ([HoneyBook recent low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&stars=3&sort=recency)).
  - Bonsai reviewers report a first payment held for two weeks, and one describes almost
    $20,000 in limbo (reviewers' own figures)
    ([Bonsai low-star reviews](https://www.trustpilot.com/review/hellobonsai.com?stars=1&stars=2&stars=3)).
  - Ten Wave reviewers report payouts blocked after approval, repeated identity checks and a
    bank payment held for 14 days
    ([Wave low-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=1&stars=2)).
  - A Fiverr seller in Pakistan could not withdraw $318.62 after the stated 90 days; sellers
    in four other countries report permanent bans
    ([Fiverr low-star reviews](https://www.trustpilot.com/review/www.fiverr.com?stars=1&stars=2&stars=3&sort=recency)).
  - A Contra reviewer reports $1,500 reversed after the work was finished
    ([Contra reviews](https://www.trustpilot.com/review/contra.com?sort=recency)).
  - An Upwork freelancer in Nigeria was blocked over slow identity checks after earning more
    than $40,000
    ([Upwork low-star reviews, page 5](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=5)).
- **What this means for Tapish:** Tapish never holds or moves client money, so it cannot
  freeze it (decision 13). The fact-check adds that this risk comes with payment processing
  itself: any suite that processes payments inherits the processor's risk reviews. Tapish
  must also avoid the second half of the harm, which is losing documents when an account has
  a problem. Nothing is deleted when a plan ends, and export works on every plan (PRD
  principle 8). Tapish cannot protect a user from a hold by their marketplace, bank or
  Payoneer.

### H4. Paying to apply and hearing nothing

The loudest complaint about marketplaces. Freelancers buy credits, spend them on proposals,
and get no view and no reply. Many believe a large share of posts are fake or will never hire.

- **How many:** 48 (paying to apply) + 29 (fake and ghost posts), both leads file, = 77
  voices on 21 places: 5 Trustpilot profiles, 3 Hacker News threads, 1 App Store listing and
  12 articles. Six of the 12 are pages on one vendor's news site that summarise Reddit posts.
  Three entries were seen only as search snippets and are not used.
- **Fact-check:** mostly verified. These are unhappy reviewers; Upwork's overall score is
  4.2. Corrections: Upwork does return Connects when the client cancels a job before hiring
  or when Upwork removes the post, but not when a job simply expires without a hire
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/57221525626643-Connects-charges-returns-refunds-and-transaction-history)).
  The vendor's Reddit summaries are unverified stories, so their numbers are not repeated.
  One vendor's count of posts that close without a hire is not repeated either: nobody
  independent has checked it. A statement that Upwork calls scams rare could not be found.
- **Examples:**
  - A reviewer in Pakistan spent over 400 Connects to win one job and notes they are gone
    even if the client never opens the proposal. At list price that is 400 x $0.15 = $60
    ([Upwork low-star reviews, page 3](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=3)).
  - A highly rated freelancer in Panama sent 100 proposals without winning a job and quit
    ([Upwork low-star reviews, page 5](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=5)).
  - Thirteen Upwork reviewers, across the five low-star pages read, say many listings are
    fake, never hire, give no budget or ask for free test work. Upwork's own help has listed
    "ghost job posts" as not allowed since 27 October 2026
    ([Upwork help](https://support.upwork.com/hc/en-us/articles/56862117008659-Working-with-Clients-on-Upwork-Expectations-for-Job-Posts-Scope-and-Payments)).
  - One user's 90 days, second-hand: 49 proposals, 7 viewed, 3 interviews, 2 hires
    ([DEV post](https://dev.to/mxomasuku/the-people-on-the-other-side-of-your-upwork-proposal-4pno)).
  - A reviewer in Bangladesh used about 1,000 Connects through a bidding tool for one reply
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
- **What this means for Tapish:** this is the pain the score is for: decide before spending.
  Two limits. First, Tapish sees only what the user pastes or shares. It never looks up a
  client's history on a marketplace (decision 5), so a "this client rarely hires" flag works
  only when that fact is in the pasted text. What the app cannot know it shows as unknown
  (PRD principle 3). Second, a score saves money only if the user acts on it; nothing in the
  research measures that.

### H5. Bugs, outages and changes that break things

Glitches in front of clients, slow pages, features removed or moved without warning, and
outages that last days.

- **How many:** 73 voices, suites file only, on 8 places: 6 Trustpilot profiles, 1 forum
  thread and 1 App Store listing.
- **Fact-check:** verified. The FreshBooks outage in December 2026 was an attempted
  cyberattack; FreshBooks isolated its systems and service returned on 20 December
  ([Accounting Today](https://www.accountingtoday.com/news/freshbooks-returns-after-2-day-outage-from-attempted-cyberattack)).
- **Examples:**
  - Nineteen HoneyBook reviewers describe features and time tracking removed without notice,
    workflow links that do not advance, and errors after updates
    ([HoneyBook low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2)).
  - FreshBooks reviewers were locked out for between about 30 hours and 5 days in December
    2026 and could not send invoices
    ([FreshBooks reviews](https://www.trustpilot.com/review/freshbooks.com?stars=1&stars=2)).
  - Plutio reviewers report invoices and emails that were not sent and double bookings in the
    calendar; even satisfied users mention uneven releases
    ([Plutio low-star reviews](https://www.trustpilot.com/review/plutio.com?stars=1&stars=2&stars=3)).
  - A long-time HoneyBook user asks the company to stop changing things that are not broken
    ([HoneyBook community](https://community.honeybook.com/talk-product-7/hb-i-love-you-but-can-we-stop-changing-things-that-arent-broken-5183)).
- **What this means for Tapish:** the Must list is built first and polished most (PRD
  section 8). Every email carries the PDF, so a document exists outside the app if the app is
  down. No feature that holds user data is removed without export. No public promise about
  uptime. The brief's scope is wide, and every extra module is more surface for this
  complaint (our judgement).

### H6. Fees I cannot avoid

People resent a percentage taken on top of a subscription, most of all when they cannot turn
card payments off. On marketplaces they resent costs that stack: the service fee, Connects,
boosts, a paid plan and withdrawal charges.

- **How many:** 30 + 28 = 58 voices on 15 places: 8 Trustpilot profiles, 1 forum thread, 1
  Hacker News thread and 5 articles (one a search snippet, not used).
- **Fact-check:** partly verified, with figures corrected. Upwork's freelancer fee is 0% to
  15% per contract, shown before the proposal is sent; it is not a flat 15%
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/211062538-Learn-about-the-Freelancer-Service-Fee)).
  Fiverr's 20% could not be confirmed on Fiverr's own page (search-snippet only). An
  affiliate article's "3% commission" is not HoneyBook's fee list, which shows cards from
  2.9% + 25c and bank payments at 1.5% ([HoneyBook pricing](https://www.honeybook.com/pricing)).
  No Bonsai fee figure is given here because its fee page could not be read. A request for
  "invoices without a payment processor" in the HoneyBook forum was not found.
- **Examples:**
  - HoneyBook reviewers cannot switch off card payments or remove the card option
    ([HoneyBook low-star reviews, page 2](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=2)).
  - A HoneyBook user says the company makes more money from the user's business than the
    user does
    ([HoneyBook community](https://community.honeybook.com/money-talk-143/honeybook-your-direct-competitors-have-begun-taking-your-users-4068)).
  - FreshBooks reviewers saw the fee on saved cards go from 2.9% to 3.5% at short notice; one
    paid 1% on a $25,555 bank payment, which is 0.01 x 25,555 = $255.55
    ([FreshBooks reviews](https://www.trustpilot.com/review/freshbooks.com?stars=1&stars=2)).
  - Twenty-one Upwork reviewers describe stacked costs
    ([Upwork low-star reviews, page 3](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=3)).
    Since 1 September 2026 Upwork also charges $2.99 for each withdrawal to a US bank account
    when the freelancer's tax address is outside the US
    ([Upwork help](https://support.upwork.com/hc/en-us/articles/227022468-Direct-to-U-S-Bank-timing-and-fees-explained)).
  - A Bonsai reviewer says the reviewer's own Stripe connection was cut after a payments
    update and a fee appeared on the invoices
    ([Bonsai low-star reviews](https://www.trustpilot.com/review/hellobonsai.com?stars=1&stars=2&stars=3)).
- **What this means for Tapish:** a flat subscription and no percentage of anything
  (decision 13). Reminders are part of the plan, not a paid extra.

### H7. Too complicated

Beginners cannot get an invoice working. Long-time users say redesigns made simple tasks
slower. Powerful tools need weeks of setup or a hired specialist.

- **How many:** 35 + 23 = 58 voices on 14 places: 5 Trustpilot profiles, 3 Hacker News
  threads, 2 store listings and 4 articles or review sites. Two entries were search snippets.
- **Fact-check:** partly verified. A fact-checker opened Capterra's Dubsado page, which
  supports a "severe learning curve" and people who specialise in setting Dubsado up; "weeks
  of setup" as a stated length was not seen. The leads fact-check stopped inside this theme.
- **Examples:**
  - Twenty HoneyBook reviewers find it hard to learn; one could not set up invoices after
    four months ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  - Dubsado reviewers describe a severe learning curve and a setup that is a major job
    ([Capterra](https://www.capterra.com/p/206389/Dubsado/reviews/)).
  - A Moxie reviewer found setup much harder than expected; another spent many days importing
    four years of data
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - A veteran freelancer tried many invoicing tools and low-end CRMs and found none worth the
    trouble; another is leaving FreshBooks because it does more than needed
    ([thread](https://news.ycombinator.com/item?id=42607269)).
  - Two otherwise happy GigRadar reviewers say its search syntax takes time to learn
    ([GigRadar reviews](https://www.trustpilot.com/review/gigradar.io)).
- **What this means for Tapish:** five places in the navigation, a scored lead in three
  minutes, automation that starts with safe defaults and needs no setup, and the rule
  builder, team roles and API kept out of the way until wanted (PRD principle 7).

### H8. AI spam, and AI pushed on me

Two different angers. On marketplaces, clients and freelancers both say AI-written proposals
have flooded listings. Inside suites, users resent AI features they did not ask for.

- **How many:** 13 + 23 = 36 voices on 22 places: 6 Trustpilot profiles, 6 Hacker News
  threads, 1 forum thread, 1 App Store listing and 8 articles (one a search snippet, not
  used).
- **Fact-check:** the leads side is partly verified: the Reddit quotes are second-hand
  through a vendor's blog, and "80% to 90%" is one client's guess. The suites side was **not
  fact-checked**.
- **Examples:**
  - A client says the flood of automated replies broke the old marketplace model and the
    answer is less noise, not more automation
    ([thread](https://news.ycombinator.com/item?id=49856000)).
  - Second-hand: a client guesses that 80% to 90% of proposals are AI-written and hid an
    instruction in the job post to catch them
    ([GigRadar blog](https://gigradar.io/blog/ai-proposals-upwork), vendor, quoting Reddit).
  - A developer argues that AI makes polished, generic proposals easy, so clients lean on
    ranking and shortlists. The post cites Upwork's active clients falling from 872,000 in the
    first quarter of 2024 to 785,000 at the end of 2025
    ([blog post](https://www.vincentschmalbach.com/why-no-one-reads-your-upwork-proposals-anymore/)).
  - Five HoneyBook reviewers describe AI prompts and AI features they did not want (not
    fact-checked)
    ([HoneyBook low-star reviews, page 2](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=2)).
  - A Plutio reviewer says the AI assistant made up proposal content (not fact-checked)
    ([Plutio low-star reviews](https://www.trustpilot.com/review/plutio.com?stars=1&stars=2&stars=3)).
- **What this means for Tapish:** a draft may use only what is in the user's profile (PRD
  principle 3). Text in a job post is never an instruction, and a post that tries to instruct
  an AI gets a red flag (PRD section 7, "Untrusted text"). Text written by AI is never sent
  until the user has approved that exact text, and the app never submits anything on a
  marketplace (decision 40). AI is described by what it does and is never the headline
  (decision 22). Every AI step has a by-hand path.

  This theme is the main caution for Autopilot (decision 39). At the default level,
  Assisted, the app prepares drafts that the user did not ask for and puts them in a list
  called Approvals. Five HoneyBook reviewers resent AI features they did not ask for, so
  prepared drafts must wait quietly and be easy to turn off. At the top level, messages
  built from templates the user approved go out without a tap. They go only to people who
  contacted the user first or whom the user added as a client, with a review of the first
  send, a cancel window, sending limits, quiet hours and stop on reply (decision 40; PRD
  section 6). Nobody in the research was asked
  how much they would hand to a tool.
  [Section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear) sets the
  evidence for and against side by side.

### H9. It embarrasses me in front of clients

Different from ordinary bugs: the client sees the failure. Clients cannot sign, get an error
when paying, must log in or give an email to open a file, or are told to download an app.

- **How many:** 29 voices, suites file only, on 8 places: 6 Trustpilot profiles, 1 App Store
  listing and TrustRadius.
- **Fact-check:** partly checked. The fact-checker's copy ended inside this theme. The
  HoneyBook and TrustRadius items it sampled are confirmed; the rest were not checked here.
- **Examples:**
  - HoneyBook reviewers report clients who could not sign, another business's PDF attached to
    their emails, and clients who could see each other's card numbers
    ([HoneyBook low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2)).
  - A reviewer says clients had trouble paying, the firm lost clients and it moved payments
    elsewhere ([TrustRadius](https://www.trustradius.com/products/honeybook/reviews)).
  - A Moxie reviewer's clients in two countries hit login, document and invoice errors
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - Clients using Bloom's portal on a phone were prompted to download the full app (Bloom has
    only 3 reviews) ([Bloom reviews](https://www.trustpilot.com/review/bloom.io)).
  - A commenter's business clients ignored payment links; the PDF went to their accounts
    department anyway ([thread](https://news.ycombinator.com/item?id=42607269)).
- **What this means for Tapish:** client pages with no login is a Must. Proposal, contract
  and invoice open from one link in a light web page, and every email also carries the PDF
  (decision 21). The client's side needs its own testing on ordinary phones. Automatic
  sending adds one more way to fail in front of a client. That is why the first send of
  every rule is reviewed and every send has a cancel window (decision 40).

### H10. Built for the US

Tools are unavailable or cut down outside a few countries, assume one currency and card
payments, and connect to payment services that exclude the user's country.

- **How many:** 27 voices, suites file only, on 14 places: 4 Trustpilot profiles, 1 forum
  thread, 1 Hacker News thread and 8 articles or vendor pages. Two entries were search
  snippets.
- **Fact-check:** **not fact-checked as a theme.** Sources it shares with
  [W9](#w9-it-works-where-i-live) were checked there.
- **Examples:**
  - HoneyBook says it serves businesses in the US, Canada, UK and Australia and offers a
    waiting list for others
    ([HoneyBook blog](https://www.honeybook.com/blog/honeybook-now-available-uk-australia),
    vendor page). Its country form lists Pakistan as unsupported
    ([HoneyBook pricing](https://www.honeybook.com/pricing), as recorded in
    `docs/01_IDEAS.md`).
  - A HoneyBook user moving from the US to the UK was told by another user to keep a US bank
    account or use a VPN
    ([HoneyBook community](https://community.honeybook.com/talk-product-7/expand-honeybook-outside-the-us-and-canada-5304)).
  - Wave stopped taking new sign-ups outside the US and Canada on 30 November 2020
    ([BetaKit](https://betakit.com/waves-decision-to-shift-focus-to-canada-us-prompts-competitor-to-publicly-stir-the-pot/),
    old; the competitor fact-check confirmed the date from search snippets only).
  - Moxie reviewers note a calendar that ignores a Monday week start and only two payment
    services ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - Two vendor pages, which are not voices and are not in the count: Bonsai's own payments
    work in the US, Canada, the UK and Australia only; elsewhere it connects to Stripe,
    except in India, or to PayPal
    ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports),
    verified). Dubsado's payments cover roughly 37 to 40 countries
    ([Dubsado help](https://help.dubsado.com/en/articles/15920230-connect-with-dubsado-payments),
    search-snippet only).
- **What this means for Tapish:** this is part of the reason Tapish is for freelancers in
  any country (decision 37), and it matters most to personas B and C. Nothing in Tapish
  depends on the user's country: currency per client, the user's own payment details, and
  dates, time zones and week start that follow the user's region (decision 44). The limit
  of the evidence:
  "four countries" is a fact about HoneyBook, and "two countries" a fact about Wave. Whether
  Moxie, Bonsai, Plutio or Indy turn users away at sign-up in any country was not
  researched. Their reviewers include people in the Philippines, India and South Africa. So
  "under-served" is shown for two tools, not for all of them.

### H11. Tools that put my account at risk

Users of browser extensions and bidding services report that the marketplace restricted or
banned their account, and that automation burned through credits.

- **How many:** 15 (auto-bidders that burn Connects) + 10 (tools that get accounts
  restricted), both leads file, = 25 voices on 8 places: 2 Trustpilot profiles, 3 Hacker News
  threads, 2 extension listings and 1 deals site.
- **Fact-check:** **not fact-checked as themes**, but the main sources were confirmed under
  other themes. Cause is unproven in each case; the vendors deny a link.
- **Examples:**
  - Five reviewers of one extension say Upwork restricted or banned them after using it; the
    developer says there is no evidence of a link
    ([extension reviews](https://chromewebstore.google.com/detail/gcjmekbfkkmaccloaoccfiohjnmgkddm/reviews?hl=en)).
  - A freelancer's account was flagged while using an extension that only read the page.
    Upwork's message cited bots or scrapers and said to switch such tools off
    ([thread](https://news.ycombinator.com/item?id=45931298)).
  - A ten-year-old Upwork account was restricted a few weeks after its owner started an
    automatic bidding service; the company says the decision was Upwork's
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
  - A reviewer says about 600 Connects went in four days with poor results; the company says
    654 Connects across 44 proposals. That is 654 x $0.15 = $98.10 at list price (same page).
- **What this means for Tapish:** "never put the user's accounts at risk" is PRD principle 1
  and a reason to choose us. No extension, no log-in to other sites, no automatic bids
  (decision 5). Autopilot never submits, sends or fetches anything on a marketplace
  (decision 40). The word needs explaining wherever it appears, because these reviewers use
  "automation" for the tools that hurt them.

  To be exact about our own risk: pasting a job's text is not expressly permitted by Upwork's
  terms, and two of their clauses are broad enough to be read against it
  (`docs/05_INTEGRATIONS.md`, the part on Upwork). The user is told so before the first paste
  (decision 16). Nobody has data on whether marketplaces act against people who paste.

### H12. Lock-in and lost data

People stay with a tool they dislike because moving contracts, client history and templates
out is too hard. Others lost documents when an account was shut, downgraded or cancelled.

- **How many:** 16 + 8 = 24 voices on 11 places: 7 Trustpilot profiles, 1 forum thread, 1
  Hacker News thread, 1 extension listing and 1 article.
- **Fact-check:** the suites theme was **not fact-checked**. One correction from elsewhere:
  the statement "I will renew only because moving is too hard" is one person's, not two. The
  leads items are confirmed.
- **Examples:**
  - A HoneyBook user plans to renew only because moving the data out is so difficult
    ([HoneyBook community](https://community.honeybook.com/talk-product-7/hb-i-love-you-but-can-we-stop-changing-things-that-arent-broken-5183)).
  - A HoneyBook user's logged hours were at risk when time tracking was removed; the company
    says the data stays available
    ([HoneyBook recent low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&stars=3&sort=recency)).
  - An Indy user's old proposals were deleted when the account went back to the free plan
    (not fact-checked) ([Indy reviews](https://www.trustpilot.com/review/weareindy.com)).
  - A GigRadar reviewer could not remove stored card details (the company says it removes
    them on request); another objected to giving access to the marketplace account before
    seeing a demo
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
- **What this means for Tapish:** export and deletion on every plan, without contacting
  support, are a Must (PRD principle 8; decision 11).

### Two thinner complaints

- **Cold outreach feels slimy and gets ignored.** 10 voices on 9 places, leads file, not
  fact-checked. About 12 commenters in one thread say selling themselves feels awkward
  ([thread](https://news.ycombinator.com/item?id=43354115)). Two one-star reviews of a lead
  tool are only about its unsolicited marketing emails
  ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
  This fits the hard rule against bulk or cold outreach: no message goes to a person who has
  not contacted the user or been added as a client (decision 40).
- **Scope creep and free test work.** 6 voices on 6 places, leads file, not fact-checked.
  The evidence is thin because Reddit could not be opened. One commenter adds about 25% to
  project hours for meetings and charges for delays the client causes
  ([thread](https://news.ycombinator.com/item?id=48038988)). Scope and milestones belong in
  the proposal and contract; nothing more can be concluded.

---

## 5. What people do not care about

Eight things people shrug at, ranked by voices. These lists are short for a reason: people
write reviews about what hurts, not about what bores them. **None of these themes was
fact-checked as a theme.** Both fact-checkers' copies of the research ended before the "do
not care" lists. Where a single source was checked under another theme, the item says so.

The brief (`docs/00_BRIEF.md`) asks for five of the eight. The table says what we do about
each.

| # | People shrug at | Voices (suites + leads) | Places | Does the brief ask for it? | What we do |
|---|---|---|---|---|---|
| D1 | AI as the headline | 9 + 8 = 17 | 9 | Yes: AI proposal studio and AI assistant | Build both. Never lead with "AI" |
| D2 | More modules and heavy project planning | 11 + 4 = 15 | 7 | Yes: projects, time, automation builder, analytics, admin panel | Build as Should, out of the way. Heavy planning is on the Will-not list |
| D3 | Built-in card processing and pay links | 8 + 6 = 14 | 8 | No | Do not build |
| D4 | More and faster proposals | 4 + 7 = 11 | 8 | No | Never sell speed or volume |
| D5 | Paid visibility: boosts, paid plans, badges | 0 + 11 = 11 | 7 | No | Nothing to build. Never sell "visibility" |
| D6 | Dashboards, health scores and scores without reasons | 2 + 5 = 7 | 4 | Yes: analytics | Reports on what converts as Should. No health scores. Every score shows reasons |
| D7 | A client portal as a selling point | 0 + 5 = 5 | 4 | Yes: client portal | Build as Should, quietly |
| D8 | "Client opened it" tracking | 0 + 2 = 2 | 2 | Yes: view tracking | Build as Could, quietly |

D4 and D5 tie on voices; the one with more places is listed first.

### D1. AI as the headline

Nobody in the research asks for "AI". People accept it when it removes a chore and reject it
when it is pushed at them, wrong, or used to justify a price rise.

- **How many:** 9 + 8 = 17 voices on 9 places: 5 Trustpilot profiles, 1 forum thread, 1
  Hacker News thread and 2 articles (one a search snippet, not used).
- **Examples:**
  - Five HoneyBook reviewers describe AI prompts and AI features as unwanted
    ([HoneyBook low-star reviews, page 2](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=2)).
  - HoneyBook forum members say added AI does not justify the price rise
    ([HoneyBook community](https://community.honeybook.com/money-talk-143/honeybook-your-direct-competitors-have-begun-taking-your-users-4068)).
  - A Fiverr seller in Pakistan says the new AI matching feature disappoints
    ([Fiverr low-star reviews, page 2](https://www.trustpilot.com/review/www.fiverr.com?stars=1&stars=2&stars=3&sort=recency&page=2)).
  - A three-year Moxie customer left, saying the new interface looks AI-generated
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  - The launch of an AI helper for Upwork drew one comment, which called such tools "AI
    slopware" ([thread](https://news.ycombinator.com/item?id=45386604)).
- **Counter-evidence:** five positive voices were not counted in the 9. Two Moxie reviewers
  like an AI assistant for building forms
  ([Moxie reviews](https://www.trustpilot.com/review/withmoxie.com)), and three Vollna
  reviewers value AI cover letters ([W12](#w12-proposal-help-that-sounds-like-me)).
- **What we do, honestly:** the brief asks for an AI proposal studio and an AI assistant, so
  we build both. We build them quietly: no "AI" in the product's headline (decision 22), a
  by-hand path beside every AI step, and an assistant that asks before it sends or changes
  anything. At the default automation level the app prepares a proposal draft for each Hot
  lead without being asked (PRD section 6). That is close to what these reviewers resent.
  So the drafts should wait in Approvals without interrupting. The user sets the score line
  and a daily cap, and the Manual level turns the drafts off. The score does not use AI at
  all; it is a set of rules on the device (decision 20). Autopilot (decision 39) should be
  presented as routine work done for the user, not as AI. The reason to build the drafting
  at all is that some users do value a first draft they can edit.

### D2. More modules and heavy project planning

Small operators say they use a fraction of a suite and resent paying for the rest. Solo
freelancers do not ask for heavy project management.

- **How many:** 11 + 4 = 15 voices on 7 places: 2 Trustpilot profiles, 1 forum thread, 3
  Hacker News threads and 1 App Store listing.
- **Examples:**
  - Six HoneyBook reviewers say they pay for tools they never use, or that new features do
    not make up for missing basics
    ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  - A long-time FreshBooks customer asks the company to fix usability before adding
    integrations
    ([FreshBooks on the App Store](https://apps.apple.com/us/app/freshbooks-invoicing-app/id1052884030?see-all=reviews)).
  - Commenters on a project tool for freelancers ask whether freelancers want that kind of
    tool at all ([thread](https://news.ycombinator.com/item?id=43386745)).
  - A maker sells a $20-a-year invoicing tool on having no team features and no CRM; the post
    got 13 points and no comments ([thread](https://news.ycombinator.com/item?id=46135247)).
- **Counter-evidence:** happy suite users do name time tracking and scheduling as part of
  the "one place" they value ([W2](#w2-one-light-place-from-proposal-to-paid)). Agencies
  differ from solo users: Vollna reviewers praise features for teams (researcher's note).
- **What we do, honestly:** the brief asks for projects and time, a visual automation
  builder, analytics and an admin panel. We build them as Should. On a phone they sit inside
  "More", away from the five main places (PRD section 5). Heavy project planning is on the
  Will-not list. Nobody in the research asked for a visual automation builder; they asked
  for follow-ups that run by themselves, which the Must list already covers
  ([W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts)). So Autopilot
  (decision 39) should work from ready-made rules on day one. The builder is for the few
  who want more.

### D3. Built-in card processing and pay links

Vendors like embedded payments. A clear group of freelancers and their clients do not use
them: they send bank details, and business clients pass a PDF to their accounts department.

- **How many:** 8 + 6 = 14 voices on 8 places: 2 Trustpilot profiles, 4 Hacker News threads,
  1 forum thread and TrustRadius.
- **Fact-check:** one thread was checked. It is small (13 comments), and "several" people
  refusing a platform cut means two, plus one who prefers bank transfer. A forum request for
  "invoices without a payment processor" was not found.
- **Examples:**
  - Two commenters will not send payments through an invoicing tool and give bank or PayPal
    details instead; another says clients ignored pay links
    ([thread](https://news.ycombinator.com/item?id=42607269)).
  - Five HoneyBook reviewers want to turn card payments off or take cash, cheque or other
    methods
    ([HoneyBook low-star reviews, page 6](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=6)).
  - A commenter says larger companies seldom pay by card. The maker of the tool replies that
    small-business clients used card payments without trouble
    ([thread](https://news.ycombinator.com/item?id=42897336)).
  - A service that chases invoices for a 5% success fee launched to one point and no replies
    ([thread](https://news.ycombinator.com/item?id=47238508)).
- **Counter-evidence:** software firms in Pakistan say they lose Western clients who expect
  PayPal or Stripe ([W9](#w9-it-works-where-i-live)). Some clients do want a pay button.
- **What we do:** we do not build it (decision 13). The invoice shows the user's own payment
  details and any payment link the user already has. For a client abroad who is used to
  paying by card, that is weaker than a pay button. We accept that risk knowingly.

### D4. More and faster proposals

"Write a proposal in seconds" and "apply to more jobs" miss the point for the people who
report winning work: they send fewer, better-chosen proposals.

- **How many:** 4 + 7 = 11 voices on 8 places: 1 Trustpilot profile, 1 Hacker News thread and
  6 articles (two were search snippets, not used).
- **Examples:**
  - One author found that rewriting proposals changed little, and applying to fewer, filtered
    jobs changed a lot
    ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817);
    the author is building a scoring tool).
  - A developer argues that better writing alone will not help, because many proposals never
    reach the client's shortlist
    ([blog post](https://www.vincentschmalbach.com/why-no-one-reads-your-upwork-proposals-anymore/)).
  - A bidding-tool vendor's own numbers: across 59,339 proposals, hand-written templates got
    replies on 8.13%, against 7.13% and 6.91% for its two AI engines
    ([GigRadar blog](https://gigradar.io/blog/ai-proposals-upwork), vendor claim).
  - A reviewer in Bangladesh concluded that bidding by hand works better
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
- **Counter-evidence:** 13 voices praise automatic bidding
  ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)). The shrug belongs to
  people who win work by hand, not to agencies that buy volume.
- **What we do:** we never sell speed or volume. A proposal goes out only after the user
  has approved its text, and on a marketplace the user submits it by hand (decision 40).

### D5. Paid visibility: boosts, paid plans, badges

Marketplaces sell boosts, premium memberships and badges. Reviewers mostly see them as a tax.

- **How many:** 11 voices, leads file only, on 7 places: 3 Trustpilot profiles and 4
  articles. Three of the four are one vendor's summaries of Reddit posts, one of them seen
  only as a search snippet. None of the three is used here.
- **Examples:**
  - Five Upwork reviewers say boosting pushes ordinary proposals down, that the platform
    charges for basic visibility, and that it is harder to be hired without the paid plan
    ([Upwork low-star reviews, page 5](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=5)).
  - A developer notes that a boost buys a position, not a read, and can be outbid
    ([blog post](https://www.vincentschmalbach.com/why-no-one-reads-your-upwork-proposals-anymore/)).
  - A Freelancer.com reviewer complains of too many paid add-ons, and of a verification badge
    that was removed and now needs a paid plan to regain
    ([Freelancer.com low-star reviews](https://www.trustpilot.com/review/www.freelancer.com?stars=1&stars=2&sort=recency)).
- **Counter-evidence:** many freelancers do pay. Upwork's revenue from its paid freelancer
  plan was up 25% in the third quarter of 2026
  ([earnings call transcript](https://www.fool.com/earnings/call-transcripts/2026/11/02/upwork-upwk-q3-2026-earnings-call-transcript/)),
  while its active clients fell 10% to 717,000
  ([Upwork press release](https://www.sec.gov/Archives/edgar/data/0001627475/000162747526000053/upwork3q26-pressrelease_3q.htm)).
- **What we do:** nothing to build. The lesson is in how we talk: we do not promise that
  Tapish gets anyone seen. We promise fewer wasted applications.

### D6. Dashboards, health scores and scores without reasons

Solo freelancers with a few long-term clients say metrics and client "health scores" are not
worth the trouble. Scores that do not explain themselves are dismissed.

- **How many:** 2 + 5 = 7 voices on 4 places: 2 Hacker News threads, 1 extension listing and
  1 article (a search snippet, not used). This is very thin.
- **Examples:**
  - A solo freelancer needs a simple PDF and no metrics or client management; another doubts
    health scores that depend on typing data in
    ([thread](https://news.ycombinator.com/item?id=42607269)).
  - A veteran with a few long-term clients asks what such tools are for; a spreadsheet is
    enough ([thread](https://news.ycombinator.com/item?id=42897336)).
  - Three reviewers of a job-scoring extension call its rating arbitrary or cannot tell how
    it works. The extension has 10 ratings and was last updated in November 2023
    ([extension reviews](https://chromewebstore.google.com/detail/upwork-job-scorer-spam-de/fijfnmejolpffhlacgonlnmhdbpnndjk/reviews)).
- **Counter-evidence:** 19 voices in the leads file want to see what converts
  ([W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts)).
- **What we do, honestly:** the brief asks for analytics. We build "reports on what
  converts" as Should, aimed at one question: which source and which kind of lead wins.
  Client health scores are on the Will-not list. The lead score always shows its reasons
  (decision 20). That decision's stated reason, that reviewers dismiss scores they cannot
  explain, rests on the three extension reviews above.

### D7. A client portal as a selling point

The evidence is mixed. Clients often do not log in to portals, and a broken portal makes the
freelancer look bad. A few users like one.

- **How many:** 5 voices, leads file only, on 4 places: 2 Hacker News threads and 2
  Trustpilot profiles.
- **Examples:**
  - A freelancer of 15 years says clients rarely use portals
    ([thread](https://news.ycombinator.com/item?id=42897336)).
  - A Moxie reviewer describes a slow portal where clients hit login, document and signing
    errors ([Moxie reviews](https://www.trustpilot.com/review/withmoxie.com?sort=recency)).
  - A HoneyBook client disliked the receipt format and wants something simpler
    ([HoneyBook recent low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&stars=3&sort=recency)).
- **Counter-evidence:** a Bonsai reviewer likes the portal for onboarding and file uploads
  ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com)), and one maker's
  small-business clients asked to track progress
  ([thread](https://news.ycombinator.com/item?id=42897336)).
- **What we do, honestly:** the brief asks for a client portal, so we build one as Should.
  It opens from a link with no account, like every client page (decision 21). The page that
  matters most is the single proposal, contract or invoice page, which is a Must. The portal
  is never a headline.

### D8. "Client opened it" tracking

Knowing that a client opened a proposal does not change what most people do next.

- **How many:** 2 voices on 2 Hacker News threads. This is the thinnest item in the document.
- **Examples:**
  - A product launched on "see when clients open your proposals" drew no enthusiasm; one
    commenter asked whether knowing changes any decision
    ([thread](https://news.ycombinator.com/item?id=49110248)).
  - A founder listed "invoice opened" alerts as a proven idea; the people answering asked for
    simplicity and no tracking ([thread](https://news.ycombinator.com/item?id=42607269)).
- **What we do, honestly:** the brief asks for view tracking, so we build it as Could, and
  quietly: a "Viewed" state on the document. It is not a selling point, and a reminder to
  follow up does more for the user. Privacy and consent rules for tracking opens were not
  researched.

### One more shrug

**Yet another marketplace.** 4 voices on 4 places, leads file; one of the four was seen only
as a search listing. New marketplaces sold on low fees meet doubt
([thread](https://news.ycombinator.com/item?id=46677549)). Tapish is not a
marketplace and should never look like one.

---

## 6. Automation: what people want done for them, and what they fear

The owner requires a fully automated system (decision 39). This section sets out what the
research says for it and against it, ranked the same way as the lists above.

The short answer: people praise chores that run without them, and they blame tools that act
in their name. The evidence supports "prepare it, then ask me" better than it supports
sending without a tap. Nobody was asked the question directly.

Read three cautions first.

- **These are not new voices.** They are reviews and comments already counted in sections 3
  to 5, sorted again by one question: does this person want a tool to act for them? Do not
  add these counts to the counts above.
- **Nobody was asked.** No source asked a freelancer how much they would hand to a tool. The
  research has praise for reminders and workflows inside suites, and praise and complaints
  about automatic bidding. It has nothing on an automatic acknowledgement, a list of
  approvals, a cancel window or a log.
- **The two lists come from different people.** Praise for automation inside suites comes
  mostly from local service businesses in the US and Canada, such as photographers, venues
  and planners. The suites researcher calls them "the most grateful for automation". Praise
  and complaints about automatic bidding come from agencies and heavy bidders on Upwork.
  Freelancers who sell to businesses are the group heard least on this question.

### What people want done for them

| # | Want | Voices | Places | Fact-check |
|---|---|---|---|---|
| A1 | Follow-ups, payment reminders and billing that go out by themselves | 20 (18 read, 2 seen only as search text) | 9 | Verified; savings are self-reported |
| A2 | Fresh, filtered job alerts sent to the phone or chat | 18 | 4 | Verified; all from customers of lead tools |
| A3 | Automatic bidding | 13 | 3 | Verified; all from customers of bidding tools |
| A4 | A first draft to edit | 7 (our count) | 5 | Sources checked under [W12](#w12-proposal-help-that-sounds-like-me); the count is ours |

#### A1. Follow-ups, payment reminders and billing that go out by themselves

This is the automation people ask for. It covers the follow-ups they forget and the admin
they dislike.

- **How many:** 20 voices, suites file. 18 were read, on 9 places: 7 HoneyBook reviewers on
  Trustpilot, 3 on TrustRadius, 1 on HoneyBook's App Store listing, 3 Dubsado reviewers
  (Trustpilot and the App Store), 1 Wave reviewer, 2 advice posts and 1 Hacker News thread.
  7 + 3 + 1 + 3 + 1 + 2 + 1 = 18. The other 2 were seen only as search text and are not
  used. These are the 20 suites voices inside
  [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts). The 19 leads
  voices in W4 are mostly about keeping a record and following up on time, not about
  automation, and are left out here.
- **Fact-check:** verified. The savings are the reviewers' own figures. Both advice posts
  are promotional, and one has no reactions.
- **Examples:**
  - HoneyBook reviewers say automated follow-ups and reminders give them back ten to twelve
    hours a week, or save the equivalent of an employee (self-reported). A two-star
    reviewer still likes the automated billing and reminders
    ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6)).
  - Three reviewers praise automatic reminders and workflows. One describes it as
    automating the tasks the reviewer hates, meaning follow-ups and billing (2021)
    ([TrustRadius](https://www.trustradius.com/products/honeybook/reviews)).
  - Three Dubsado reviewers say workflows run most of their business and save a lot of time
    ([Dubsado on the App Store](https://apps.apple.com/us/app/dubsado/id6447585549?see-all=reviews)).
  - A UK seller of templates says freelancers stop chasing after one or two emails because
    it feels awkward (promotional)
    ([DEV post](https://dev.to/landolio/the-awkward-truth-about-chasing-unpaid-invoices-and-a-script-that-fixes-it-50o6)).
    Another post calls every follow-up email unpaid admin (promotional, no reactions)
    ([DEV post](https://dev.to/abdullahbaig/the-real-cost-of-late-client-payments-and-how-to-stop-absorbing-it-1a4i)).
  - Two gaps people name: a venue manager says the tool is weak at following up unanswered
    enquiries
    ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)),
    and a Wave reviewer wants a statement sent automatically with past-due bills
    ([Wave low-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=1&stars=2)).
- **Counter-evidence:** an experienced developer never had a client who needed a reminder
  ([thread](https://news.ycombinator.com/item?id=42607269)). One commenter says silence
  after one personal follow-up is itself the answer
  ([thread](https://news.ycombinator.com/item?id=49110248)). A service that sends invoice
  reminders on days 3, 7 and 14, free or $19 a month or for a 5% success fee, launched to
  one point and no replies ([thread](https://news.ycombinator.com/item?id=47238508)).
- **What this means for Tapish:** reminders on invoices and follow-up sequences that stop on
  reply are the automatic sends with the most support. They are in the Must list
  ([section 9](#9-priorities-moscow), M4 and M6) and run at every automation level once the
  user switches them on for a record (PRD section 6).

#### A2. Fresh, filtered job alerts sent to the phone or chat

- **How many:** 18 voices, leads file, on 4 places: 6 Vollna reviewers on Trustpilot, 5
  reviewers of Vollna's browser extension, 2 of another extension and 5 GigRadar reviewers.
  6 + 5 + 2 + 5 = 18.
- **Fact-check:** verified. All are customers of tools that collect marketplace jobs by
  methods Tapish must not copy.
- **Examples:** Vollna reviewers value fine filters and instant Telegram alerts while jobs
  are fresh ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)). An agency
  founder says search and sorting time fell by roughly 30% to 40% (self-reported)
  ([GigRadar reviews](https://www.trustpilot.com/review/gigradar.io)).
- **What this means for Tapish:** capture runs by itself from sources the user connects: a
  forwarding address, a web form, a booking page, webhooks and the permitted job boards (PRD
  section 6; decision 32). It never fetches anything from a marketplace (decision 40). So
  this want is met only in part
  ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)).

#### A3. Automatic bidding

- **How many:** 13 voices, leads file, on 3 places: 4 Vollna reviewers, 8 GigRadar reviewers
  and 1 Hacker News commenter who runs a scanner of their own. 4 + 8 + 1 = 13.
- **Fact-check:** verified. All are customers of bidding tools, mostly agencies.
- **Examples:** reviewers say it saves one to two hours a day
  ([GigRadar reviews, page 2](https://www.trustpilot.com/review/gigradar.io?page=2)) and
  costs less than hiring a person to bid
  ([GigRadar reviews, page 1](https://www.trustpilot.com/review/gigradar.io)). Several add
  that it needs effort and tuning.
- **What this means for Tapish:** this is the one kind of "fully automated" that people ask
  for by name, and it is the kind we refuse (hard product rules; decision 40). The same
  tools fill the first row of the list of fears below.

#### A4. A first draft to edit

- **How many:** 7 voices on 5 places (our count from the leads file; the researcher did not
  count it as a theme): 3 Vollna reviewers, 1 reviewer of Vollna's extension, 1 agency
  reviewer of GigRadar and 2 authors of blog posts. 3 + 1 + 1 + 2 = 7. The raw file lists
  two GigRadar reviewers here. The fact-checker found that the second one writes about a
  steady flow of leads, not about proposals, so that review is left out.
- **Examples:** three reviewers value the AI cover-letter writer, mainly with their own
  prompts ([Vollna reviews](https://www.trustpilot.com/review/vollna.com)). One author says
  a generated draft beats a blank page, and reviews and edits every one
  ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817)).
  Another advises writing early cover letters by hand and using AI later for volume
  ([DEV post](https://dev.to/itsmstfbysl/my-6-month-upwork-journey-what-i-learned-becoming-top-rated-g8j);
  the post has affiliate links).
- **What this means for Tapish:** both authors edit before sending. That is "prepare, then
  approve" in two people's words. The leads researcher reads the theme the same way: AI is
  accepted as a drafting aid, not as something that sends by itself (researcher's reading).

### What people fear or resent

Low-star pages were read on purpose, so these counts are inflated compared with the list
above. Do not compare a count here with a count there.

| # | Fear or resentment | Voices | Places | Fact-check |
|---|---|---|---|---|
| B1 | Automatic bidding that burns credits, and tools that get the account restricted | 15 + 10 = 25 | 8 | Not fact-checked as themes; main sources confirmed elsewhere |
| B2 | Generated proposals flooding marketplaces | 23 | 16 | Partly verified; several items are second-hand |
| B3 | AI pushed at me, and "AI-powered" as the headline | 9 + 8 = 17 | 9 | Not fact-checked |
| B4 | Unasked messages: cold and bulk email | 10 | 9 | Not fact-checked |
| B5 | A message or document that goes wrong in front of a client | At least 7 (our count) | 6 | Parts checked under [H5](#h5-bugs-outages-and-changes-that-break-things) and [H9](#h9-it-embarrasses-me-in-front-of-clients) |
| B6 | Losing control: handing over access, and automation that must be watched | 5 (our count) | 4 | Not fact-checked; thin |

#### B1. Automatic bidding that burns credits, and tools that get the account restricted

- **How many:** 15 + 10 = 25 voices, leads file, on 8 places. These are the voices of
  [H11](#h11-tools-that-put-my-account-at-risk).
- **Fact-check:** not fact-checked as themes. The main sources were confirmed under other
  themes. Cause is unproven in every case, and the vendors deny a link.
- **Examples:**
  - Ten low-star reviews of one bidding service: about 600 Connects gone in four days, AI
    proposals that read as generic or jumbled, filters that let wrong jobs through, and one
    reviewer who says it needs close monitoring
    ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)).
  - The leads researcher notes that the vendor's own reply agrees "set and forget" does not
    suit lead generation (same page; researcher's note).
  - Five reviewers of one extension say Upwork restricted or banned them after using it, one
    after a single day; the developer says there is no evidence of a link
    ([extension reviews](https://chromewebstore.google.com/detail/gcjmekbfkkmaccloaoccfiohjnmgkddm/reviews?hl=en)).
  - A ten-year-old Upwork account was restricted a few weeks after its owner started an
    automatic bidding service (same GigRadar page). The fact-checker's note: one unproven
    case, not evidence that the service causes bans.
  - Upwork's rule covers any script, extension or outside service that acts automatically,
    with a temporary restriction or a permanent block as the penalty
    ([Upwork help](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)).
- **What this means for Tapish:** nothing is ever submitted, sent or fetched on a
  marketplace by the app, at any level (decision 40). Tapish never asks for a marketplace
  login.

#### B2. Generated proposals flooding marketplaces

- **How many:** 23 voices, leads file, on 16 places. Part of the theme is about low rates
  and crowded listings. The items that blame AI or automated sending for the crowding come
  from 9 of the 16 places (our count). A tenth place mentions AI only as doing small tasks
  that used to be given to freelancers. These are the 23 leads voices inside
  [H8](#h8-ai-spam-and-ai-pushed-on-me).
- **Fact-check:** partly verified. The Reddit quotes are second-hand, through a vendor's
  blog.
- **Examples:** a client says the flood of automated replies broke the old marketplace
  model and the answer is less noise, not more automation
  ([thread](https://news.ycombinator.com/item?id=49856000)). The one comment on the launch
  of an AI helper for Upwork argues that the cost of each proposal is the only thing holding
  back more spam ([thread](https://news.ycombinator.com/item?id=45386604)). A client on
  Trustpilot says the platform is full of people using AI to look expert
  ([Upwork low-star reviews](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&sort=recency)).
- **What this means for Tapish:** words written by AI are never sent until the user has
  approved those exact words, and a draft may use only what is in the user's Profile
  (decision 40; PRD principle 3).

#### B3. AI pushed at me, and "AI-powered" as the headline

- **How many:** 9 + 8 = 17 voices on 9 places. These are the voices of
  [D1](#d1-ai-as-the-headline). One Moxie reviewer is counted in both files.
- **Fact-check:** not fact-checked.
- **Examples:** five HoneyBook reviewers describe AI prompts and AI features they did not
  want
  ([HoneyBook low-star reviews, page 2](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=2)).
  One author calls AI workflow automation, such as message replies, nice to have but not a
  game changer
  ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817)).
- **Counter-evidence:** five positive voices were not counted
  ([D1](#d1-ai-as-the-headline)).
- **What this means for Tapish:** at the Assisted level the app prepares drafts nobody asked
  for. That is close to what these reviewers resent. So prepared drafts wait quietly in
  Approvals, the user sets the score line and a daily cap, and the Manual level prepares
  nothing (PRD section 6). Automation is described by the chore it removes, not as AI
  (decision 22).

#### B4. Unasked messages: cold and bulk email

- **How many:** 10 voices, leads file, on 9 places. 7 are threads and articles from the
  sender's side, each counted once: freelancers who dislike sending cold messages or saw
  them ignored. 3 are people angry at receiving them: two one-star reviews of a lead tool
  that are only about its marketing email, one of which suspects the address was scraped
  ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)),
  and one Upwork reviewer who complains of spam email after visiting the site
  ([Upwork low-star reviews](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&sort=recency)).
  7 + 3 = 10.
- **Fact-check:** not fact-checked.
- **What this means for Tapish:** an automatic message goes only to a person who contacted
  the user first or whom the user added as a client. There is no "send to this list"
  (decision 40). Every email shows the sender's real name and a way to stop further
  messages (PRD section 6).

#### B5. A message or document that goes wrong in front of a client

The research has no case of an automatic message sent to the wrong person or at the wrong
moment. What it has is close: emails and workflows inside suites that failed or confused a
client.

- **How many:** at least 7 voices on 6 places (our count from items inside
  [H5](#h5-bugs-outages-and-changes-that-break-things) and
  [H9](#h9-it-embarrasses-me-in-front-of-clients); the researchers did not count it as a
  theme): 2 HoneyBook reviewers, 1 HoneyBook forum thread, and 1 reviewer each of Moxie,
  Plutio, Bloom and Dubsado. 2 + 1 + 1 + 1 + 1 + 1 = 7. Other HoneyBook reviewers mention
  workflow links that do not advance; the raw file does not say how many.
- **Examples:**
  - Another business's PDF was attached to one user's emails, and another user's clients
    were confused by the emails they got
    ([HoneyBook low-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2)).
  - Emails landing in spam
    ([HoneyBook community](https://community.honeybook.com/talk-product-7/hb-i-love-you-but-can-we-stop-changing-things-that-arent-broken-5183)).
  - Agreement emails that failed to send
    ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)),
    and invoices and emails that were not sent
    ([Plutio low-star reviews](https://www.trustpilot.com/review/plutio.com?stars=1&stars=2&stars=3)).
  - Missing reminders (Bloom has only 3 reviews)
    ([Bloom reviews](https://www.trustpilot.com/review/bloom.io)), and forms that arrived
    blank in clients' inboxes
    ([Dubsado on the App Store](https://apps.apple.com/us/app/dubsado/id6447585549?see-all=reviews)).
- **What this means for Tapish:** this is why every rule's first send is reviewed, every
  send waits in a cancel window, nothing goes out in quiet hours, and a reply stops what is
  queued (decision 40). Those safeguards are our answer. Nobody in the research asked for
  them, and none has been tested.

#### B6. Losing control: handing over access, and automation that must be watched

**The raw files have little on this point.**

- **How many:** 5 voices on 4 places (our count): a reviewer who objected to giving a tool
  access to the agency's marketplace account before seeing a demo, and one who says the
  bidding tool needs close monitoring
  ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4));
  an extension user who alleges jobs were posted from their account the day after
  installing (an unverified claim)
  ([extension reviews](https://chromewebstore.google.com/detail/gcjmekbfkkmaccloaoccfiohjnmgkddm/reviews?hl=en));
  a HoneyBook user who cannot edit automations on the phone (2020 to 2023, old)
  ([HoneyBook on the App Store](https://apps.apple.com/us/app/honeybook-client-management/id1104772757?see-all=reviews));
  and a Moxie reviewer who found a simple onboarding workflow hard to set up
  ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3)).
  2 + 1 + 1 + 1 = 5.
- **What is missing:** nobody describes wanting a log, a pause switch or an undo. Nobody
  says how much watching they accept. Satisfied users of automatic bidding say it needs
  effort and tuning
  ([A3](#a3-automatic-bidding)), and users of lead tools needed a person to set the tool up
  ([W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup)).
- **What this means for Tapish:** "Done for you", Undo, the pause switch and the three
  levels are our safeguards (PRD section 6). Automation has to work from ready-made
  defaults, because Tapish has no staff to set it up for each user (decision 41).

### What rival tools sell

These are vendor pages read on 2026-12-24. They show what is on sale. They do not show what
users prefer.

- **Automation is sold as a step up in price.** Wave lists automated late-payment reminders
  on its $19 plan, not on its free plan
  ([Wave pricing](https://www.waveapps.com/pricing)). Moxie's workflow automations start on
  its $25 plan ([Moxie pricing](https://www.withmoxie.com/pricing)). Dubsado's cheaper plan
  has no automated workflows ([Dubsado pricing](https://www.dubsado.com/pricing)).
- **An approval step before sending already exists.** Upwork's own AI connector drafts a
  proposal, and the user must confirm each submission
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP)).
  One bidding tool sends up to 10 proposals a day with the user approving each one on its
  $29 plan, and offers fully automatic sending only on its $59 plan
  ([SnipeWork pricing](https://snipework.com/pricing)). One suite lists AI workers that
  chase overdue invoices with an approval step ([Agiled pricing](https://agiled.app/pricing);
  the vendor's description, and its reviews were not researched).

### What this means for Autopilot

| Level or rule (PRD section 6) | Evidence for | Evidence against | Basis |
|---|---|---|---|
| Capture, reading and scoring at every level, with no approval. Sorting from the Assisted level, with Undo; dismissal is off until the user sets a lower line | [A2](#a2-fresh-filtered-job-alerts-sent-to-the-phone-or-chat): people want leads brought to them | None found. Automatic dismissal of weak leads was not discussed by anyone | Some evidence |
| Assisted: prepare the next step, wait for one tap | [A4](#a4-a-first-draft-to-edit): people who use AI drafts edit them first | [B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline): drafts nobody asked for can feel pushed | Owner's requirement; evidence is fair and one-sided |
| Reminders and follow-ups from approved templates. At any level they run once the user switches them on for one invoice or lead. At the Autopilot level a rule switches them on | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves): 20 voices | Two commenters who never needed reminders or see one follow-up as enough | Owner's requirement; this part has the best support |
| Autopilot: acknowledgement of a new enquiry, contract sent on acceptance, first invoice sent on signature, receipt | None. Nobody mentioned any of these | [B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client): a wrong message in front of a client is a known fear | Owner's requirement; no evidence either way |
| The visual rule builder | None. Nobody asked for one | [B6](#b6-losing-control-handing-over-access-and-automation-that-must-be-watched), [H7](#h7-too-complicated): automation that is hard to set up | Owner's requirement and the brief |
| Never on a marketplace; AI words never sent unapproved; no cold or bulk messages | [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted), [B2](#b2-generated-proposals-flooding-marketplaces), [B4](#b4-unasked-messages-cold-and-bulk-email): 25, 23 and 10 voices | [A3](#a3-automatic-bidding): 13 voices want automatic bidding | Hard product rules; well supported |

Three things follow.

1. **The evidence for full automation is mixed.** It is good for reminders and follow-ups,
   fair for prepared drafts, and absent for the other automatic sends. Those are built
   because the owner requires them, inside the limits of decision 40.
2. **The word matters.** "Fully automated" and "Autopilot" attract the 13 voices who want
   automatic bidding and alarm the 25 who were hurt by it. Wherever the word appears it
   should say what runs by itself and that nothing is ever done on a marketplace.
3. **It must be tested with people first.** What five to ten interviews should ask is in
   [section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply).

---

## 7. Surprises

Findings that go against common assumptions. The last column says how far to trust each.

| # | Common assumption | What the research found | Strength |
|---|---|---|---|
| 1 | People choose a business tool for its features | The top praise and the top complaint are both about reaching a person ([W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup), [H1](#h1-support-you-cannot-reach)) | Complaint strong. Praise weak |
| 2 | Built-in payments are a selling point | They cause the worst harm (held money, closed accounts), and a group wants card payments switched off ([H3](#h3-my-money-is-held-or-my-account-is-closed), [D3](#d3-built-in-card-processing-and-pay-links)). But software firms in Pakistan say they lose clients who expect PayPal or Stripe ([W9](#w9-it-works-where-i-live)) | Mixed. Both sides are real |
| 3 | The AI proposal writer is the product | The few people who compare the two say choosing the job matters more than writing it. A bidding vendor's own numbers show templates beating its AI engines ([D4](#d4-more-and-faster-proposals)) | Thin. One author sells a scoring tool; the numbers are a vendor claim |
| 4 | A score is useful by itself | A score without reasons is called arbitrary ([D6](#d6-dashboards-health-scores-and-scores-without-reasons)) | Very thin: three reviews |
| 5 | High prices drive customers away | Broken promises and surprise rises do. Indy scores 2.1 on Trustpilot from 15 reviews, mostly about a price lock that was not kept ([H2](#h2-price-rises-broken-price-promises-and-billing-traps)) | Small sample, verified |
| 6 | Nobody really wants automatic bidding | It has fans: 13 voices, mostly agencies, say it saves one to two hours a day ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)). We refuse this segment knowingly | Verified; vendor review pages |
| 7 | Lead tools are self-serve software | Their most praised "feature" is a human who sets the tool up ([W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup)) | Verified; self-selected reviewers |
| 8 | Established freelancers are the natural buyers of an all-in-one tool | Senior developers on Hacker News say a spreadsheet and a PDF are enough, that clients rarely use portals, and that big clients pay by bank transfer ([thread](https://news.ycombinator.com/item?id=42897336), [thread](https://news.ycombinator.com/item?id=42607269)). The researcher's reading is that the natural buyers are newer freelancers and people with many small clients | Small threads. It cuts against persona A, the established freelancer ([section 8](#8-three-personas)) |
| 9 | E-signature sells contracts | In a 55-comment thread about freelancer contracts nobody discussed e-signature. People wanted a decent template and money up front; one called cross-border contracts little more than good intentions ([thread](https://news.ycombinator.com/item?id=45330198)) | One thread; the count is not fact-checked |
| 10 | A job post is just a job post | Some clients hide instructions in a post to catch AI-written replies ([GigRadar blog](https://gigradar.io/blog/ai-proposals-upwork)) | Second-hand, through a vendor |
| 11 | A tool that only reads the page is safe | A freelancer was flagged by Upwork while using an extension that only read search pages ([thread](https://news.ycombinator.com/item?id=45931298)) | One case, verified |
| 12 | A marketplace gives outside tools no official route | Upwork offers its own AI connector that drafts proposals, free, with the user confirming each one ([Upwork help](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP)). Its API is for personal and internal use only, not for commercial products ([Upwork help](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork)). An older article, still live, allows commercial use only for selected partners with written permission ([Upwork help](https://support.upwork.com/hc/en-us/articles/17995890765459--Commercial-API-use)) | Verified. Drafting is becoming free; we do not connect (decisions 5 and 33) |
| 13 | Rival lead tools have no pipeline | GigRadar lists a free CRM with a pipeline, follow-up sequences and meeting booking ([GigRadar pricing](https://gigradar.io/pricing), vendor claim). Workup has one inbox across sources and scoring at $9 ([Workup](https://useworkup.com/pricing)). They are tied to Upwork or very new | Verified as listed. Our gap is many sources, the money side, the phone and price, not "having a pipeline" |
| 14 | Taking a cut of what you recover is fair to users | Pay-as-you-go was praised ([thread](https://news.ycombinator.com/item?id=43386745)). A 5% success fee for chasing invoices was ignored ([thread](https://news.ycombinator.com/item?id=47238508)) | Two small threads |
| 15 | Forwarding marketplace alert emails gives everyone a lead feed | Upwork's instant job alerts need its paid plan ([Upwork help](https://support.upwork.com/hc/en-us/articles/36001273797907-How-to-get-instant-job-alerts)). Its job digest emails go only to members with a Rising Talent or Top Rated badge ([Upwork help](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation)). Whether other free members get any alert email is not confirmed | Verified for the paid plan and the digest |
| 16 | Users want everything automated | They praise chores done for them: follow-ups, reminders and alerts ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves), [A2](#a2-fresh-filtered-job-alerts-sent-to-the-phone-or-chat)). They blame automation that acts in their name: bids, generated proposals and mass email ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted), [B2](#b2-generated-proposals-flooding-marketplaces), [B4](#b4-unasked-messages-cold-and-bulk-email)). One client says the answer to the flood is less noise, not more automation ([thread](https://news.ycombinator.com/item?id=49856000)) | The praise is verified, with self-reported savings; most of the blame was not fact-checked. It bears directly on decisions 39 and 40 ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)) |
| 17 | A Trustpilot score is a clean signal | Payoneer's score is withheld after fake reviews were removed ([Payoneer reviews](https://www.trustpilot.com/review/payoneer.com?stars=1&stars=2)). The Bonsai and Moxie pages include reviews of unrelated businesses with the same name ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com)) | Verified |

---

## 8. Three personas

**These are composites built from the evidence above. They are not real people and they are
not interviews.** Nobody was interviewed, and no words are put in anyone's mouth. Each point
shows what it rests on. Where the research has nothing, the point is marked "(researcher's
estimate)" or "not researched".

All three work in English for clients in other countries. They are set in three countries
and three situations on purpose:

| | Persona | Country | The research behind it |
|---|---|---|---|
| A | An established solo freelancer with leads from several directions | United States | The most: suite reviewers and Hacker News commenters are mostly Western |
| B | The owner of a four-person agency | Ukraine | The least: most agency voices are customers of bidding tools |
| C | A freelancer moving from a marketplace to direct clients | Nigeria | Few first-hand voices: a handful of reviews with a country flag |

The country is a setting, not a market plan. Tapish is sold the same way everywhere
(decisions 37 and 38).

For each persona, the rows on what they would let the app do by itself are our reading of
[section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear). Nobody was
asked.

One large group has no persona: local service businesses in the US and Canada, such as
photographers, venues and planners. They wrote much of the praise for suites and for
automation. They are not freelancers selling a professional service to businesses, and the
suites already serve them.

### Persona A: the established solo freelancer in the United States

Works alone for business clients. Leads arrive from several directions, and none of them is
a system.

| | Detail | What it rests on |
|---|---|---|
| Situation | Works alone, has several years of paid work, and sells design, development, writing or marketing to businesses | Composite. The suites researcher describes this group among reviewers of Bonsai, Moxie, Indy and Plutio: freelancers and consultants who sell to businesses ([Bonsai reviews](https://www.trustpilot.com/review/hellobonsai.com), [Moxie reviews](https://www.trustpilot.com/review/withmoxie.com)) |
| How leads reach them | Referrals and former colleagues first. Then a LinkedIn-type site, a job board or a marketplace, the contact form on their own website, and email | Among 2,250 US workers, the channels used to find freelance work were LinkedIn-type sites 51.5%, word of mouth 49.7%, job boards 47.4% and marketplaces 21.5% ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)). Senior developers name former colleagues and referrals ([W11](#w11-a-client-pipeline-i-own)). How one freelancer's month splits across these: not researched |
| How they are paid | Bank transfer, a card or a payment service. Larger clients pay from an accounts department | [D3](#d3-built-in-card-processing-and-pay-links), [W9](#w9-it-works-where-i-live). The suites' own payments work in the US: HoneyBook serves it ([H10](#h10-built-for-the-us)), and Bonsai Payments covers the US, Canada, the UK and Australia ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports)) |
| A normal week | A few enquiries from different places, answered when there is time. One or two proposals built from an old file. A contract sent, then waiting and a nudge. Invoices at the end of the month and one reminder to a late payer. Once or twice, a lead that never got a follow-up | (researcher's estimate). The parts are from [W2](#w2-one-light-place-from-proposal-to-paid), [W3](#w3-getting-paid-on-time-and-in-full) and [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts). How they combine in one person's week: not researched |

| What they pay for today | Price a month, as read on 2026-12-24 | What it rests on |
|---|---|---|
| A suite, if any | Moxie $12. Bonsai $25 per user for the plan with proposals, contracts and invoices ($15 for its basic plan). HoneyBook $36. Plutio $19 | [W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan) |
| A general AI assistant | ChatGPT Plus $20, or Claude Pro $20 | [ChatGPT pricing](https://chatgpt.com/pricing), [Claude pricing](https://claude.com/pricing) |
| A marketplace, if they use one | Connects at $0.15 each. Upwork's paid plan is reported at $19.99 (search-snippet only; Upwork's help pages do not print the price) | [Upwork help](https://support.upwork.com/hc/en-us/articles/211062898-About-Connects-costs-uses-balances-and-expiration) |
| Or nothing | A spreadsheet and a PDF invoice | Three of four experienced commenters in a small thread ([thread](https://news.ycombinator.com/item?id=42607269)) |

Which of these one freelancer pays for at the same time was not researched.

| Main jobs to be done | What it rests on |
|---|---|
| 1. Keep every enquiry from every direction in one list, and show which to answer first | [W11](#w11-a-client-pipeline-i-own), [W8](#w8-knowing-which-leads-are-worth-the-time) |
| 2. Send the proposal, the contract and the first invoice without retyping, and look professional | [W2](#w2-one-light-place-from-proposal-to-paid), [H9](#h9-it-embarrasses-me-in-front-of-clients) |
| 3. Do the chasing: follow-ups that are not forgotten and payment reminders that are not awkward | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves), [W3](#w3-getting-paid-on-time-and-in-full) |

| Automation | Detail | What it rests on |
|---|---|---|
| Would let the app do by itself | Collect enquiries from the website form and a forwarding address, read them and score them | [A2](#a2-fresh-filtered-job-alerts-sent-to-the-phone-or-chat) (researcher's estimate) |
| Would let the app do by itself | Send payment reminders and follow-ups in wording they wrote, stopping when the client replies | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves) (researcher's estimate) |
| Would let the app prepare, then approve | A reply to a new enquiry, a proposal draft, a contract and an invoice | [A4](#a4-a-first-draft-to-edit) (researcher's estimate) |
| Would never let it do | Send a client words they have not read | [B2](#b2-generated-proposals-flooding-marketplaces), [B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client) (researcher's estimate) |
| Would never let it do | Write to anyone who did not write first | [B4](#b4-unasked-messages-cold-and-bulk-email) (researcher's estimate) |
| No evidence either way | An automatic acknowledgement of a new enquiry; a contract or invoice sent without a look | Nobody mentioned these |

| Top three frustrations | What it rests on |
|---|---|
| 1. Price rises, billing traps and paying for parts never used | [H2](#h2-price-rises-broken-price-promises-and-billing-traps), [D2](#d2-more-modules-and-heavy-project-planning) |
| 2. A client who cannot open, sign or pay | [H9](#h9-it-embarrasses-me-in-front-of-clients) |
| 3. Follow-ups that slip, and chasing money that feels awkward | [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts), [W3](#w3-getting-paid-on-time-and-in-full) |

| | Detail | What it rests on |
|---|---|---|
| Would pay if | It replaces the suite they pay for, at the same price or less | Pro is $15 a month (decision 38). That is below Bonsai's $25 plan and HoneyBook's $36, and above Moxie's $12 ([W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan)) |
| Would pay if | The lead list adds something their suite does not have | (proposal, not tested). No source shows anyone wants the lead side and the money side in one app |
| Would pay if | The chasing really does run without them | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves). Rival suites charge more for automation ([section 6](#what-rival-tools-sell)) |
| Would leave if | A client wants to pay by card and the invoice has no pay button | [W9](#w9-it-works-where-i-live), [D3](#d3-built-in-card-processing-and-pay-links). This persona can put their own payment link on the invoice. Tapish has no pay button of its own (decision 13) |
| Would leave if | A spreadsheet and a PDF turn out to be enough | [Section 7](#7-surprises), row 8 |
| Would leave if | The price rises or a promise is broken | [H2](#h2-price-rises-broken-price-promises-and-billing-traps) |
| Would leave if | An automatic message embarrasses them once in front of a client | [B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client) (researcher's estimate) |
| Would leave if | A long contract arrives and the hunt for work stops | (researcher's estimate). Products under $25 a month lose about 6.0% of customers a month ([ChartMogul](https://chartmogul.com/benchmarks/); software in general, not freelancer tools) |
| Would leave if | They only need an invoice | Free invoice tools exist: Zoho Invoice is free, with limits such as 500 invoices a year ([Zoho Invoice pricing](https://www.zoho.com/invoice/pricing/)), and Wave has a $0 plan in the US and Canada ([Wave pricing](https://www.waveapps.com/pricing)) |

One honest note on persona A. This is the freelancer the evidence describes best, and the
one with the most alternatives. Every suite in this document accepts them, and at least
three tools cost less than Tapish: Upwex, Workup and Moxie
([W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan)).

### Persona B: the owner of a four-person agency in Ukraine

Needs a shared list of leads, an owner for each lead, and a view of what converts. Does not
want hands-off bidding.

**This persona has the least evidence.** Most agency voices in the research are customers of
bidding tools, and many of them praise automatic bidding
([A3](#a3-automatic-bidding)). How many small agencies avoid it was not researched.

| | Detail | What it rests on |
|---|---|---|
| Situation | An owner and three others: people who deliver the work and one who looks after new business. Clients are abroad and the work is in English | Composite. Reviewers of lead tools who write as "we", "our agency" or "manager". The regions the leads researcher saw among them: Ukraine, the US, Canada, the UK and Israel, and also Pakistan, India, Bangladesh, Egypt and Indonesia ([GigRadar reviews](https://www.trustpilot.com/review/gigradar.io), [Vollna reviews](https://www.trustpilot.com/review/vollna.com)) |
| How leads reach them | An agency profile on a marketplace, where one person bids. Repeat clients, referrals and the agency's website | The marketplace part is from those reviews. The rest: not researched for agencies |
| How they are paid | Not researched for Ukraine | HoneyBook does not serve it ([H10](#h10-built-for-the-us)). Which payment services work there was not checked |
| Stance on bidding tools | Has decided against hands-off bidding, or was burned by it | [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted). One reviewer in Ukraine says the bidding tool needs close monitoring. That such agencies are common: not researched |
| A normal week | Daily: someone scans jobs and enquiries and posts the promising ones in the team chat; who takes which is unclear. Several people write proposals. Weekly: the owner tries to work out, from memory or a sheet, which source and kind of job is winning. Monthly: the owner makes invoices for several clients and chases two | (researcher's estimate). No source describes a small agency's week |

| What they pay for today | Price a month, as read on 2026-12-24 | What it rests on |
|---|---|---|
| A lead tool | Vollna $39 or $79. GigRadar $129 or $499. Reviewers mention paying $399, $550 and $790 (reviewers' own figures) | [Vollna pricing](https://www.vollna.com/pricing), [GigRadar pricing](https://gigradar.io/pricing); the leads researcher's note on the two review pages |
| Marketplace credits | $0.15 for each Connect. One disputed case: 654 Connects across 44 proposals, which is 654 x $0.15 = $98.10 | [H11](#h11-tools-that-put-my-account-at-risk) |
| A shared sheet, a team chat, sometimes a general sales tool, and documents for invoices | Not researched | (researcher's estimate). Vollna users value alerts in Telegram and Slack, a link to a general sales tool, and shared figures for a manager ([extension reviews](https://chromewebstore.google.com/detail/ogkpippnjeanpefmaahcmokejkaeipjo/reviews?hl=en)) |

| Main jobs to be done | What it rests on |
|---|---|
| 1. One shared list of leads from every source, each with an owner | Team figures praised by Vollna users (above); the brief asks for a shared inbox and assignment |
| 2. Show what converts: by source, by person, by kind of work, and what a win cost | [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts) |
| 3. Let routine work run by itself without risking the agency's marketplace account | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves), [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted) |

| Automation | Detail | What it rests on |
|---|---|---|
| Would let the app do by itself | Capture from the website form and forwarded alert emails, score, and assign each lead to a person by rule | [A2](#a2-fresh-filtered-job-alerts-sent-to-the-phone-or-chat) (researcher's estimate) |
| Would let the app do by itself | Post an alert in the team chat when a strong lead arrives | Vollna users value Telegram and Slack alerts ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)) |
| Would let the app do by itself | Send follow-ups and invoice reminders to direct clients from templates the owner approved | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves) (researcher's estimate) |
| Would never let it do | Log in to the marketplace account, or submit a bid | [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted): burned credits and restricted accounts; one reviewer objected to giving a tool access to the agency's account ([B6](#b6-losing-control-handing-over-access-and-automation-that-must-be-watched)) |
| Would never let it do | Send a generated proposal nobody on the team has read | [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted): reviewers describe generic and jumbled AI proposals |
| The tension | Other agencies want the opposite: 13 voices praise automatic bidding | [A3](#a3-automatic-bidding). This persona may want more automation on the marketplace side than Tapish will ever give |

| Top three frustrations | What it rests on |
|---|---|
| 1. Credits and hours spent on leads that never reply | [H4](#h4-paying-to-apply-and-hearing-nothing), [H11](#h11-tools-that-put-my-account-at-risk) |
| 2. No view across sources: rival tools see one marketplace only | [Section 7](#7-surprises), row 13 |
| 3. Paying more for seats and for parts nobody uses | One HoneyBook reviewer reports going from $26 to $178 Canadian a month because team seats needed the top plan (self-report) ([HoneyBook low-star reviews, page 4](https://www.trustpilot.com/review/honeybook.com?stars=1&stars=2&page=4)) |

| | Detail | What it rests on |
|---|---|---|
| Would pay if | The Team plan is cheap per person | Team is $39 a month for up to 5 people (decision 38), which is 39 / 5 = $7.80 each, or 39 / 4 = $9.75 each for this agency. [Workup](https://useworkup.com/pricing) is $19 with 5 seats, which is 19 / 5 = $3.80 each. [GigRadar](https://gigradar.io/pricing) starts at $129, and one of its reviewers mentions a $399 charge ([GigRadar low-star reviews](https://www.trustpilot.com/review/gigradar.io?stars=1&stars=2&stars=3&stars=4)), so some agencies do spend at this level |
| Would pay if | Routine work runs by itself without touching the marketplace account | Decisions 39 and 40; [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves). (proposal, not tested) |
| Would pay if | The report on what converts covers every source | (proposal, not tested) |
| Would leave if | There is no steady stream of fresh marketplace leads | [W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding). They may keep a lead tool and never fully move in |
| Would leave if | They decide they want automatic bidding after all | [A3](#a3-automatic-bidding) |
| Would leave if | Team features arrive late or rough | Team workspaces and reports are Should, not Must (PRD section 8). The things that define this persona are not in the first tier |
| Would leave if | A rival's free pipeline is good enough | [Section 7](#7-surprises), row 13 |

### Persona C: the freelancer in Nigeria moving from a marketplace to direct clients

Built a record on a marketplace over several years. Now wants clients of their own, and has
never had to run proposals, contracts and invoices without the marketplace.

**First-hand voices from Nigeria are few:** reviews with a country flag, most of them
low-star reviews of marketplaces. The one article about getting paid there was dropped by
the fact-checker for unsourced figures.

| | Detail | What it rests on |
|---|---|---|
| Situation | Works alone. Has years of history and a good rating on a marketplace, and sees fewer replies and higher costs there | Composite. The leads researcher describes a group of marketplace veterans who report falling proposal views, rising fees and fake posts, and several say they are leaving (researcher's observation; part of it rests on second-hand Reddit summaries). First-hand: a highly rated freelancer in Panama sent 100 proposals without a job and quit ([H4](#h4-paying-to-apply-and-hearing-nothing)); an Upwork freelancer in Nigeria was blocked over slow identity checks after earning more than $40,000 ([H3](#h3-my-money-is-held-or-my-account-is-closed)) |
| How leads reach them | Today: the marketplace, where they bid. More and more: past clients who come back, referrals, and a contact form on a small site of their own | A developer now treats Upwork as one channel among several ([W11](#w11-a-client-pipeline-i-own)). For Nigeria: not researched |
| How they are paid | On the marketplace, through the marketplace. From a direct client: not researched for Nigeria | Stripe lists Nigeria under its "Extended network", through a partner, not under full availability ([Stripe](https://stripe.com/global)). What that means for one freelancer was not checked |
| The limit they live under | A client found on the marketplace cannot simply be taken off it | Upwork's two-year rule and its fee to leave ([W11](#w11-a-client-pipeline-i-own)) |
| A normal week | Most days: reads many job posts, applies to a few and pays credits each time. Once or twice: answers a past client or a referral and writes a quote by hand. Sometimes: makes an invoice by copying an old file, then waits. Some weeks: waits on a payout or an identity check | (researcher's estimate). The parts are from [H4](#h4-paying-to-apply-and-hearing-nothing), [H3](#h3-my-money-is-held-or-my-account-is-closed) and [W3](#w3-getting-paid-on-time-and-in-full). How they combine: not researched |

| What they pay for today | Price, as read on 2026-12-24 | What it rests on |
|---|---|---|
| Credits to apply | $0.15 for each Connect. One reviewer spent over 400 on a single job: 400 x $0.15 = $60 | [H4](#h4-paying-to-apply-and-hearing-nothing) |
| The marketplace's cut | Upwork's fee is 0% to 15% for each contract | [H6](#h6-fees-i-cannot-avoid) |
| Perhaps a lead tool | Vollna $39 a month. Reviews from Nigeria praise its filters and alerts and its cover-letter writer | [Vollna pricing](https://www.vollna.com/pricing), [Vollna reviews](https://www.trustpilot.com/review/vollna.com) |
| Invoices | Free tools exist. Zoho Invoice is free and lists a Nigeria edition | [Zoho Invoice pricing](https://www.zoho.com/invoice/pricing/). The fact-checker confirmed the free plan. The Nigeria edition is the competitor researcher's reading of the same page. Which payment services it works with there was not checked |

| Main jobs to be done | What it rests on |
|---|---|
| 1. Decide which marketplace jobs still deserve an evening and the credits | [W8](#w8-knowing-which-leads-are-worth-the-time), [H4](#h4-paying-to-apply-and-hearing-nothing) |
| 2. Build a list of clients they own, from referrals, past clients and their own form | [W11](#w11-a-client-pipeline-i-own) |
| 3. Send a direct client a proper proposal, contract and invoice, and be paid into their own account | [W2](#w2-one-light-place-from-proposal-to-paid), [W9](#w9-it-works-where-i-live) |

| Automation | Detail | What it rests on |
|---|---|---|
| Would let the app do by itself | Score what they paste or share, flag the weak posts, and remind them to follow up | [W8](#w8-knowing-which-leads-are-worth-the-time) (researcher's estimate) |
| Would let the app prepare, then approve | Proposal text to copy and paste on the marketplace by hand | [A4](#a4-a-first-draft-to-edit) (researcher's estimate) |
| Would let the app do by itself | For direct clients only: payment reminders from wording they approved | [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves) (researcher's estimate) |
| Would never let it do | Touch the marketplace account in any way. The account is their history and their income | [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted): a ten-year-old account restricted weeks after its owner started a bidding service (one unproven case) |
| Would never let it do | Email a client they met on the marketplace | The marketplace's rules ([W11](#w11-a-client-pipeline-i-own)). Tapish skips marketplace leads in every rule that would send an email (PRD section 6) |

| Top three frustrations | What it rests on |
|---|---|
| 1. Paying to apply and hearing nothing | [H4](#h4-paying-to-apply-and-hearing-nothing) |
| 2. An account or payout blocked, with only a bot to talk to | [H3](#h3-my-money-is-held-or-my-account-is-closed), [H1](#h1-support-you-cannot-reach) |
| 3. Fees they cannot avoid, and a client base they do not own | [H6](#h6-fees-i-cannot-avoid), [W11](#w11-a-client-pipeline-i-own) |

| | Detail | What it rests on |
|---|---|---|
| Would pay if | The trial shows one clear saving: a job skipped that would have wasted credits, or one invoice paid by a direct client | (proposal, not tested) |
| Would pay if | $15 a month is affordable where they live | Not researched. The research has no income figure for Nigeria. Many may stay on the Free plan (our judgement) |
| Would pay if | They can pay for a subscription from their country at all | Not researched for Nigeria |
| Would leave if | Pasting every job by hand becomes a chore | [W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding) shows what rivals offer instead |
| Would leave if | The marketplace warns them about outside tools | [H11](#h11-tools-that-put-my-account-at-risk) |
| Would leave if | Most of their work stays on the marketplace, where Tapish sends no email, contract or invoice | Decisions 16 and 34. For them Tapish is then a scoring and reminder tool only |
| Would leave if | A direct client insists on a card or PayPal and they have no way to take it | [W9](#w9-it-works-where-i-live). Tapish shows the user's own payment details and never takes payments (decision 13) |
| Would leave if | The price rises or a promise is broken | [H2](#h2-price-rises-broken-price-promises-and-billing-traps) |

One honest note on persona C. The "lead to paid" promise serves the direct half of their
work. On the marketplace half, Tapish scores, drafts and reminds, and the user does every
step on the marketplace by hand
([journey 10f](#10f-a-marketplace-lead-submitted-by-hand)).

### Not our user

| Sketch | Who | Why not | What it rests on |
|---|---|---|---|
| The agency that wants hands-off automatic bidding | A team that wants proposals sent for it all day, and pays $59 to $640 a month for Vollna's bidding add-on or $129 to $499 for GigRadar (prices as read on 2026-12-24; Vollna's page shows the lowest bidding tier as $59 in one place and "from $149" in another) | Automatic bidding is banned by our hard product rules and by the marketplace, which names restriction or a permanent block as the penalty. The word "Autopilot" will draw this buyer, so the first screen that explains it should say plainly that the app never submits anything on a marketplace (decision 40). We do not chase this buyer with half-measures | [A3](#a3-automatic-bidding), [B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted), [Vollna pricing](https://www.vollna.com/pricing), [GigRadar pricing](https://gigradar.io/pricing), decision 5 |
| The senior developer with two retainers who is happy with a spreadsheet | A few long-term clients who pay by bank transfer on time. Nothing to track, nothing to chase | There is no pain to remove. The Free plan is there if they want an invoice. We do not shape the product around them. We do listen to their warning that business clients ignore pay links and want a PDF, because their clients resemble persona A's | [D6](#d6-dashboards-health-scores-and-scores-without-reasons), [D3](#d3-built-in-card-processing-and-pay-links), [thread](https://news.ycombinator.com/item?id=42607269), [thread](https://news.ycombinator.com/item?id=42897336) |

---

## 9. Priorities (MoSCoW)

The four lists below follow the Priorities section of `docs/04_PRD.md` (Part 1, section
8), as read on 2026-12-24.

The PRD says its Must list rests on "strong evidence, the brief, or the owner's
requirement", and leaves it to this document to say which is which. The table does that.
Where an item is on a list because the owner requires it and not because users asked for
it, the basis reads "owner's requirement". That applies to two items: M12 on the Must list,
and the Autopilot level on the Should list. For both, the evidence for full automation is
mixed ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)).

Words used for the strength of evidence:

| Word | Meaning |
|---|---|
| Strong | Many voices on many places, and the fact-checker confirmed the theme |
| Fair | A clear theme, but from few places, one kind of user, or self-selected reviewers |
| Thin | A handful of voices, or people who sell something related |
| None | Nobody in the research mentioned it |

Every "how we will know it works" is our own proposal and has not been tested (proposal, not
tested). "Design partners" are the first 30 people who agree to use the product and give
feedback (`docs/01_IDEAS.md`, section 4, idea 1). They should come from several countries
(decision 37); the waiting list in
[section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply) is how they are
found.

### Must

| # | Must | Main evidence | Strength |
|---|---|---|---|
| M1 | Capture from anywhere in two taps | [W11](#w11-a-client-pipeline-i-own); against it, [W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding) | Thin |
| M2 | A score with reasons and user-set rules, including red flags | [H4](#h4-paying-to-apply-and-hearing-nothing), [W8](#w8-knowing-which-leads-are-worth-the-time) | Strong for the pain, thin for the cure |
| M3 | An honest proposal draft the user edits and sends | [W12](#w12-proposal-help-that-sounds-like-me), [H8](#h8-ai-spam-and-ai-pushed-on-me) | Fair |
| M4 | A pipeline with follow-ups that stop on reply | [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts) | Fair |
| M5 | Proposal to contract to invoice in one flow | [W2](#w2-one-light-place-from-proposal-to-paid) | Fair |
| M6 | Invoices with deposits, part payments, reminders and the user's own payment details | [W3](#w3-getting-paid-on-time-and-in-full), [H3](#h3-my-money-is-held-or-my-account-is-closed) | Strong for the invoice features, mixed for "no pay button" |
| M7 | Phone and web doing the same things, with offline for core work | [W6](#w6-real-work-on-the-phone) | Fair for the phone, none for offline |
| M8 | Setup in minutes with sample data | [W10](#w10-simple-quick-setup), [H7](#h7-too-complicated) | Strong for simple setup, none for sample data |
| M9 | Client pages with no login | [H9](#h9-it-embarrasses-me-in-front-of-clients) | Fair, and one-sided |
| M10 | Export, deletion and honest billing | [H2](#h2-price-rises-broken-price-promises-and-billing-traps), [H12](#h12-lock-in-and-lost-data) | Strong for price rises, fair for the rest |
| M11 | A way to reach a real person | [H1](#h1-support-you-cannot-reach) | Strong for the complaint, weak for the praise |
| M12 | Autopilot at the Assisted level, with Approvals, "Done for you" and the pause switch | Owner's requirement. For it: [A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves), [A4](#a4-a-first-draft-to-edit). Against it: [B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline) | Owner's requirement. The evidence for full automation is mixed: fair for chores done for the user, none for the rest |

#### M1. Capture from anywhere in two taps

- **Evidence:** leads come from many directions. Established freelancers name referrals,
  former colleagues, direct enquiries and marketplaces
  ([W11](#w11-a-client-pipeline-i-own): 15 places, 10 Hacker News threads and 5 articles,
  partly verified). A survey of 2,250 US workers found four channels in use
  ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)).
  One freelancer keeps every proposal in a spreadsheet by hand
  ([DEV post](https://dev.to/itsmstfbysl/my-6-month-upwork-journey-what-i-learned-becoming-top-rated-g8j)).
- **What is missing:** nobody asked to paste or share leads by hand. Customers of lead tools
  praise the opposite: leads brought to them
  ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding), 31 voices on 5 places).
  The researcher expects many users to tire of pasting (`docs/01_IDEAS.md`, section 4).
- **Strength:** thin. It is a Must because every later step depends on it, and because
  collecting from a marketplace automatically is ruled out (decisions 5 and 40).
- **How we will know it works:**
  1. In a test on a mid-priced Android phone, sharing a job post into Tapish takes two taps
     once the share sheet is open, and under 15 seconds to a saved lead.
  2. Leads captured per active design partner in week 4, compared with week 1. A fall of
     more than half means capture has become a chore.
  3. Captured leads by source. If nearly all come from one source, "anywhere" is not what
     people use.

#### M2. A score with reasons and user-set rules, including red flags

- **Evidence for the pain:** paying to apply and hearing nothing
  ([H4](#h4-paying-to-apply-and-hearing-nothing): 77 voices on 21 places: 5 Trustpilot
  profiles, 3 Hacker News threads, 1 App Store listing and 12 articles; mostly verified).
  One Connect costs $0.15
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/211062898-About-Connects-costs-uses-balances-and-expiration)).
- **Evidence for the cure:** [W8](#w8-knowing-which-leads-are-worth-the-time): 30 voices on
  18 places, partly verified. The clearest statement is from an author who is building a
  scoring tool
  ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817)).
  "With reasons" rests on three reviews of one extension that call its score arbitrary
  ([extension reviews](https://chromewebstore.google.com/detail/upwork-job-scorer-spam-de/fijfnmejolpffhlacgonlnmhdbpnndjk/reviews)).
  "Red flags" rests on Upwork reviewers describing fake posts
  ([Upwork low-star reviews, page 5](https://www.trustpilot.com/review/www.upwork.com?stars=1&stars=2&stars=3&sort=recency&page=5))
  and on a second-hand report of clients hiding instructions in posts
  ([GigRadar blog](https://gigradar.io/blog/ai-proposals-upwork)).
- **Strength:** strong for the pain, thin for the cure.
- **How we will know it works:**
  1. The share of scored leads where the user opens the reasons, and the share of users who
     change at least one rule in the first week.
  2. After eight weeks, reply and win rates for leads scored Hot or Warm against leads
     scored Cold or Mild. If they do not differ, the default rules are wrong.
  3. An automated test: every post in the test set that carries an instruction aimed at AI
     gets the red flag.
  4. Each design partner is asked whether the score ever stopped them spending on a lead.

#### M3. An honest proposal draft the user edits and sends

- **Evidence:** [W12](#w12-proposal-help-that-sounds-like-me): 13 voices on 10 places, mostly
  verified. [H8](#h8-ai-spam-and-ai-pushed-on-me): 36 voices on 22 places; the leads side is
  partly verified and the suites side is not fact-checked. One reviewer says an AI assistant
  made up proposal content
  ([Plutio low-star reviews](https://www.trustpilot.com/review/plutio.com?stars=1&stars=2&stars=3),
  not fact-checked). "Never claim skills the user does not have" is a hard product rule
  (`CLAUDE.md`).
- **Against:** drafting is free elsewhere
  ([Upwork help](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP)),
  and people who win work say choosing matters more than writing
  ([D4](#d4-more-and-faster-proposals)).
- **Strength:** fair that a first draft is welcome. No evidence that anyone pays for it.
- **How we will know it works:**
  1. An automated test on a fixed set of profiles and job posts: no draft names a skill, a
     client or a result that is not in the Profile. The target is zero.
  2. The share of drafts the user edits before approving. If most go out unedited, check
     whether they read as generic.
  3. The share of drafts approved or copied, against the share thrown away.
  4. Design partners are asked: "Did it sound like you?"

#### M4. A pipeline with follow-ups that stop on reply

- **Evidence:** [W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts): 39
  voices on 18 places (5 Trustpilot profiles, 4 Hacker News threads, 3 store listings and 6
  articles), verified; the time savings are self-reported
  ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6)).
- **Against:** one commenter says silence after one personal follow-up is the answer
  ([thread](https://news.ycombinator.com/item?id=49110248)).
- **About "stop on reply":** nobody asked for it by name. It is a safety rule. A follow-up
  that arrives after the client has answered is the kind of mistake
  [H9](#h9-it-embarrasses-me-in-front-of-clients) describes. It works when the client
  replies to an email sent through Tapish (decision 17). A marketplace client replies on the
  marketplace, where Tapish cannot see. For those leads a follow-up is a reminder to the
  user, and no email is offered (`docs/prd/02_leads_inbox_scoring.md`, section 4.5).
- **Strength:** fair.
- **How we will know it works:**
  1. The decision test in `docs/01_IDEAS.md`, section 7: at least 10 of the first 30 design
     partners still use the pipeline every week after four weeks.
  2. An automated test: after a reply arrives at the thread's address, no further step is
     sent. The target is zero follow-ups after a reply.
  3. The share of leads that end as won, lost or dropped within 60 days instead of staying
     open (PRD principle 4).

#### M5. Proposal to contract to invoice in one flow

- **Evidence:** [W2](#w2-one-light-place-from-proposal-to-paid): 53 voices on 9 places (6
  Trustpilot profiles, 2 App Store listings and TrustRadius), verified with corrections. The
  reviewers chose to write and are mostly in the US, Canada and the UK
  ([HoneyBook reviews, page 6](https://www.trustpilot.com/review/honeybook.com?page=6),
  [Plutio reviews](https://www.trustpilot.com/review/plutio.com)).
- **Against:** in a 13-comment thread, three of four experienced commenters say a
  spreadsheet and a PDF are enough ([thread](https://news.ycombinator.com/item?id=42607269)).
- **Limits:** whether an e-signature or our contract wording holds in any country was not
  researched. For a client who came from a marketplace, the flow stays closed until the user
  records that the marketplace's rules allow direct work (decisions 16 and 34).
- **Strength:** fair. It is good for the money half alone. Nothing shows demand for the
  money half joined to a lead inbox.
- **How we will know it works:**
  1. A test: from an accepted proposal, the contract and the first invoice are made without
     retyping the client, the items or the amounts.
  2. The median time from "Won" to contract sent, and from contract signed to first invoice
     sent.
  3. The share of accepted proposals that reach a signed contract, and of signed contracts
     that reach an invoice, inside Tapish.

#### M6. Invoices with deposits, part payments, reminders and the user's own payment details

- **Evidence:** [W3](#w3-getting-paid-on-time-and-in-full): 47 voices on 23 places, mostly
  verified. In one survey of just over 600 Dutch freelancers, 48% were paid late in the past
  year
  ([NL Times](https://nltimes.nl/2025/10/26/nearly-fifth-freelancers-face-financial-problems-due-late-payments)).
  For "the user's own payment details":
  [H3](#h3-my-money-is-held-or-my-account-is-closed) (95 voices on 15 places, partly
  verified), [H6](#h6-fees-i-cannot-avoid) (58 voices on 15 places) and
  [W9](#w9-it-works-where-i-live) (26 voices on 21 places).
- **Against:** software firms in Pakistan say they lose clients who expect PayPal or Stripe
  ([Arab News](https://www.arabnews.pk/pakistan/pakistani-freelancers-small-tech-firms-lose-clients-over-payment-gateway-restrictions-3007653)).
  One tool maker says the maker's small-business clients paid by card without trouble
  ([thread](https://news.ycombinator.com/item?id=42897336)). Tapish is for freelancers in
  any country (decision 37), and some of their clients are used to a pay button. For those
  clients an invoice without one is weaker. The user can put their own payment link on the
  invoice, from any payment service they already use. Tapish adds no pay button of its own
  and never holds money (decision 13).
- **Strength:** strong for deposits, part payments and reminders. Mixed for an invoice with
  no pay button.
- **How we will know it works:**
  1. The share of sent invoices marked paid, and the median days between due date and paid.
  2. The share of invoices that use a deposit or a payment schedule.
  3. Reminders sent after the client had already paid. The target is zero. The client's
     "I have sent the payment" form pauses reminders
     (`docs/prd/05_projects_time_invoices_portal.md`, INV-12).
  4. Each design partner is asked whether a client refused or delayed because there was no
     card or PayPal button. We count the answers.

#### M7. Phone and web doing the same things, with offline for core work

- **Evidence for the phone:** [W6](#w6-real-work-on-the-phone): 33 voices on 13 places,
  verified; many of the App Store reviews are from 2019 to 2024
  ([FreshBooks on the App Store](https://apps.apple.com/us/app/freshbooks-invoicing-app/id1052884030?see-all=reviews)).
  The closest rival marks its phone app "Soon" ([Workup](https://useworkup.com/)).
- **Evidence for offline:** none direct. No reviewer asked for it. The indirect support is
  FreshBooks users locked out for days in December 2026
  ([Accounting Today](https://www.accountingtoday.com/news/freshbooks-returns-after-2-day-outage-from-attempted-cyberattack))
  and the 2024 internet disruption in Pakistan
  ([Express Tribune](https://tribune.com.pk/story/2488471/pak-e-lancers-in-a-quandary)).
  Offline is our judgement (decision 23).
- **Strength:** fair for the phone, none for offline.
- **How we will know it works:**
  1. A checklist test: every Must on this list can be finished on a phone alone.
  2. The share of sessions on a phone and on the web.
  3. The share of sessions that start offline, and offline changes that sync without loss.
     The target in tests is no lost change. If almost no session starts offline after three
     months, offline gets no further work.

#### M8. Setup in minutes with sample data

- **Evidence:** [W10](#w10-simple-quick-setup): 23 voices on 6 places, verified.
  [H7](#h7-too-complicated): 58 voices on 14 places, partly verified; one reviewer could not
  set up invoices after four months
  ([HoneyBook three-star reviews](https://www.trustpilot.com/review/honeybook.com?stars=3)).
  Users of lead tools needed a person to set the tool up
  ([W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup)). The brief sets the limit:
  first value within 3 minutes of sign-up (`docs/00_BRIEF.md`).
- **What is missing:** nobody asked for sample data. It is our way of meeting the want.
- **Strength:** strong for simple setup, none for sample data.
- **How we will know it works:**
  1. A watched test with 10 new users: the time from first opening the app to a scored lead
     with reasons. The target is under 3 minutes for at least 8 of the 10.
  2. The share of new accounts that score one real lead in the first session.
  3. The share of people who try sample data and then create an account.

#### M9. Client pages with no login

- **Evidence:** [H9](#h9-it-embarrasses-me-in-front-of-clients): 29 voices on 8 places (6
  Trustpilot profiles, 1 App Store listing and TrustRadius), partly checked. Clients could
  not sign, met errors or were told to download an app
  ([Moxie low-star reviews](https://www.trustpilot.com/review/withmoxie.com?stars=1&stars=2&stars=3),
  [TrustRadius](https://www.trustradius.com/products/honeybook/reviews)). Clients rarely log
  in to portals ([D7](#d7-a-client-portal-as-a-selling-point)).
- **What is missing:** the client's own voice. Only three or four comments in all the
  research come from the client's side.
- **Strength:** fair, and one-sided.
- **How we will know it works:**
  1. The share of sent links that are opened, and of opened proposals accepted on the same
     visit.
  2. Errors on client pages for every 100 opens, counted apart from errors in the app.
  3. Five clients of design partners open a sample proposal on their own phone while we
     watch ([section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply)).

#### M10. Export, deletion and honest billing

- **Evidence:** [H2](#h2-price-rises-broken-price-promises-and-billing-traps): 98 voices on
  14 places; the price rises are verified
  ([Fstoppers](https://fstoppers.com/business/honeybooks-price-hike-coming-heres-what-need-know-and-how-save-690584))
  and the billing traps are not fact-checked. [H12](#h12-lock-in-and-lost-data): 24 voices on
  11 places; the suites side is not fact-checked.
  [W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan): 33 voices on 14 places.
- **Strength:** strong for price rises. Fair for billing traps and lock-in, because those
  themes fell in the part the fact-checkers did not reach.
- **How we will know it works:**
  1. A test: on the Free plan, and after a paid plan has ended, a full export finishes
     without contacting support, and the files open in a spreadsheet and a PDF reader.
  2. A test: cancelling is done inside the app, and access lasts to the end of the paid
     period (decision 11).
  3. Logs show a reminder 7 days before every yearly renewal (decision 11).
  4. Billing complaints and refund requests for every 100 paying accounts.
  5. A test: deleting an account removes its data and tells the user so.

#### M11. A way to reach a real person

- **Evidence:** [H1](#h1-support-you-cannot-reach): 141 voices on 16 places (15 Trustpilot
  profiles and 1 App Store listing), verified
  ([Wave low-star reviews](https://www.trustpilot.com/review/waveapps.com?stars=1&stars=2)).
  [W1](#w1-a-real-person-who-answers-fast-and-helps-with-setup): 89 voices on 7 Trustpilot
  profiles, partly verified and weak.
- **What is missing:** how one founder delivers this. Not researched. Decision 41 sets the
  method: help pages, a contact form, and a reply drafted in the admin panel and approved by
  a person.
- **Strength:** strong for the complaint, weak for the praise.
- **How we will know it works:**
  1. The median time from a user's message to a reply that a person approved.
  2. The share of messages answered by a person. The target is all of them.
  3. The hours a week the founder spends on support.
  4. The share of replies the user marks as not answering the question.

  No reply time is promised in public until the first measure has run for a month.

#### M12. Autopilot at the Assisted level, with Approvals, "Done for you" and the pause switch

At this level the app prepares the next step for every lead and the user approves it with
one tap. "Approvals" is the list of prepared things that wait. "Done for you" is the log of
what the app did by itself. The pause switch stops all automatic work (PRD section 6).

- **Basis:** owner's requirement. The owner requires a fully automated system (decision
  39). The item is not on the list because of the research. The evidence for full
  automation is mixed
  ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)), and it
  supports this level better than it supports automatic sending.
- **Evidence for:** the automation people praise is chores done for them: follow-ups,
  reminders and billing
  ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves): 20 voices
  on 9 places, verified, savings self-reported). People who use AI drafts edit them before
  sending ([A4](#a4-a-first-draft-to-edit): 7 voices on 5 places, our count). One author
  says a generated draft beats a blank page, and edits every one
  ([DEV post](https://dev.to/mdrakibur179/i-tried-ai-tools-for-freelancing-heres-what-actually-helped-me-win-clients-2817)).
  That is "prepare, then approve" in one person's words. Rival tools already put an approval
  step before sending ([section 6](#what-rival-tools-sell); vendor pages).
- **Evidence against:** the automation people blame acts in their name: bids and generated
  proposals
  ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted):
  25 voices on 8 places; [B2](#b2-generated-proposals-flooding-marketplaces): 23 voices on
  16 places). 17 voices shrug at or resent AI that is pushed at them
  ([B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline)), and at this level drafts are
  prepared unasked. Messages and workflows that fail in front of a client are a complaint of
  their own ([B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client): at least
  7 voices on 6 places, our count).
- **What is missing:** nobody asked for a list of approvals, a log or a pause switch. Nobody
  was asked how much work, or how much sending, they would hand to a tool.
- **Strength:** fair for chores done for the user. None for Approvals, "Done for you" or
  the pause switch as such; those are our safeguards.
- **How we will know it works:**
  1. Of the items the app prepares, the share approved unchanged, the share edited first and
     the share dismissed. If most prepared proposal drafts are dismissed, raise the score
     line or stop preparing them by default.
  2. The median time an item waits in Approvals. A list that only grows is noise.
  3. The share of workspaces that switch to Manual in the first 30 days, and how often the
     pause switch is used.
  4. How often "Undo" is used in "Done for you". Frequent undo of automatic sorting means
     the sorting is wrong.
  5. Two automated tests that must always pass: nothing is submitted, sent or fetched on a
     marketplace, and no text written by AI goes out before the user approved that exact
     text (decision 40).

### Should

One line each on why it is not a Must.

| Should | Why not a Must | Basis |
|---|---|---|
| The Autopilot level (automatic sending from approved templates) and the visual rule builder | Owner's requirement (decision 39); the brief asks for the rule builder. The evidence for full automation is mixed ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)). Reminders and follow-ups that go out by themselves have support ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves): 20 voices). The other automatic sends have none: nobody mentioned an acknowledgement, a contract sent on acceptance, an invoice sent on signature or a receipt. People blame automation that acts in their name ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted), [B2](#b2-generated-proposals-flooding-marketplaces)), and nobody asked for a rule builder. It is a Should because the Assisted level already prepares every step, and automatic sending is the part with the most to lose in front of a client ([B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client)). When it ships, watch the share of automatic sends stopped in the cancel window, and unsubscribes and complaints for every 100 automatic sends | Owner's requirement; evidence is mixed |
| Team workspaces and roles | Asked for in the brief, and agencies want it. The agency evidence is the thinnest in this document (persona B). The data model has workspaces from the first migration, which is a hard product rule; the team screens come later | Brief; some users |
| Reports on what converts | Asked for in the brief. Some users want it: 19 voices in the leads file ([W4](#w4-follow-ups-that-run-themselves-and-a-record-of-what-converts)). Solo users shrug at dashboards ([D6](#d6-dashboards-health-scores-and-scores-without-reasons)) | Brief; evidence is mixed |
| The assistant | Asked for in the brief. Nobody in the research asked for one, and AI as a headline is shrugged at ([D1](#d1-ai-as-the-headline)) | Brief only |
| Projects and time | Asked for in the brief. Happy suite users name time tracking ([W2](#w2-one-light-place-from-proposal-to-paid)); solo users shrug at project tools ([D2](#d2-more-modules-and-heavy-project-planning)) | Brief; evidence is mixed |
| The client portal | Asked for in the brief. Clients rarely log in to portals, and a few users like one ([D7](#d7-a-client-portal-as-a-selling-point)). The single-document page is the Must (M9) | Brief; evidence is mixed |
| Recurring invoices | Asked for in the brief. One reviewer wants a deposit followed by monthly payments ([W3](#w3-getting-paid-on-time-and-in-full)). Few voices | Brief; some users |
| Booking page | Asked for in the brief. Happy suite users name scheduling as part of "one place" ([W2](#w2-one-light-place-from-proposal-to-paid)). Nobody names it as a reason to buy | Brief; some users |
| CSV import | Asked for in the brief. Moving data in is a known pain: one reviewer spent many days importing four years of records ([H7](#h7-too-complicated)) | Brief; some users |
| Alerts to Slack and Telegram | Asked for in the brief. Lead-tool users value Telegram alerts ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)), but those alerts are about fresh marketplace jobs, which we cannot supply | Brief; some users |
| The admin panel | Asked for in the brief. It is for the owner, not the user. A small part of it is needed for M11: the screen where a reply is drafted and approved (decision 41) | Brief only |

### Could

| Could | Why not a Must | Basis |
|---|---|---|
| Job-board feeds | Asked for in the brief. Some users want leads brought to them ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)). The three boards we may use (decision 32) list remote jobs. They are not the marketplace jobs those reviewers praise | Brief; some users; weak fit |
| "Viewed" tracking | Asked for in the brief. Users shrug: 2 voices ([D8](#d8-client-opened-it-tracking)). Privacy rules for tracking opens were not researched | Brief; users shrug |
| Webhooks and API | Asked for in the brief. Nobody in the research asked. Rivals sell it to agencies: GigRadar lists API access on its $499 plan ([GigRadar pricing](https://gigradar.io/pricing)), and Vollna sells it as a $10 add-on ([Vollna pricing](https://www.vollna.com/pricing)) (vendor pages) | Brief only |
| Zapier and Make | Asked for in the brief. A few lead-tool users value a link to their sales tool ([extension reviews](https://chromewebstore.google.com/detail/ogkpippnjeanpefmaahcmokejkaeipjo/reviews?hl=en)) | Brief; some users |
| Google Calendar sync | Asked for in the brief. It needs an approval from Google that we cannot get before launch; calendar invite files and our own booking page cover the basics (decision 18) | Brief only |
| Sending through Gmail or Outlook | Asked for in the brief. Our own sending address is what lets a follow-up stop on reply (decision 17) | Brief only |
| Passkeys | Asked for in the brief. Nobody in the research mentioned sign-in methods | Brief only |

### Will not build

| Will not build | Rule or evidence behind it |
|---|---|
| Automatic bidding | Hard product rule (`CLAUDE.md`; decision 40). Upwork names a temporary restriction or a permanent block as the penalty ([Upwork help](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)). 25 voices describe burned credits and restricted accounts ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted)). It has fans, 13 voices, and we lose them knowingly ([A3](#a3-automatic-bidding)). "Fully automated" never includes this |
| Scraping or any browser extension | Hard product rule; decision 5. Upwork's rule names extensions and "job alert or watcher tools" (same help page). One account was flagged for an extension that only read pages ([thread](https://news.ycombinator.com/item?id=45931298)) |
| Connections to marketplace accounts | Decisions 5 and 33. Upwork's API is for personal and internal use, not for commercial products ([Upwork help](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork)). One reviewer objected to giving a tool access to the agency's account ([H12](#h12-lock-in-and-lost-data)) |
| Sending AI-written text without approval | Hard product rule (`CLAUDE.md`; decision 40). At every level, words written by AI wait until the user has approved those exact words. Clients and freelancers both resent generated proposals ([H8](#h8-ai-spam-and-ai-pushed-on-me), 36 voices on 22 places). One reviewer says an AI assistant made up proposal content ([Plutio low-star reviews](https://www.trustpilot.com/review/plutio.com?stars=1&stars=2&stars=3), not fact-checked) |
| Holding or moving client money | Decision 13. 95 voices on held money and closed accounts ([H3](#h3-my-money-is-held-or-my-account-is-closed)); 58 on fees ([H6](#h6-fees-i-cannot-avoid)). The evidence is mixed on one point: some clients expect a pay button ([D3](#d3-built-in-card-processing-and-pay-links)) |
| Bulk or cold outreach | Hard product rule; decision 40. An automatic message goes only to a person who contacted the user first or whom the user added as a client. Cold outreach is disliked by the people asked to do it and by the people who receive it (10 voices on 9 places, not fact-checked; [B4](#b4-unasked-messages-cold-and-bulk-email), [section 4](#two-thinner-complaints)) |
| Prospect lists from maps or purchased lists | Decision 15. Such lists lead to cold outreach, which the rule above forbids. Nobody in the research asked for them |
| Client "health scores" | Users shrug: 7 voices on 4 places, very thin ([D6](#d6-dashboards-health-scores-and-scores-without-reasons)). One commenter doubts any score that depends on typing data in ([thread](https://news.ycombinator.com/item?id=42607269)) |
| Heavy project planning | Users shrug: 15 voices on 7 places, not fact-checked ([D2](#d2-more-modules-and-heavy-project-planning)) |
| A second language at launch | Owner's requirement: English only (decision 36). The customers Tapish is built for work in English (decision 37). No community that writes in another language was reached, so the research says nothing for or against. Dates, numbers, currency and paper size still follow the user's region (decision 44) |

### Decisions that rest on thin evidence

The decisions stand. This table says which ones the research supports weakly, so the owner
knows what to watch first.

| Decision | What it says | What the evidence shows | What to watch |
|---|---|---|---|
| 13 | Never hold client money. The reason given: frozen payouts are the most damaging complaint, and many freelancers prefer bank transfer | Only about half of the 18 HoneyBook cases are real freezes or closures ([H3](#h3-my-money-is-held-or-my-account-is-closed)). "Prefer bank transfer" rests on a 13-comment thread and a few reviewers ([D3](#d3-built-in-card-processing-and-pay-links)). Some clients expect a pay button ([W9](#w9-it-works-where-i-live)). For clients abroad who are used to paying by card, an invoice without one is weaker. The user's own payment link on the invoice is the only answer Tapish has | M6, measure 4 |
| 11 | Billing promises. The reason cites silent renewals and lock-in in the suites research | Those two themes were in the part of the suites file that was not fact-checked ([H2](#h2-price-rises-broken-price-promises-and-billing-traps), [H12](#h12-lock-in-and-lost-data)). The promise that the price stays the same is the kind Indy's reviewers say was broken | Never raise a subscriber's price |
| 20 | A rule-based score with reasons. The reason given: reviewers dismiss scores they cannot explain | Three reviews of one extension with 10 ratings, last updated in November 2023 ([D6](#d6-dashboards-health-scores-and-scores-without-reasons)). Not fact-checked | M2, measures 1 and 2 |
| 22 | AI is never the headline. The reason given: "AI-powered" is ignored or resented, and choosing matters more than writing | The themes were not fact-checked. The clearest voice sells a scoring tool. Some users do value AI drafts ([D1](#d1-ai-as-the-headline), [D4](#d4-more-and-faster-proposals)) | M3, measures 2 and 3 |
| 23 | Offline for core work | No user evidence ([W6](#w6-real-work-on-the-phone)). The only support is one suite's outage and one report of a national internet disruption. Connection quality in the countries where Tapish is sold was not researched | M7, measure 3 |
| 36 | English only | Owner's requirement. The research is silent: only sources written in English were read, and no community that writes in another language was reached. Reviewers who wrote in English include people in Germany, Spain, Austria and Italy (suites researcher's observation). Whether such users need client documents in another language was not asked | Requests for another language in support messages and interviews |
| 37 | Customers anywhere who work in English. The reason given: the largest suite serves four countries only, so freelancers elsewhere are under-served | True for HoneyBook, and Wave serves two. Not researched for Moxie, Bonsai, Plutio or Indy, whose reviewers include people in several other countries ([H10](#h10-built-for-the-us)). The freelancers the suites turn away are the ones this research heard least. Where the research heard most, the suites already work and at least three tools cost less than Tapish | Countries of the first sign-ups; [section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply) |
| 38, 47 | One price in every country. Pro at $15 stands as an assumption to test; the reason cites Bonsai's entry price of $15 | Cheaper tools exist: Upwex $7.99, Workup $9, Moxie $12, and Indy at $12.50 when two years are paid at once. Larger suites cost more: HoneyBook $36, Dubsado $35 ([W5](#w5-a-fair-predictable-price-with-a-complete-cheap-plan)). One detail weakens the comparison with Bonsai: its $15 plan has no proposals, contracts or invoices. Its plan that has them is $25, or $19 billed yearly, and the fact-checker calls that the real entry price for a proposal-to-invoice flow. So Pro costs less than Bonsai like for like, and more than Moxie and Workup. No source shows what a freelancer in any country will pay. The one estimate for a lower-income country puts it at $5 to $9 a month for individuals in Pakistan, which is below $15 (researcher's estimate, `docs/01_IDEAS.md`) | Paying accounts by country in the first 500 sign-ups (decision 9) |
| 39, 40 | A fully automated system, called Autopilot, inside three fixed limits | Owner's requirement. People praise chores done for them and blame automation that acts in their name ([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)). Unasked AI features are resented, and the default level prepares drafts unasked. Four of the automatic sends have no evidence either way. Nobody was asked how much they would hand over. The word draws the buyer we refuse (see "Not our user") | M12, measures 1 to 4; interview questions 1 to 4 |
| 41 | Support is help pages and a contact form; a person approves a drafted reply | Reaching a person is the top complaint and praise. Template and AI-style replies are part of the complaint ([H1](#h1-support-you-cannot-reach)). How one founder keeps up with users in every time zone was not researched | M11, measures 1 to 4 |
| 42 | The recommended database region is Frankfurt, which keeps client data in the EU | The research is silent. No reviewer mentioned where data is kept. Privacy and data-location rules were not researched for any country | Questions about data location from the first users; unknown 10 in [section 11](#11-what-we-still-do-not-know-and-how-to-find-out-cheaply) |
| 43 | Tapish is the working name until a domain and trademark check | The research is silent. Nobody was shown the name | Ask each interviewee to say it and spell it |
| 44 | Invoices carry tax lines, tax IDs and a reverse-charge note | Users want invoices that fit where they live ([W9](#w9-it-works-where-i-live)). The tax rules of any country were not researched | Check official pages before any tax wording ships |
| 45 | The visual direction, Ink & Ember | The research is silent on how the product should look. Two reviewers chose the direction; no user saw it. The nearest evidence: one customer left a suite saying its new interface looks AI-generated ([D1](#d1-ai-as-the-headline)), and redesigns that slow down simple tasks are a complaint ([H7](#h7-too-complicated)) | Show the first screens in the interviews |
| 46 | The AI allowances in each plan are provisional. A workspace that uses its whole allowance should cost at most 40% of what it pays | No user evidence on how many drafts or readings people use. The decision's own figure, from an audit of `docs/02_MARKET.md`: a Pro workspace at its limit could cost about $15 a month in AI against $13.75 received, which is 15 / 13.75 = 109% (modelled estimate). If allowances are cut later, users will read it as a broken promise ([H2](#h2-price-rises-broken-price-promises-and-billing-traps)) | AI cost for each paying workspace, measured before the allowances are published |
| 16, 34 | Marketplace leads are tagged, and direct work needs the user's confirmation | Users want a pipeline they own ([W11](#w11-a-client-pipeline-i-own)). For marketplace leads the flow from M5 onward stays closed, so the "lead to paid" promise mostly serves direct and referral leads ([journey 10f](#10f-a-marketplace-lead-submitted-by-hand)) | Share of won leads that came from a marketplace |

One more risk is not tied to a decision. The scope is wide: 11 Should items and 7 Could
items on top of 12 Musts. Bugs and unwanted modules are complaints in their own right
([H5](#h5-bugs-outages-and-changes-that-break-things),
[D2](#d2-more-modules-and-heavy-project-planning)). The Musts get the polish first.

---

## 10. Journeys

Six journeys, each as numbered steps with a time for each step.

| | Journey | Who acts |
|---|---|---|
| 10a | The first three minutes | The user |
| 10b | The daily loop on a phone | The user |
| 10c | One direct lead, from capture to paid | The user, with the app preparing each step |
| 10d | The client's side | The client |
| 10e | The app works while the user is away | The app, then the user |
| 10f | A marketplace lead, submitted by hand | The user, on the marketplace |

**Every time below is a target (proposal, not tested).** Nobody has been timed, because the
app does not exist yet. The times count the user's own hands-on time. Waiting for a client
is not counted. The first journey must fit the brief's limit: first value within 3 minutes
of sign-up, which is 180 seconds.

Screens are named as in `docs/04_PRD.md` and its module files in `docs/prd/`, with the
screen's number in brackets.

Journeys 10a to 10d assume the default automation level, Assisted: the app prepares the
next step and the user approves it with one tap (PRD section 6). Where the Autopilot level
changes a step, the step says so. Journey 10e shows both levels with the app acting first.

### 10a. The first three minutes

The goal is a scored lead with reasons and an offer to draft a proposal.

**Path 1: "Try with sample data".** No account and no network (decision 28).

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | Open the app. Two choices: "Try with sample data" and "Create account" | Welcome (WEL-01) | 10 |
| 2 | Tap "Try with sample data". Today opens with sample leads | Start the demo (DEMO-01), then Today (TODAY-01) | 5 |
| 3 | Open the hottest lead. Read the score, its word and its reasons | Lead detail (LEAD-02) with Score reasons (SCORE-01) | 30 |
| 4 | Change one scoring rule, for example the lowest budget worth taking, and watch the score change | Scoring rules (SCORE-02) | 30 |
| 5 | Tap "Draft proposal". A sample draft appears, marked as a sample. Real drafting needs an account, because AI runs on the server only | Proposal studio (STUDIO-01) | 30 |
| 6 | The app offers: "Create an account to score your own leads" | Create account (AUTH-01) | 15 |
| | **Total: 10 + 5 + 30 + 30 + 30 + 15** | | **120 (2 minutes)** |

**Path 2: a new account.** This is the path the PRD sets its own target for: a scored lead
in under 180 seconds from opening the Create account screen
(`docs/prd/01_start_account_settings.md`).

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | Tap "Create account". Sign in with Google, Apple or email | Welcome (WEL-01), then Create account (AUTH-01) | 35 |
| 2 | Name a role and pick three skills. Importing a CV is offered and can be skipped | Step 1: what you do (ONB-01) | 20 |
| 3 | Enter two rates and the currency | Step 2: your rates and goals (ONB-02) | 15 |
| 4 | Pick the places leads come from | Step 3: where your leads come from (ONB-03) | 10 |
| 5 | One screen with the Assisted defaults already on. Tap "Continue" | Step 4: what should Tapish do for you? (ONB-07) | 10 |
| 6 | Paste a first lead and tap "Score this lead", or tap "Try a sample lead instead" | Your first lead (ONB-04) | 20 |
| 7 | The app reads the lead into fields | Lead detail (LEAD-02) | 10 |
| 8 | The score appears with its reasons. The user reads them | First score banner (ONB-05) and Score reasons (SCORE-01) | 30 |
| 9 | For a Hot lead the banner says a draft is being prepared and will wait in Approvals. Any other lead shows "Draft a proposal" | First score banner (ONB-05); Approvals (APR-01) | 5 |
| | **Total: 35 + 20 + 15 + 10 + 10 + 20 + 10 + 30 + 5** | | **155 (2 minutes 35 seconds)** |

If the app cannot read the lead (no connection, or the month's AI reading allowance is used
up), the user fills three fields by hand. Step 7 then takes 30 seconds instead of 10: 155 -
10 + 30 = 175 seconds. That is 5 seconds inside the limit, which is tight. Every setup step
can be skipped, and the score still works on the device.

**Where people are most likely to give up, and what the product does**

| Where | Why | What the product does |
|---|---|---|
| Before step 1 | Asked to sign up before seeing anything. Complicated setup is a top complaint ([H7](#h7-too-complicated)) | Path 1 needs no account (decision 28) |
| Step 1 | Waiting for a confirmation email | Sign-in with Google or Apple needs no email step. For email sign-up, setup should carry on while the address is unconfirmed (proposal, not tested) |
| Steps 2 to 4 | A long profile form | Only what the score needs is asked. Every step has "Skip for now". The rest of the Profile can wait until the first proposal |
| Step 5 | "Will it send things for me?" People blame automation that acts in their name ([B1](#b1-automatic-bidding-that-burns-credits-and-tools-that-get-the-account-restricted)) | The screen lists in plain words what Assisted does. Each prepared step waits in Approvals for one tap. The only messages that go out later by themselves are follow-ups and reminders the user switched on (PRD section 6) |
| Step 6 | Nothing to paste right now | A sample lead is one tap away. An empty screen offers sample data where it helps (PRD section 7) |
| Step 6 | The first paste from a marketplace shows the Marketplace notice (CAP-05) about that marketplace's rules (decision 16) | One short screen, shown once. It costs a few seconds and it is honest |
| Step 7 | Reading is slow or fails | Fields by hand. The score is worked out on the device and always works (PRD section 4) |
| Step 8 | The score looks arbitrary ([D6](#d6-dashboards-health-scores-and-scores-without-reasons)) | Every point has a reason, and each reason leads to the rule behind it (decision 20) |

### 10b. The daily loop on a phone

One visit to Today on an ordinary day. The counts (two replies, three hot leads and so on)
are an example, not a finding.

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | Open Today from a notification | Today (TODAY-01) | 5 |
| 2 | Glance at what the app captured, sorted and stopped since the last visit | "Done for you" (AUTO-07) | 15 |
| 3 | Clients who replied (2): read each one, then approve the prepared reply or write a line. 45 each | Messages (MAIL-01); Approvals (APR-01) | 90 |
| 4 | Hot leads (3): read the reasons, then keep the prepared draft for later, snooze or dismiss. 30 each | Lead detail (LEAD-02); Snooze (LEAD-04); Dismiss reason (LEAD-05) | 90 |
| 5 | Follow-ups due (3): each is a sequence step set to "write a personal note". Read and approve each prepared note. 20 each | Approvals (APR-01) | 60 |
| 6 | Overdue invoices (2): open each one and see which reminder went out. Reminders were switched on when the invoice was sent, so they need no tap. Record a payment that arrived. 30 each | Invoice detail (INV-07); Record payment (PAY-02) | 60 |
| 7 | Capture one lead seen elsewhere, by sharing it into Tapish | Share into Tapish (CAP-04) | 15 |
| | **Total: 5 + 15 + 90 + 90 + 60 + 60 + 15** | | **335 (5 minutes 35 seconds)** |

Editing a proposal is not in this loop. It takes about 10 minutes and belongs to journey
10c.

This loop takes about the same time at the Assisted and Autopilot levels. At every level,
template steps of a sequence the user started and reminders the user switched on for an
invoice go out by themselves, and a personal note written by AI waits for the user's
approval (PRD section 6). What the Autopilot level changes is who starts them: a rule
starts the follow-up sequence when a proposal or contract is sent, and turns on reminders
when an invoice is sent.

**Where people are most likely to give up, and what the product does**

| Where | Why | What the product does |
|---|---|---|
| Step 1 | Today is empty on a quiet day, so there is no reason to come back | The empty screen says so in one sentence and offers one action (PRD section 7). No invented urgency |
| Step 3 | A client replied on a marketplace. Tapish cannot see that reply, so the lead looks silent | For marketplace leads a follow-up is a reminder to the user, never an email. The user marks the reply by hand. Stop-on-reply works only for email sent through Tapish (decision 17) |
| Step 4 | Prepared drafts pile up and feel like AI pushed at the user ([B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline)) | The user sets the score line and a daily cap for automatic drafts. One tap dismisses. The Manual level prepares nothing (PRD section 6) |
| Step 5 | Fear of nagging a client. One commenter says silence after one follow-up is the answer ([thread](https://news.ycombinator.com/item?id=49110248)) | A sequence stops on a reply, an unsubscribe or a lead marked Lost (PRD section 6). Every lead ends as won, lost or dropped on purpose (PRD principle 4) |
| Step 6 | A reminder reaches a client who has already paid | The client's "I have sent the payment" form pauses reminders until the user checks (`docs/prd/05_projects_time_invoices_portal.md`, INV-12) |
| Step 7 | Capturing by hand becomes a chore. This is the weakest point of the product ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)) | Two taps from the share sheet. A forwarding address, a web form and a booking page bring leads in with no work. Marketplace jobs still have to be shared by hand |
| Any step | Weak connection | Leads, notes, tasks and follow-up steps can be written offline and sync later (decision 23). Sending waits for the network |
| Any step | Too many notifications | A locked phone shows no amounts or client names unless the user allows it (PRD section 7). How many notifications a day people accept was not researched |

### 10c. One direct lead, from capture to paid

A direct lead: an enquiry from a referral or the user's own website. Waiting for the client
takes days and is not counted.

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | **Capture.** The enquiry arrives through the web form or forwarding address by itself, or the user shares it in | Public lead form (FORM-03), Email forwarding (CAP-08) or Share into Tapish (CAP-04) | 20 |
| 2 | **Score.** The user reads the score and its reasons. This one is Hot | Lead detail (LEAD-02) with Score reasons (SCORE-01) | 30 |
| 3 | **Proposal.** A draft is waiting in Approvals. The user edits it, checks the price and approves. The client gets a link and a PDF | Approvals (APR-01), Proposal studio (STUDIO-01), Proposal builder (PROP-03), Send proposal (PROP-06) | 600 |
| 4 | **Follow-up.** The user starts the follow-up sequence with one tap. On the Autopilot level it starts by rule. It stops when the client replies | Start a sequence (SEQ-03) | 15 |
| 5 | **Won.** The client accepts on the proposal page. The user is told and the lead is marked Won | Public proposal page (PUB-01); Pipeline board (PIPE-01) | 10 |
| 6 | **Contract signed.** The contract is prepared from the accepted proposal. The user reads and approves it; on the Autopilot level it is sent by rule from the approved template. The client signs. The user countersigns with one tap, which is never automatic | Convert accepted proposal (PROP-08), Send for signature (CON-05), Sign for the workspace (CON-06) | 120 |
| 7 | **Project.** The project and its milestones are created from the signed contract. The user checks them | Project overview (PROJ-03), Milestones (PROJ-04) | 45 |
| 8 | **Invoice.** The first invoice is prepared from the contract, split into a deposit and a balance. The user checks the payment details and approves. "Send payment reminders" is already ticked on the send screen, so one tap approves the invoice and its reminders | Invoice builder (INV-02), Payment details (PAY-07), Send invoice (INV-06) | 60 |
| 9 | **Part payment.** The client pays the deposit to the user's bank, Payoneer or Wise account, or through the user's own payment link. The user records it. The invoice shows "Partially paid" | Record payment (PAY-02), Invoice detail (INV-07) | 20 |
| 10 | **Reminder.** The balance passes its due date. The reminder goes out by itself, because reminders were switched on at step 8. The user sees it in the log | "Done for you" (AUTO-07) | 10 |
| 11 | **Paid.** The user records the last payment. The invoice shows "Paid" and a receipt is ready for the client | Record payment (PAY-02), Receipt and thank-you (PAY-08) | 20 |
| | **Total: 20 + 30 + 600 + 15 + 10 + 120 + 45 + 60 + 20 + 10 + 20** | | **950 (15 minutes 50 seconds)** |

Ten of those minutes are the proposal. The other ten steps add up to 950 - 600 = 350
seconds, just under 6 minutes.

A lead that came from a marketplace does not follow this journey. It follows
[journey 10f](#10f-a-marketplace-lead-submitted-by-hand).

**Where people are most likely to give up, and what the product does**

| Where | Why | What the product does |
|---|---|---|
| Step 3 | The draft sounds generic ([H8](#h8-ai-spam-and-ai-pushed-on-me)) | The draft uses only the user's Profile (PRD principle 3). A thin Profile gives a thin draft, so the screen asks for one past result when the Profile is nearly empty (proposal, not tested) |
| Step 3 | The Free plan sends 3 documents a month in total. One journey uses 1 proposal + 1 contract + 1 invoice = 3 | A Free user completes one lead a month. The limit message says what the limit is and when it resets, and nothing is hidden or deleted (PRD section 4) |
| Steps 4 and 5 | The client goes silent | The sequence runs to its end, then the lead is offered as Lost or dropped. It is not left open (PRD principle 4) |
| Step 6 | The user does not trust the contract wording. Whether our templates or an e-signature hold in any country was not researched | Templates can be edited. They should be described as a starting point and not as legal advice (proposal, not tested) |
| Step 6 | Three steps in a row wait for the user's tap, and the client cools | Approvals waiting are the first thing Today shows (PRD section 5). The Autopilot level sends the contract and the first invoice by rule ([journey 10e](#10e-the-app-works-while-the-user-is-away)) |
| Step 8 | The client wants to pay by card ([W9](#w9-it-works-where-i-live)) | The invoice shows the user's own payment details and any payment link the user already has. Tapish has no pay button of its own (decision 13). Some clients will not be satisfied |
| Step 9 | The user forgets to record a payment, and the client keeps getting reminders | The client can say "I have sent the payment", which pauses reminders (INV-12). Today shows "Client says paid" until the user checks |

### 10d. The client's side

The client has no account and no app (decision 21). At the Assisted level the documents
arrive as three emails, so there are three short visits.

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | **Visit 1.** Opens the email on a phone. It shows the freelancer's name and business and carries the PDF. Taps the link | The email | 10 |
| 2 | The proposal opens in the browser. Reads it | Public proposal page (PUB-01) | 120 |
| 3 | Taps "Accept", types their full name and confirms | Accept proposal (PUB-02) | 20 |
| 4 | **Visit 2.** Opens the contract email and taps the link | The email | 10 |
| 5 | Confirms who they are and agrees to sign electronically | Signing page (SIGN-01): steps 1 and 2 (SIGN-02, SIGN-03) | 15 |
| 6 | Reads the contract | Signing page: step 3 (SIGN-04) | 120 |
| 7 | Draws or types a signature and confirms | Signing page: step 4 (SIGN-05), then Signed (SIGN-06) | 30 |
| 8 | **Visit 3.** Opens the invoice email and taps the link | The email | 10 |
| 9 | Sees the amount, the due date and "How to pay": the freelancer's bank, Payoneer or Wise details with copy buttons, or the freelancer's own payment link | Public invoice page (INV-11) | 40 |
| 10 | Copies the details or downloads the PDF | Public invoice page (INV-11) | 20 |
| 11 | After paying through their own bank, taps "I have sent the payment" and gives the amount and date | "I have sent the payment" form (INV-12) | 30 |
| | **Total: 10 + 120 + 20 + 10 + 15 + 120 + 30 + 10 + 40 + 20 + 30** | | **425 (7 minutes 5 seconds)** |

If the freelancer asked for an email code (PUB-05), the client also types a six-digit code
when accepting and when signing. That time is not counted above.

**Where a client is most likely to give up, and what the product does**

| Where | Why | What the product does |
|---|---|---|
| Step 1 | An email with a link from a sender they do not recognise | The email shows the freelancer's real name and business and carries the PDF, so the link is not the only way in (decisions 17 and 21) |
| Step 2 | Asked to log in, give an email or download an app. Reviewers report all three ([H9](#h9-it-embarrasses-me-in-front-of-clients)) | Never. One link opens the page |
| Step 2 | The page is slow or broken on an older phone | Client pages are a separate light web page (decision 21). They need their own tests on ordinary phones |
| Steps 4 and 8 | Three emails and two waits. Each wait is a chance to cool | The accept page says what comes next and from whom. The Client portal home (PORTAL-03) shows all three documents on one page. Sending the contract with the proposal, so that the client accepts and signs in one visit, is worth designing (proposal, not tested) |
| Step 7 | Doubt about signing on a phone | The brief asks for a record of who signed and when. Both sides should get the signed PDF (proposal, not tested). Legal standing by country was not researched |
| Step 9 | The client must send it to an accounts department | The PDF is attached, and the link works for whoever opens it. One commenter's business clients ignored pay links and used the PDF ([thread](https://news.ycombinator.com/item?id=42607269)) |
| Step 9 | No pay button | Details with copy buttons, and the freelancer's own payment link if there is one. A client who insists on a card or PayPal, and whose freelancer has no such link, is not served ([W9](#w9-it-works-where-i-live)) |
| Step 11 | They paid and still get reminders | "I have sent the payment" pauses reminders at once (INV-12) |

Only three or four comments in all the research come from clients. This journey is the
least tested part of this document.

### 10e. The app works while the user is away

This is the journey the owner's requirement asks for: the app does the work, and the user
arrives to find it done or waiting for one tap (decisions 39 and 40). It is shown twice,
once at each level. In both, the lead is a direct enquiry from a source the user connected.

**Set up once.** The user connects a source: the web form, the forwarding address or the
booking page (Connections, SET-06; Email forwarding, CAP-08). For the Autopilot level the
user also chooses the level and approves each template that a rule may send (Autopilot
settings, SET-15; Allow automatic sending, TPL-09). The Autopilot
level is on the Pro and Team plans (PRD section 4).

**Part 1: at the Assisted level.** The app prepares. Each prepared step waits for one tap.

| # | Who | What happens | Screen | User's seconds |
|---|---|---|---|---|
| 1 | Client | Fills in the form on the user's website at night. Sees the form's thank-you message | Public lead form (FORM-03) | 0 |
| 2 | App | Saves the lead, reads it into fields, checks for a duplicate, scores it and adds any red flag. In this example it scores Hot | Inbox (LEAD-01) | 0 |
| 3 | App | Prepares a reply draft, because a new enquiry came from the form. Prepares a proposal draft, because the score is at or above the user's line (default: Hot, 80) and inside the daily cap. Both wait. Nothing is sent | Approvals (APR-01) | 0 |
| 4 | App | Writes what it did to the log and notifies the user | "Done for you" (AUTO-07) | 0 |
| 5 | User | In the morning, opens Today from the notification. Waiting approvals are at the top | Today (TODAY-01) | 5 |
| 6 | User | Opens the lead and reads the score and its reasons | Lead detail (LEAD-02) with Score reasons (SCORE-01) | 30 |
| 7 | User | Opens the prepared reply, reads it and approves it. One tap sends it | Approvals (APR-01) | 30 |
| | | **Total to a reply sent: 5 + 30 + 30** | | **65 (1 minute 5 seconds)** |
| 8 | User | Reads the prepared proposal. Approves it as it is with one tap, or edits it first as in journey 10c, step 3 | Approvals (APR-01), Proposal studio (STUDIO-01) | 30 to 600 |

From here the journey is 10c from step 4: each next step is prepared and waits for one tap.

**Part 2: at the Autopilot level.** Messages built from templates the user approved go out
by rule. Words written by AI still wait for the user.

| # | Who | What happens | Screen | User's seconds |
|---|---|---|---|---|
| 1 | Client | Fills in the form at night | Public lead form (FORM-03) | 0 |
| 2 | App | Saves, reads and scores the lead, as in Part 1 | Inbox (LEAD-01) | 0 |
| 3 | App | Builds an acknowledgement from the approved template. It never repeats what the sender typed. It waits in the cancel window (10 minutes unless the user changed it) and for the end of quiet hours. Then it is sent | "Scheduled" (AUTO-10) | 0 |
| 4 | App | Prepares a reply draft and a proposal draft. These are written by AI, so they wait | Approvals (APR-01) | 0 |
| 5 | User | In the morning, reads what was done and by which rule | Today (TODAY-01), "Done for you" (AUTO-07) | 15 |
| 6 | User | Reads the score and its reasons | Lead detail (LEAD-02) with Score reasons (SCORE-01) | 30 |
| 7 | User | Edits the proposal, checks the price and approves. The client gets a link and a PDF | Proposal studio (STUDIO-01), Send proposal (PROP-06) | 600 |
| 8 | App | Starts the follow-up sequence chosen for proposals. It stops when the client replies | "Done for you" (AUTO-07) | 0 |
| 9 | Client | Accepts on the proposal page | Public proposal page (PUB-01), Accept proposal (PUB-02) | 0 |
| 10 | App | Sends the contract, built from the approved contract template and the accepted proposal's terms, after the cancel window | "Scheduled" (AUTO-10) | 0 |
| 11 | Client | Signs | Signing page (SIGN-01) | 0 |
| 12 | User | Countersigns with one tap. No rule ever applies the user's signature | Sign for the workspace (CON-06) | 20 |
| 13 | App | The contract is now fully signed. Creates the project with its milestones. Sends the first invoice with the amounts from the signed contract. Turns on the workspace's reminder schedule for it | Project overview (PROJ-03), Invoice detail (INV-07) | 0 |
| 14 | Client | Pays the deposit to the user's own account and taps "I have sent the payment" | Public invoice page (INV-11), "I have sent the payment" form (INV-12) | 0 |
| 15 | User | Checks the bank and records the deposit. Tapish cannot see the user's bank, so recording is by hand at every level | Payment notice from the client (PAY-06), Record payment (PAY-02) | 20 |
| 16 | App | Sends reminders for the balance on the schedule. They pause while a payment notice from the client waits. They stop when the invoice is paid in full, when the client replies or objects, or when the user pauses Autopilot | Invoice detail (INV-07), Autopilot switch (SET-16) | 0 |
| 17 | User | Records the last payment | Record payment (PAY-02) | 20 |
| 18 | App | Sends the receipt and thank-you from the approved template | Receipt and thank-you (PAY-08) | 0 |
| | | **Total of the user's time: 15 + 30 + 600 + 20 + 20 + 20** | | **705 (11 minutes 45 seconds)** |

What the two levels cost the user, for the same lead:

| | Assisted (journey 10c) | Autopilot (Part 2) |
|---|---|---|
| The user's hands-on time | 950 seconds | 705 seconds |
| Of which the proposal | 600 | 600 |
| Steps that wait for the user to open the app | 8: the proposal, the start of follow-ups, the contract, the countersignature, the project check, the invoice and two payments to record | 4: the proposal, the countersignature and two payments to record |

The saving in hands-on time is small: 950 - 705 = 245 seconds, about 4 minutes. What
changes is the waiting. The acknowledgement, the start of follow-ups, the contract and the
first invoice no longer wait for the user to open the app. Reminders on an invoice do not
wait at either level once they are switched on. Whether clients decide faster because of
that has not been measured.

**The first time is slower.** The first time each rule would send, the message is held in
Approvals as "First automatic send", so the user sees a real example before the rule runs
alone. This journey uses six such rules: the acknowledgement, the follow-up sequence, the
contract, the first invoice, the reminder schedule and the receipt. At 30 seconds each that
is 6 x 30 = 180 seconds, once.

**Where it can go wrong, and what the product does**

| Where | What could go wrong | What the product does |
|---|---|---|
| Part 2, step 3 | The acknowledgement reaches someone it should not, or says something wrong. A wrong message in front of a client is a known fear ([B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client)) | It goes only to the person who wrote in. It is the user's approved wording with fields from the user's own records. The first send is reviewed. Every send waits in "Scheduled" (AUTO-10), where "Stop" cancels it |
| Part 2, step 3 | Junk comes through the form and gets an answer | Daily and per-recipient limits. If bounces or complaints pass a safe level, the app pauses sending and says why (PRD section 6) |
| Part 2, steps 3 and 16 | A message arrives at night, or after the client already answered | Quiet hours in the client's time zone when known. A reply stops everything queued for that person |
| Part 1, steps 3 and 8 | Drafts nobody asked for pile up ([B3](#b3-ai-pushed-at-me-and-ai-powered-as-the-headline)) | The user sets the score line and the daily cap. The Manual level prepares nothing. Drafts written by AI are never approved in bulk: each one is opened and read by itself |
| Part 2, step 10 | The contract goes out with a mistake carried over from the proposal | It uses the accepted proposal's terms and the approved template. It waits in the cancel window. Nothing is fully signed without the user's own tap at step 12 |
| Part 2, step 13 | The invoice is wrong, and it has been sent | A sent email cannot be unsent, and the log says so. The user can void the invoice (INV-09) or issue a credit note (INV-10) |
| Part 2, step 16 | The client paid, the user did not record it, and the client did not use the form. Reminders keep going | This is the weak point of "reminders until paid": Tapish cannot see the user's bank. The invoice page keeps the "I have sent the payment" button in front of the client, and Today shows overdue invoices so that the user checks |
| Any step | The user no longer knows what the app is doing ([B6](#b6-losing-control-handing-over-access-and-automation-that-must-be-watched)) | Every automatic action is in "Done for you" with what was done, which rule did it and why, and with Undo where it is possible. One switch pauses all automatic sending (Autopilot switch, SET-16) |
| Any step | The client came from a marketplace | Every rule that would email, invoice or open a portal skips that client and puts the step in Approvals with a warning (decision 40). See journey 10f |
| Before any of it | The word "Autopilot" makes the user expect automatic bidding ([A3](#a3-automatic-bidding)) | The setup screen (ONB-07) always shows what Tapish never does at any level, and the first line is about marketplaces |

Nobody in the research described a journey like this one. The safeguards are ours, and
none has been tested with a user
([section 6](#6-automation-what-people-want-done-for-them-and-what-they-fear)).

### 10f. A marketplace lead, submitted by hand

A job post on a marketplace. The app never submits, sends or fetches anything there, at any
level (decision 40). The user copies the text and submits it by hand.

| # | Step | Screen | Seconds |
|---|---|---|---|
| 1 | Sees a job in the marketplace's own app or site. Shares it into Tapish, or copies the text and pastes it | Share into Tapish (CAP-04) or Paste a lead (CAP-02) | 15 |
| 2 | First time only: reads the notice about that marketplace's rules and taps "I understand, save the lead" | Marketplace notice (CAP-05) | 20, once |
| 3 | Reads the score and its reasons. The lead carries the marketplace's tag | Lead detail (LEAD-02) with Score reasons (SCORE-01) | 30 |
| 4 | Decides. A weak lead is dismissed or snoozed here, and no credits are spent | Dismiss reason (LEAD-05) or Snooze (LEAD-04) | 5 |
| 5 | Opens the draft. For a Hot lead it is already waiting as "Text to paste on" the marketplace; otherwise the user asks for one. Checks the claims and edits the text | Approvals (APR-01), Proposal studio (STUDIO-01), Claims (STUDIO-03) | 300 |
| 6 | Taps "Copy and open the post". If a warning applies, "Before you copy" shows it first. The saved link opens in the phone's own browser. Tapish does not open or read the page | Copy and submit (STUDIO-09) | 10 |
| 7 | On the marketplace: pastes the text, sets the bid, pays the credits and submits. This step is outside Tapish | The marketplace | 90 |
| 8 | Back in Tapish, answers "Did you submit it?" with "Yes, I submitted it". The lead moves to "Proposal sent". No email is sent and no email follow-up starts | Submit by hand (LEAD-10) | 5 |
| 9 | On the follow-up day the app reminds the user, not the client. The user looks on the marketplace and marks what happened | Today (TODAY-01), Lead detail (LEAD-02) | 20 |
| 10 | The client hires on the marketplace. The user marks the lead won and enters the amount, so the reports count it. The contract, the invoice and the payment stay on the marketplace | Mark as won (PIPE-06) | 15 |
| | **Total, without the one-time notice: 15 + 30 + 5 + 300 + 10 + 90 + 5 + 20 + 15** | | **490 (8 minutes 10 seconds)** |

Of the 490 seconds, 90 are on the marketplace and 490 - 90 = 400 are in Tapish. The draft is
counted at 5 minutes, half the time of a full proposal, because a marketplace cover letter
is shorter (researcher's estimate).

**What stays closed.** For this lead Tapish offers no email, no contract, no invoice and no
client portal. They open only if the user records that the marketplace's rules allow direct
work with this client, and why (Direct work with a marketplace client, LEAD-08; decisions 16
and 34). Even then a person must send each step: the Marketplace check (PROP-12) and the
Marketplace client check (INV-14) come first, and no rule sends to that client by itself.

**What the app does by itself in this journey.** It reads and scores the lead, prepares the
draft, and reminds the user. Alert emails that the user forwards from a marketplace can be
captured by themselves once an Owner or Admin has allowed that sender and accepted the
notice (Email forwarding, CAP-08). Nothing else is automatic.

**Where people are most likely to give up, and what the product does**

| Where | Why | What the product does |
|---|---|---|
| Step 1 | Sharing every job by hand becomes a chore. Rival tools bring jobs in by themselves ([W7](#w7-leads-brought-to-me-fresh-alerts-and-automatic-bidding)) | Two taps from the share sheet. Forwarded alert emails for the users who get them. This is the weakest point of the product |
| Step 2 | The notice worries the user | It is honest: pasting a post is not expressly permitted by Upwork's terms ([H11](#h11-tools-that-put-my-account-at-risk)). It is shown once, and "Don't save" is one of the two buttons |
| Step 3 | The score misses what only the marketplace shows, such as the client's hiring history | Tapish sees only what was pasted. What it does not know is shown as "not stated" and counts as half (PRD principle 3; `docs/prd/02_leads_inbox_scoring.md`) |
| Steps 6 and 7 | The user leaves for the marketplace and does not come back | The "Did you submit it?" sheet appears when the user returns, for up to 24 hours. "Not yet" keeps the draft |
| Step 9 | The client replied on the marketplace and Tapish still shows silence | Tapish cannot see the marketplace. The follow-up is a reminder to the user, and the user marks the reply by hand |
| Step 10 | The user expected "lead to paid" and gets no contract or invoice | The lead screen carries a reminder that says why. The win still counts in the reports |
| Any step | The user chose the Autopilot level and expects the app to bid | It never does. The setup screen (ONB-07) and the Marketplace notice (CAP-05) both say so (decision 40) |

---

## 11. What we still do not know, and how to find out cheaply

Everything in this document comes from reading. Nothing comes from asking or measuring.
Four limits matter most:

- **No interviews.** No freelancer, agency owner or client was asked anything.
- **Reddit, G2 and Capterra could not be opened.** Every Reddit voice here is second-hand.
- **The review samples lean to unhappy users.** Low-star pages were read on purpose.
- **There is no evidence yet on whether users want to hand this work to an automatic
  system.** Section 6 sorts what reviews say for and against. Nobody was asked.

The list below is what that leaves open. None of the checks needs paid research. Where a
check would cost money or put something in public, it says so, because those are the
owner's decisions (`CLAUDE.md`, working rule 2).

### What we do not know

| # | We do not know | Why it matters | Cheapest way to find out |
|---|---|---|---|
| 1 | How much work, and how much sending, people will hand to an automatic system | A fully automated system is the owner's requirement and a headline feature (decisions 39 and 40). Nobody was asked. Four of the automatic sends have no evidence either way ([section 6](#what-this-means-for-autopilot)) | Interview questions 1 to 4, then the M12 measures |
| 2 | Whether anyone wants the lead side and the money side in one app | It is the whole idea. Each pain is documented on its own, never together | The design-partner test below, and interview question 5 |
| 3 | Whether people keep capturing leads by hand after the first weeks | Every later step depends on capture (M1) | Count leads captured per design partner each week. Watch people do it in interviews (question 6) |
| 4 | What freelancers will pay, and whether $15 works in every country | Decision 38 sets one price everywhere, and decision 47 calls it an assumption to test. The research has one income figure, for one country | The price test below |
| 5 | How a freelancer or a small agency outside the US, Canada, the UK and Europe really works: tools, a normal week, where leads come from | Personas B and C rest on estimates and a few reviews with a country flag | The interviews below |
| 6 | Who turns up: which countries, and solo or agency | Decision 37. The suite voices read are mostly Western, and the marketplace voices are mostly unhappy bidders | The waiting list below, which asks for the country |
| 7 | Whether Fiverr or Upwork is the main marketplace for our users | A lead inbox is worth less to someone whose buyers come to them (`docs/01_IDEAS.md`, section 4) | One question on the waiting list and in the interviews |
| 8 | Whether marketplaces act against people who paste job posts into their own tools | The whole capture method for marketplace leads rests on it (decision 16) | No cheap test exists. Ask every interviewee whether a marketplace has ever warned them about a tool (question 9). Read Fiverr's terms by hand in a normal browser; they could not be opened during research. Google Play's rule on apps that show content from other services was not checked either (`docs/05_INTEGRATIONS.md`) |
| 9 | Whether clients cope with the client pages, whether an invoice with no pay button loses payments, and how clients take a message that was sent automatically | M9, M6 and the Autopilot level. Only three or four client voices were read | Five clients of design partners open a sample proposal on their own phone while we watch: 5 x 15 minutes = 75 minutes |
| 10 | Whether an e-signature and our contract wording hold in the countries we sell to; what a tax invoice must show (decision 44); what the privacy rules say about tracking opens and about where data is kept (decision 42) | Contracts, invoices and "Viewed" tracking all ship to many countries | Read the official government pages for the first few countries where users sign up. That is free. A lawyer costs money, so that is the owner's decision |
| 11 | Whether Moxie, Bonsai, Plutio and Indy turn users away in any country, and whether they let an invoice show bank details instead of a pay button | Decision 37's reason, and how strong "works where you live" really is ([H10](#h10-built-for-the-us)) | Open each sign-up page and price page and try a non-US address. About an hour |
| 12 | What freelancers say on Reddit, G2 and Capterra | These could not be opened. Every Reddit voice here is second-hand | The owner reads them by hand in a normal browser. Reading only: r/Upwork bans the promotion of outside tools ([subreddit tracker](https://willitstay.com/r/upwork)) |
| 13 | How much support one founder can give to users in every time zone | "A way to reach a real person" is a Must (M11; decision 41) | Log every support message and the minutes it took, from the first design partner on |
| 14 | Whether people in every country can pay for a subscription | A paying user needs a card or a store account that works where they live. One report says Google Play has needed a bank card in Pakistan since 2022; the 2026 position is not confirmed ([The News](https://thenews.com.pk/print/1014814-dcb-crisis-google-changes-payment-mechanism-to-purchase-apps)). Not checked for any other country | Count checkouts that fail or are abandoned, by country, in the first 500 sign-ups |
| 15 | Whether users who work in English need client documents in another language | English only is the owner's requirement (decision 36). No community that writes in another language was reached | Count the requests in support messages and in the interviews |
| 16 | Whether offline use matters to anyone | It is in a Must (M7) with no user evidence | Count sessions that start offline |
| 17 | Whether anyone wants the things nobody mentioned: the rule builder, webhooks and API, Zapier and Make, passkeys | They are in the brief, so they get built | Build them last and count who uses them |

### Study 1: five to ten interviews, in several countries

Five to ten people prove nothing about a market. They can show which of our assumptions are
wrong. The first thing they should test is automation, because it is the owner's
requirement and the research has no direct evidence on it.

- **Who (proposal, not tested):** the three situations of
  [section 8](#8-three-personas). With ten people: 4 solo freelancers with direct clients,
  3 owners of agencies of 2 to 10 people, and 3 freelancers who get most of their work from
  a marketplace. 4 + 3 + 3 = 10. With five: 2 + 1 + 2 = 5.
- **Where:** at least three countries, and no more than half the people from one country.
  The owner's own contacts are the cheapest start. The owner is in Pakistan, so those
  contacts are likely to lean to one country. The other places are filled from the waiting
  list below.
- **Time:** 30 minutes each, by video call. 10 x 30 = 300 minutes, which is 5 hours of
  talking. 5 x 30 = 150 minutes, which is 2.5 hours. Writing up comes on top.
- **Cost:** none, unless people are paid for their time. That is the owner's decision.
- **How:** ask what the person did last time, not what they would do. Do not describe the
  product until the end. Ask to see the last proposal and the last invoice they sent, with
  private details covered.

**What to test first: automation.** Questions 1 to 4 come first in every interview.

| # | Question | What it tests |
|---|---|---|
| 1 | Think of the last enquiry you answered late, the last follow-up you forgot and the last invoice you had to chase. What happened each time? | Whether the chores Autopilot removes are real for this person ([A1](#a1-follow-ups-payment-reminders-and-billing-that-go-out-by-themselves)) |
| 2 | Does any tool send anything for you today without you pressing send: an auto-reply, a reminder, a follow-up? Has one ever gone wrong? | What they already hand over, and the fear of a message that goes wrong in front of a client ([B5](#b5-a-message-or-document-that-goes-wrong-in-front-of-a-client)) |
| 3 | Here are eight things an app could do. For each one, say "do it without asking me", "prepare it and ask me" or "never". The eight: dismiss weak leads; acknowledge a new enquiry; draft a reply; draft a proposal; send a follow-up I wrote; send the contract when a proposal is accepted; send the first invoice when the contract is signed; send payment reminders | The three levels, row by row (M12 and the Autopilot level). This is the question the research cannot answer; unknown 1 |
| 4 | What would make you switch all of it off? | The safeguards: the review of the first send, the cancel window, the log and the pause switch (decision 40; [B6](#b6-losing-control-handing-over-access-and-automation-that-must-be-watched)) |

**Then the rest of the product.**

| # | Question | What it tests |
|---|---|---|
| 5 | Where did your last five pieces of work come from? | Leads from many sources (M1, [W11](#w11-a-client-pipeline-i-own)); unknown 2 |
| 6 | Here is a job post. Please save it into an app on your phone. (Watch.) | Capture by hand (M1); unknown 3 |
| 7 | How did you send your last quote and your last invoice? How were you paid, and how long did it take? Has a client ever asked for a way to pay that you could not offer? | The money half (M5, M6) and "no pay button" (decision 13) |
| 8 | What do you pay each month for work tools today? Which did you cancel, and why? | Price (decisions 38 and 47); unknown 4 |
| 9 | Has a marketplace ever warned you about a tool you used? | Unknown 8 |
| 10 | The last time you applied and heard nothing, what did it cost you in money and time? | The score (M2, [H4](#h4-paying-to-apply-and-hearing-nothing)) |
| 11 | Show me how you kept track of the last lead you did not win | The pipeline (M4) |

In a 30-minute call, questions 1 to 4 take the first half. Questions 5 to 8 take the second.
Questions 9 to 11 are asked if time is left.

Four results would change the plan (proposal, not tested):

- If most people answer "never" or "ask me" to every sending row in question 3, the product
  is described by the Assisted level, and the Autopilot level stays where it is on the
  Should list.
- If most people answer "do it" for reminders and follow-ups and "ask me" for the
  acknowledgement, the contract and the invoice, those three rules ship switched off until
  the user turns each one on.
- If nobody can name a late reply, a forgotten follow-up or a chased invoice in question 1,
  the chores are not the pain we think they are.
- If fewer than a third of the people get work from more than one source, "leads from
  anywhere" is not this group's problem.

### Study 2: a waiting list

One page in English. It says what the product does in three lines and asks for an email
address and four answers:

1. Which country do you work from?
2. Where does most of your work come from: a marketplace, referrals, direct enquiries, or a
   mix?
3. Which would you use first: choosing leads, follow-ups, or proposals, contracts and
   invoices?
4. Would you let an app send payment reminders for you without asking each time: yes, only
   after I check each one, or no?

What it tells us: which countries respond (decision 37), whether the lead side or the money
side pulls harder, how many people have mixed sources, and a first rough count for and
against automatic sending. An optional fifth question, "What do you pay for work tools each
month today?", feeds the price test. The list is also where interviewees and design
partners outside the owner's own country come from.

Limits. A public page is publishing, so it needs the owner's approval first, and a domain
may cost money. No benchmark is given here for how many sign-ups to expect, because the
research has none. Record the source of every visitor from the first day.

### Study 3: a test of the price

Decision 38 sets one price in every country. Decision 47 calls Pro at $15 an assumption to
test. Four cheap checks:

1. **Ask what people pay now.** Interview question 8 and the optional waiting-list question.
   "What do you pay today?" gets truer answers than "What would you pay?".
2. **Count payers by country in the first 500 sign-ups.** Decision 9 already calls the
   prices assumptions to test on the first 500 sign-ups. Compare each country's share of
   active trial users with its share of paying accounts. If a group of countries brings many
   active users and almost no payers, that is the evidence to take the price question back
   to the owner. Until then decision 38 stands.
3. **Watch the Free plan.** It sends 3 documents a month in total. If freelancers in
   lower-income countries stay on Free and stay active, the product is useful to them and
   the price is the barrier. If they leave, price is not the first problem.
4. **Watch the cost side.** The AI allowances in each plan are provisional (decision 46).
   Measure what a paying workspace costs in AI against what it pays. Automatic drafting at
   the Assisted level makes full use of an allowance more likely.

For scale: Pro at $15 is $180 a year, or $144 on the yearly plan. The research has one
income figure, and it is for one country: an average near $5,000 a year for freelancers in
Pakistan ([Nukta](https://nukta.com/pakistan-freelancers-payment-hurdles-paypal); the
survey behind it was not opened). Against that figure the price is 180 / 5,000 = 3.6% of
income, or 144 / 5,000 = 2.9%. The research has no income figure for any other country.
The idea research put what an individual freelancer there would pay at $5 to $9 a month
(researcher's estimate, `docs/01_IDEAS.md`, section 4, idea 1). $15 is above that. It is an
estimate for one country, and it was not tested.

### The test that decides the direction

From `docs/01_IDEAS.md`, section 7: if fewer than 10 of the first 30 design partners still
use the pipeline every week after four weeks, the product narrows to pipeline, follow-ups
and invoices for direct clients. This costs time and no money. The 30 should come from
several countries and from all three situations in
[section 8](#8-three-personas) (proposal, not tested).

### What we chose not to guess

These are marked "not researched" in the sections above. They stay that way until someone
checks.

- How much sending anyone will hand to an automatic system.
- What a normal week looks like for any of the three personas.
- What freelancers in any country will pay for this product.
- How many leads a user will capture by hand, and for how long.
- Whether a contract signed in Tapish holds in any country.
- What a tax invoice must show in any country.
- Whether clients mind an invoice with no pay button.
- Whether clients decide faster when the contract and the invoice arrive without waiting for
  the user.
- How long any step in section 10 really takes.
