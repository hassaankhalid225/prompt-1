# Market: trends, size, competitors, pricing and the go or no-go decision

Date: 2026-12-24

Scope: the product is English only. It is sold to freelancers and small agencies in every country at one price. It does the routine work by itself inside fixed limits (decisions 36 to 47). The research behind this document was planned for an earlier plan that started in Pakistan. Section 2 says what that leaves unmeasured.

Product: Tapish, an app for freelancers and small agencies who work in English, in any country. It captures leads from every source the user connects, reads and scores them with reasons, prepares the proposal, runs the follow-ups, and prepares or sends the contract, the invoice and the payment reminders. The user chooses how much it does alone: Manual, Assisted or Autopilot (`docs/04_PRD.md` section 6).

This document follows `docs/DECISIONS.md` and cites decisions by number. It builds on `docs/01_IDEAS.md` and `docs/04_PRD.md`.

## 1. Summary and decision

**Decision: go, as a low-cost staged bet.** The evidence is thin: the research was planned for a launch in Pakistan and was not redone for an international one. We build in stages and narrow or stop the project if the numbers in section 11 are missed.

- **Who it is for.** Freelancers and agencies of 2 to 10 people, in any country, who work in English (decision 37). There is one price everywhere: Free, Pro at $15 a month or $144 a year, Team at $39 a month or $372 a year for up to 5 people (decision 38). The owner lives in Pakistan, so getting paid there is part of every money calculation.
- **Year-one money is small.** Plan on the conservative case: 500 sign-ups, about 6 paying accounts and about $82 of monthly subscription revenue at month 12. About $700 is collected in the year after payment fees, and the year ends about $240 to $530 short of its costs (section 9). That is just under the median business app in RevenueCat's data. The base case is about 29 paying accounts and about $426 a month. It is a good outcome, not the expected one.
- **The cost of trying is also small.** Fixed costs are about $435 to $675 in year one. Five or six Pro accounts cover the higher figure (section 8). The founder's time is the real cost and is not counted.
- **The marketplaces are not growing.** Upwork's and Fiverr's marketplaces are shrinking, and Upwork now gives proposal drafting away. That is why the product is a lead-to-paid pipeline for any source and not an Upwork tool (decisions 4 and 5).
- **The research was planned for a product sold first in Pakistan.** It has no count of English-working freelancers worldwide and no data on how to reach them, and nobody was interviewed. Where the international case has no data, this document says so.
- **The market size is a rough range.** The comparable tools that publish a number claim about 168,000 customers. We assume 250,000 to 500,000 people and small firms pay for such a tool. A small product that wins 1% to 5% of them would earn about $0.4 million to $4.2 million a year after three to five years. The lower end is better supported (section 4).
- **The gap is real but narrow.** We found no product that joins leads from any source to scoring, follow-up, contract and invoice, does the routine work by itself, and never acts on the user's marketplace account. Every single part of that exists in some other product (sections 5 and 6).
- **Automation is not new. The safe kind, across the whole path, is what we found nowhere.** Business suites already automate workflows and reminders. Upwork lead tools automate bidding, which Upwork's rules treat as a bot. Tapish automates the routine work and never does the three things in decision 40.
- **Three risks need attention before launch.** First, the AI cost is not measured. With heavy reasoning, a Pro or Team account that uses its whole allowance costs more than it pays, and the Free plan and the trial always cost money. Decision 46 sets the allowances only after measurement (section 8). Second, Paddle may not approve a seller from Pakistan, and automatic sending must be cleared with the payment provider in writing (section 7). Third, nothing in the research shows how many sign-ups a founder with no audience can bring in from abroad (section 10).

## 2. How to read this

**How the research was done.** All research was done on 2026-12-24 by web search and by opening pages. Nobody was interviewed. The raw output is in `docs/research/raw/` (decision 7). Each research file used here has a matching fact-check file, except the hosting file (`0f_research_hosting-ops.json`), which was not fact-checked. Where the fact-checker corrected a claim, this document uses the correction.

**Labels.** The first six are defined in `docs/01_IDEAS.md` section 2. The last three are added here.

- **(vendor claim)**: the number comes from the company itself, or from a company that sells a related product. Nobody independent has checked it.
- **(search-snippet only)**: the page could not be opened. The claim rests on the short text a search engine showed.
- **not confirmed**: we looked and found no reliable source, or sources disagree. Do not rely on it.
- **(modelled estimate)**: a third party's estimate of another company's revenue. It is not a reported figure.
- **(researcher's estimate)**: our own arithmetic on sourced numbers.
- **(proposal, not tested)**: our own suggested prices, thresholds and actions.
- **(assumption)**: an input we chose because no source exists. It is the weakest kind of researcher's estimate, so it gets its own label here. In step-by-step tables it is written "our assumption".
- **not researched**: the research does not cover it. We say so instead of guessing.
- **not documented**: a feature does not appear on the product's pricing or help pages. That is not proof the feature is missing.

**Limits of the evidence.**

- **The research was done for another plan.** It was planned for a product sold first in Pakistan. It sized marketplace freelancers and Pakistan. It did not count English-working freelancers worldwide, small agencies, or freelancers who work outside marketplaces, and it did not study how to reach users in other countries. Sections 4, 9 and 10 say where this leaves a hole.
- **Pages that could not be opened.** Reddit (login wall, so no thread was read). G2 and Capterra (blocked, so review counts are not printed here). Upwork's help centre and legal pages (blocked; some help articles were read through Upwork's public help-centre API). Fiverr's help centre. Payoneer's pages. FreshBooks' own pricing page. Useme's pricing page.
- **Terms that were not read.** Upwork's general Terms of Service and Fiverr's rules on taking work off the platform.
- **Voices that are missing.** No freelancer, agency owner or client was asked anything, in any country. No survey about paying for a tool like this one was found. Forum voices are missing because Reddit was closed. The surveys we cite come mostly from Germany and from the United States. The user reviews we cite were written about other products.
- **Benchmarks describe established products.** ChartMogul and the Lenny Rachitsky survey cover web business software. RevenueCat covers mostly consumer phone apps. None describes a first-year product from a solo founder with no audience. Our product sits between the two groups.
- **Company numbers are self-reported.** Customer counts and revenue figures from vendors are labelled (vendor claim).
- **Prices** are as read on 2026-12-24. Several pages showed holiday promotions. We use list prices and note the promotion. App ratings are from the US App Store and US Google Play.
- **Arithmetic is shown** for every derived number. Section 9 keeps fractions of a payer (for example 7.5) so that each step can be checked.

**Terms.**

- **Lead**: a possible job or client, such as a job post, an enquiry email or a referral.
- **Seat**: one person using the product.
- **Workspace**: one account in the product. It holds one person on Free and Pro and up to five on Team. A "paying account" is a paying workspace.
- **Allowance**: the number of AI proposal drafts, assistant messages and AI lead readings that a plan includes each month.
- **Manual, Assisted, Autopilot**: the three levels of automation a workspace can choose (section 5.3 and `docs/04_PRD.md` section 6). Assisted is the default: the app prepares each next step and waits for one tap.
- **Monthly recurring revenue**: what all active subscriptions pay in one month. A yearly plan counts as one twelfth of its price.
- **Annual run rate**: monthly recurring revenue times 12. It is a speed, not money in the bank.
- **Churn**: the share of paying accounts that cancel in a period.
- **Contribution**: price minus payment fee minus AI cost, for one paying account. **Margin** is the contribution as a share of the price.
- **Merchant of record**: a company (Paddle, Polar) that sells to the customer in its own name, handles sales tax and pays us the rest.

## 3. What is happening in the market

### 3.1 The marketplaces are shrinking

| Company and period | Measure | Value | Change from a year before |
|---|---|---|---|
| Upwork, July to September 2026 | Revenue | $185.6M | Down 8% |
| | Marketplace revenue | $159.3M | Down 9% |
| | Client spending through Upwork | $914.1M | Down 10.1% |
| | Active clients | 717,000 | Down 10% (from 794,000) |
| | Spending per active client | $5,418 | Up 8% |
| | Marketplace take rate (the share of client spending Upwork keeps) | 20.0% | Up from 18.9% |
| Fiverr, July to September 2026 | Revenue | $90.9M | Down 15.8% |
| | Marketplace revenue | $55.4M | Down 24.7% |
| | Buyers active in the last year | 2.4M | Down 25.8% (from about 3.3M) |
| | Spending per buyer | $373 | Up 12.9% |
| Freelancer.com, January to June 2026 | Marketplace volume | A$42.4M | Down 20.3% (11.7% in constant currency) |
| | Revenue | A$14.9M | Down 23.2% (15.0% in constant currency) |

Sources: [Upwork third-quarter 2026 results](https://investors.upwork.com/news-releases/news-release-details/upwork-reports-third-quarter-2026-financial-results), [Upwork quarterly filing](https://www.sec.gov/Archives/edgar/data/0001627475/000162747526000055/upwk-20260930.htm), [Staffing Industry Analysts on Fiverr's third quarter of 2026](https://www.staffingindustry.com/news/global-daily-news/fiverr-q3-revenue-falls-158-amid-downturn-in-marketplace-segment), [Freelancer.com half-year results](https://announcements.asx.com.au/asxpdf/20260728/pdf/0723ml7wxlkc9l.pdf).

More facts from the same period:

- Upwork expects $742M to $750M of revenue for 2026. Revenue in 2025 was $787.8M ([2025 results](https://investors.upwork.com/news-releases/news-release-details/upwork-reports-fourth-quarter-and-full-year-2025-financial)). That is 5% to 6% lower: 742 ÷ 787.8 = 0.942 and 750 ÷ 787.8 = 0.952.
- Upwork's guidance for October to December 2026 is $169M to $177M, about 11% to 15% down. It is also buying WorkMotion, a company that employs staff on behalf of other companies, for $129.7M. Management is moving toward large companies while the marketplace shrinks ([Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/upwork-q3-revenue-falls-80-acquires-eor-provider-workmotion)).
- Upwork's filing names the causes: difficulty winning and keeping clients, AI affecting some categories of work, search-engine changes and the wider economy ([quarterly filing](https://www.sec.gov/Archives/edgar/data/0001627475/000162747526000055/upwk-20260930.htm)).
- Upwork announced a cut of about 24% of its workforce in May 2026. In November 2026 it widened the plan to about 37% of its total workforce ([filing of 2026-11-12](https://www.sec.gov/Archives/edgar/data/1627475/000162747526000058/0001627475-26-000058.txt)).
- Fiverr expects $374M to $380M for 2026 against $430.9M in 2025 ([Fiverr 2025 results](https://investors.fiverr.com/node/9891/html)). That is 12% to 13% lower: 374 ÷ 430.9 = 0.868 and 380 ÷ 430.9 = 0.882. Its guidance for October to December is 20% to 25% down. Its management warned that AI-driven search will cut marketplace traffic through 2027 ([Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/fiverr-q3-revenue-falls-158-amid-downturn-in-marketplace-segment)).
- Freelancers pay more to compete. One Connect, Upwork's bidding token, costs $0.15 ([Upwork help](https://support.upwork.com/hc/en-us/articles/211062898-About-Connects-costs-uses-balances-and-expiration)). A tool vendor's data on 133,872 agency proposals shows a typical proposal costing 12 Connects and a mean reply rate of 7.45% (vendor claim, [GigRadar report](https://gigradar.io/blog/upwork-market-report-2026)). So one proposal costs about 12 × $0.15 = $1.80, and one client reply costs about $1.80 ÷ 0.0745 = $24 of Connects (researcher's estimate).
- Upwork's income from Connects grew 18% and from its paid freelancer membership 24% in the third quarter of 2025 ([Upwork third-quarter 2025 results](https://investors.upwork.com/news-releases/news-release-details/upwork-reports-third-quarter-2025-financial-results)). The membership grew 25% a year later ([earnings call transcript](https://www.fool.com/earnings/call-transcripts/2026/11/02/upwork-upwk-q3-2026-earnings-call-transcript/)). Upwork gives no dollar figure for either.

**What it means for us.**

- Marketplace work is not growing: there are fewer clients and less total spending. Upwork and Fiverr do not publish how many freelancers they have. We must not plan on marketplace growth.
- Each proposal costs money and most get no reply. Choosing which leads to pursue has clear value. This supports leading our marketing with "choose the right leads" (decision 22).
- Clients are fewer but each spends more. Keeping a client and following up well matters more than before. This supports the pipeline and follow-up side.
- A freelancer who depends on one shrinking marketplace needs other sources. This supports taking leads from any source (decision 4).

### 3.2 Upwork gives proposal drafting away

- Upwork launched its own connector for AI tools on 2026-08-10. It is free for every client and freelancer. It works with Claude, ChatGPT and Cursor. The AI tool can find and flag jobs that fit and draft a proposal. The user must confirm before anything is submitted ([Upwork announcement](https://investors.upwork.com/news-releases/news-release-details/upwork-talent-now-everywhere-ai-works), [Upwork help](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP)).
- Upwork's own assistant, Uma, drafts proposals. Free members get about 10 Uma messages a week. Paying members get full access ([Upwork help](https://support.upwork.com/hc/en-us/articles/22983791592595-How-to-use-Uma-Upwork-s-Mindful-AI-as-a-freelancer)).
- The connector has limits. Upwork's rate-limit page tells users not to build automations that check for changes every few minutes ([Upwork help](https://support.upwork.com/hc/en-us/articles/56577997707923-Rate-limits-for-Upwork-MCP)). As the fact-checkers read Upwork's API and connector terms, they bar continuous monitoring and scoring by criteria that an AI agent chooses ([terms, copy generated 2026-08-13](https://upwork.pactsafe.io/versions/6a7de807acdc47dbc84c4892.pdf)). The same terms bar using Upwork content to contact or deal with Upwork users outside Upwork, and bar tools whose effect is to help users avoid Upwork's fees. They bind anyone who uses Upwork's API or connector. A newer version of those terms may exist and was not read.

**What it means for us.**

- Proposal drafting cannot be the reason to pay. For an Upwork-only freelancer, free drafting is one click away. This is why AI is never our headline (decision 22).
- We do not use this connector and we do not point users to it (decisions 5 and 33).
- The free connector is a substitute for drafting more than for scoring. Our score is a set of rules whose weights the user sets (decision 20). That part stays useful.

### 3.3 Upwork-only tools depend on access that Upwork restricts

- Upwork ended its job feeds (RSS) after 2024-08-20 ([Upwork help](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation)).
- Upwork's policy counts scripts, browser extensions and third-party services that send requests or collect data automatically as bots. It allows no exceptions. The penalty is a restricted or permanently blocked account ([Upwork help, updated 2026-11-02](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)).
- An Upwork API key needs $25,000 of lifetime earnings or spending and a 90% Job Success score. It is for "personal and internal use only" ([Upwork help, updated 2026-10-28](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork)). An older article allows commercial use for selected partners with written permission ([Upwork help](https://support.upwork.com/hc/en-us/articles/17995890765459--Commercial-API-use)). No tool vendor we read shows proof of that permission.
- Instant job alerts need the paid Upwork membership ([Upwork help](https://support.upwork.com/hc/en-us/articles/36001273797907-How-to-get-instant-job-alerts)).
- The category is fragile. PouncerAI's domain is for sale ([pouncer.ai](https://pouncer.ai/)). Proposal Genie's domain has expired ([proposalgenie.ai](https://proposalgenie.ai/)). Workclass and Freelance Feed, two alert sites, now redirect or are for sale ([workclass.co](https://workclass.co/)). Upwex went from three plans to one during 2026 ([UpHunt comparison](https://uphunt.io/blog/best-upwork-tools-2026), [Upwex pricing](https://upwex.io/pricing)).
- One user reports an account restriction after using a search extension ([Hacker News post](https://news.ycombinator.com/item?id=45931298)). This is a single self-report.

**What it means for us.**

- We never use an extension, the Upwork API or server-side fetching (decision 5). That keeps the user's marketplace account safe. It is a selling point that Upwork-only tools cannot match.
- The price of that safety is speed. Tools that scan Upwork say they check every minute (vendor claim, [SnipeWork pricing](https://snipework.com/pricing)). Paste, share and forward are slower. We accept this weak point (`docs/01_IDEAS.md` section 7).
- Forwarding Upwork alert emails into Tapish works only for users who get those emails. Instant alerts need the paid membership, and Upwork's job digest emails go to holders of its Rising Talent or Top Rated badges ([Upwork help](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation)). Whether free members get saved-search alerts by email is not confirmed. Others must paste or share.
- Autopilot does not change this. At every level the app never submits, sends or fetches anything on a marketplace (decision 40). Our automation runs on the user's own records and on email the user sends through the app.

### 3.4 Business suites raised prices and serve few countries

- HoneyBook raised prices from 2025-02-04. On annual plans the rise was 81% for Starter, 53% for Essentials and 65% for Premium ([price tracker](https://pricingsaas.com/companies/honeybook)). It serves only the US, Canada, the UK and Australia ([HoneyBook pricing](https://www.honeybook.com/pricing)). It cut about 14% of its staff in October 2026 ([Calcalist](https://www.calcalistech.com/ctechnews/article/syg9pbhizx)).
- Bonsai's invoices, proposals and contracts start on its second plan: $25 a month per user, or $19 on annual billing ([Bonsai pricing](https://www.hellobonsai.com/pricing)). Its own payment service works in four countries. Elsewhere it uses Stripe, except in India. PayPal is also offered ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports)).
- Stripe lists 51 countries and regions ([Stripe](https://stripe.com/global)). A suite whose payments run only on Stripe cannot pay out to a freelancer registered anywhere else. Pakistan, the owner's country, is one example: it is not on the list, and whether PayPal works for a seller there is not confirmed.
- Wave, the free invoicing tool, is open only to businesses in the US and Canada (search-snippet only, [Wave support](https://support.waveapps.com/hc/en-us/articles/27277914806804-Changes-for-Wave-users-outside-the-United-States-and-Canada)). Its [pricing page](https://www.waveapps.com/pricing) shows prices in US and Canadian dollars only.
- Cheap plans cap the number of clients: Plutio's $19 plan allows 9 active clients ([Plutio pricing](https://www.plutio.com/pricing)).
- Fiverr closed its own freelancer suite, Fiverr Workspace, on 2026-03-01 (reported by a competitor, [Plutio blog](https://www.plutio.com/blog/and-co-shutting-down-migration-guide); Fiverr's own page is search-snippet only).

**What it means for us.**

- There is room for a product that works the same in every country. The largest suite sells in four countries, and built-in payments stop where Stripe stops. This is one reason for the international target (decision 37).
- The room is smaller than it looks. Dubsado is sold worldwide, Moxie costs $12, and Zoho Invoice is free. What a freelancer outside Stripe's countries cannot get from the suites is built-in card payment. We will not offer card payment either (decision 13). Our answer is an invoice that carries the user's own bank, Payoneer, Wise or payment-link details.
- In the United States, Canada, the United Kingdom and Australia the suites are ahead of us on payment: their users collect card payments inside the product. The United States alone has millions of independent professionals (section 4.3). So part of our target, possibly a large part, lives where the suites are strongest. The research has no count of it.
- Nobody checked which suites let a user put Payoneer or bank details on an invoice. This is not researched.

### 3.5 What the earlier research measured in Pakistan, the owner's country

The research was planned for a launch in Pakistan, so it measured freelance earnings there. Pakistan is where the owner lives. It is not the target market (decision 37). These figures are kept as a record of that research. No number in sections 4, 8 or 9 depends on them.

- Freelancers in Pakistan earned a record $1.76 billion in the year to June 2026, up 78% from $984 million ([Arab News](https://www.arabnews.pk/node/2651521/pakistan), [The News](https://www.thenews.pk/print/1427151-freelancers-earn-record-1-76bn-in-fy26)). Check: 1.76 ÷ 0.984 = 1.79, so the rounded figures give 79%. Both sources report 78%.
- The IT part was $1.16 billion, up 49.4% from $779.4 million ([TechJuice](https://techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion)). The rest is non-IT work: $592 million, as reported by The News. A year before it was $984 million − $779.4 million = about $205 million (researcher's estimate). That is a rise of about 188%, the fact-checker's figure (592 ÷ 205 = 2.89). The article does not explain the jump. The fact-checker thinks it may partly reflect how payments are labelled or reported, and not new work; that is an inference, not a sourced fact. The jump needs explaining before anyone relies on the total.
- October 2026 was a record month at $210 million, up 53% (search-snippet only, [Radio Pakistan](https://radio.gov.pk/18-11-2026/freelancers-earned-record-210m-in-exports-last-month-khurram)).
- Registrations with the Pakistan Software Export Board reached 35,300 in October 2026, against 19,699 a year before ([TechJuice](https://techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion)).
- The often-quoted "2.5 to 3 million freelancers" has no stated method. It is not confirmed and we do not use it.
- A LUMS study of more than 16,000 Pakistani profiles on Upwork and Freelancer.com found listed hourly rates of about $19 for men and $16 for women, and median total earnings in Karachi of about $1,700 ([LUMS](https://mhrc.lums.edu.pk/skills-cities-and-gender-what-affects-freelance-earnings-pakistan)). These are listed rates and lifetime totals, not yearly income.

**What it means for us.**

- These figures describe one country. Growth in earnings there says nothing about demand in other countries, and it is not a sales plan.
- A freelancer in Pakistan can sign up like anyone else, at the same price. We do not count on it. Typical earnings in the one study we have look low, and no source measures whether these freelancers pay for tools.

### 3.6 The problems are common, but the surveys cover two countries

- In a survey of 5,412 freelancers, 62% named winning clients as their biggest challenge. 83% of the respondents are in Germany, and most are IT and consulting contractors ([summary of the freelancermap study](https://freelancing.eu/news/freelancer-study-2026-report/)).
- In a US survey of 2,250 workers, 33.1% named possible clients who stop replying as a problem in finding freelance work, and 25.8% named getting paid on time. Freelancers find work through LinkedIn-type sites (51.5%), word of mouth (49.7%), job boards (47.4%) and marketplaces (21.5%) ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)). These are the figures in the page's charts. Its text gives 49.5% for word of mouth and 26.3% for getting paid on time.
- 85% of freelancers have invoices paid late at least some of the time. The sample size is not stated (vendor claim, [Remote](https://remote.com/blog/contractor-management/reversing-late-payment-culture)).

**What it means for us.** Finding work, chasing replies and chasing payment are repeated problems. In the US survey only about one freelancer in five named marketplaces as a way of finding work. That supports taking leads from any source. Germany and the United States are inside the international target, but they are two countries. Whether the same holds for English-working freelancers elsewhere is not researched.

### 3.7 Automation is already common, in two very different kinds

- **Business suites automate the work after a lead exists.** HoneyBook, Dubsado, Moxie, Plutio, Bloom and Agiled all sell workflow automation, most of them on their higher plans (section 5.3). Their reviewers praise it. Several HoneyBook reviewers and three Dubsado reviewers describe automatic follow-ups, reminders and workflows as saving time. One says 10 to 12 hours a week, which is self-reported. One HoneyBook reviewer finds it weak for following up on enquiries ([Trustpilot, HoneyBook](https://www.trustpilot.com/review/honeybook.com?page=6); notes in `docs/research/raw/0bc_research_voice-suites.json`).
- **Upwork lead tools automate the work before a job is won.** They scan for jobs, send alerts and submit proposals. A paying group, mostly agencies, praises automatic bidding because it saves one to two hours a day (reviews of [Vollna](https://www.trustpilot.com/review/vollna.com) and [GigRadar](https://www.trustpilot.com/review/gigradar.io?page=2); notes in `docs/research/raw/0bc_research_voice-leads.json`). Upwork's policy treats this kind of automation as a bot (section 3.3).
- **AI helpers are spreading inside the suites.** During 2026, Dubsado, Bonsai, Clientjoy, Assembly, Refrens, Zoho Bigin and SuiteDash shipped connectors that let an AI tool work with the user's data (`docs/research/raw/0bc_research_competitors-suites.json`). Agiled sells "AI workers" that do single jobs, such as chasing an overdue invoice, and ask for approval before they act ([Agiled pricing](https://agiled.app/pricing)).
- **People accept AI as a helper more than as a pilot.** In the forum posts the researcher read, freelancers let AI write a draft and then edit it by hand. Clients complain about floods of near-identical AI proposals. One client says, in the researcher's paraphrase, that the answer is less noise and not more automation ([Hacker News thread](https://news.ycombinator.com/item?id=49856000)). The researcher's summary is that AI is accepted as a drafting aid and not as an autopilot. This rests on a handful of posts, not on a survey.

**What it means for us.**

- Automation by itself is not a reason to choose us. The suites already have it.
- The two kinds must be kept apart in everything we say. Our automation runs on the user's own pipeline, documents and email. It never bids and never reads a marketplace (decision 40).
- The evidence supports automatic follow-ups and reminders most strongly. It does not support sending AI-written text that the user has not read. Decision 40 forbids that at every level.
- The name "Autopilot" may worry users who have seen automatic bidding go wrong. Whether the name helps or hurts is not tested (section 12, question 14).

## 4. Market size, built from the bottom up

**Result: we assume that about 250,000 to 500,000 people and small firms already pay for a tool of this kind (vendor claims plus our own assumption). A small product that wins 1% to 5% of them would earn about $0.4 million to $4.2 million a year after three to five years (researcher's estimate). The lower end is better supported.** This is a ceiling for a product of our kind at our prices. It is not a forecast for Tapish.

The target is freelancers and agencies of 2 to 10 people, in any country, who work in English and already pay for tools (decision 37). The research has no count of that group. So we count from the other side: the customers that comparable tools say they have.

### 4.1 The count, step by step

| Step | Input | Value | Source or "our assumption" | Result |
|---|---|---|---|---|
| 1 | Customers that business suites report | HoneyBook 100,000+ businesses. Dubsado about 30,000 paying customers. Plutio 17,800+ businesses. Bonsai over 5,000 agencies and consultancies. Kosmo 4,500+ business owners. Indy 2,000+ paying customers | (vendor claim) for each: [HoneyBook](https://www.honeybook.com/pricing), [Dubsado](https://www.dubsado.com/llm-info), [Plutio](https://www.plutio.com/), [Bonsai](https://www.hellobonsai.com/pricing), [Kosmo](https://www.joinkosmo.com/). Indy's figure is self-reported, undated and (search-snippet only) from [Gust](https://gust.com/companies/sebastian-s-startup-152/financials) | 159,300 |
| 2 | Customers that lead tools report | GigRadar 2,679 subscriptions. Vollna 4,500+. GigUp 1,100. Lancer 400+. GetMany 300+ agencies | (vendor claim) for each: [GigRadar](https://gigradar.io/pricing), [Vollna](https://www.vollna.com/pricing), [GigUp](https://giguphq.com/), [Lancer](https://lancer.app/), [GetMany](https://getmany.com/pricing) | 8,979 |
| 3 | Documented customers of comparable tools | Step 1 plus step 2 | Arithmetic | 168,279, about 168,000 |
| 4 | Customers of the tools that publish no number: Moxie, Bloom, Harlow, Paymo, Zoho, FreshBooks, Clientjoy, 17hats, SuiteDash, Upwex, UpHunt, SnipeWork, Workup and others | Between half as many and twice as many as step 3 | Our assumption. No source exists | 168,000 × 1.5 = 252,000 to 168,000 × 3 = 504,000. We use 250,000 to 500,000 |
| 5 | Share of them who work in English | 100% | Our assumption. Every product counted is sold in English. Some of their customers also work in other languages, so this is an upper bound | 250,000 to 500,000 |
| 6 | Average Pro price per account per year | 65% pay monthly and 35% pay yearly | The 35% is loose: 34% of phone-app subscriptions of all kinds are yearly ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)) | 65% × ($15 × 12) + 35% × $144 = $117.00 + $50.40 = $167.40 |
| 7 | Money if every one of them paid our Pro price | Step 5 × step 6 | Arithmetic. It shows the scale only. Nobody should plan on it | 250,000 × $167.40 = $41.9 million to 500,000 × $167.40 = $83.7 million a year |
| 8 | Share that one small product can win in three to five years | 1% to 5% | Our assumption, checked against step 9 | 250,000 × 1% = 2,500 to 500,000 × 5% = 25,000 paying accounts |
| 9 | Check: what small suites report after years on sale | Indy 2,000+. Kosmo 4,500+, founded 2021. Bonsai over 5,000. Plutio 17,800+, established 2017 | (vendor claim), same sources as step 1 | 2,000 ÷ 500,000 = 0.4% to 17,800 ÷ 250,000 = 7.1% of the pool |
| 10 | Long-run ceiling for a product of our kind | Step 8 × step 6 | (researcher's estimate) | 2,500 × $167.40 = $0.42 million to 25,000 × $167.40 = $4.19 million a year |

**Warnings about the inputs.**

- **Vendor numbers are not all paying customers.** Kosmo has a free plan. The fact-checker notes that Vollna's "trusted by" is not the same as paying, and that its 33,241 proposals in 30 days suggest only a few hundred heavy accounts. GigRadar's 2,679 is a sample quoted in its own page and sits below its claim of "3,000+ agencies".
- **One person may be counted twice.** A freelancer who pays for a lead tool and a suite appears in both.
- **HoneyBook is 59% of the documented count** (100,000 ÷ 168,279). It sells in four countries. Its lead finder names wedding and event marketplaces and no freelance marketplace (section 5.1), so many of its customers may be event and creative businesses, for whom scoring job posts matters less. That is our inference, not a sourced fact. Without HoneyBook the documented count is 68,279.
- **These customers pay much more than $15 elsewhere.** HoneyBook told a journalist it had $140 million of yearly recurring revenue ([TechCrunch, 2025-03-27](https://techcrunch.com/2025/03/27/why-honeybooks-140m-in-arr-may-finally-justify-its-2-4b-zirp-era-valuation), vendor claim; a third party puts it at $121 million for 2023 and $135 million for 2024, (modelled estimate), [Sacra](https://sacra.com/c/honeybook/)). $140 million ÷ 100,000 customers = about $1,400 a customer a year (researcher's estimate). HoneyBook's plans cost $36 to $129 a month and it also handles its customers' card payments. We do neither, so this figure is not a guide to our revenue.

### 4.2 The range, and what moves it most

- **The range is about $0.4 million to $4.2 million a year** (step 10).
- **The result is most sensitive to step 8, the share that one small product can win.** Going from 1% to 5% multiplies the result by five. Step 4, the guess about tools that publish no number, moves it by two. Step 1 leans on one vendor's claim.
- **Why the lower end is better supported.** Indy, Kosmo and Bonsai are closer to our size and price than Plutio or HoneyBook, and they report 2,000 to 5,000 customers. At our average price that is 2,000 × $167.40 = $335,000 to 5,000 × $167.40 = $837,000 a year. Plutio's 17,800 customers, reached after nine years, would be 17,800 × $167.40 = $2.98 million.
- **Agencies alone.** Bonsai (over 5,000 agencies and consultancies), GigRadar (2,679), Lancer (400+) and GetMany (300+) together claim about 8,400 agency customers (vendor claims). The average Team price per year is 65% × ($39 × 12) + 35% × $372 = $304.20 + $130.20 = $434.40. At 1% to 5% that is 84 to 420 Team accounts, and 84 × $434.40 = $36,000 to 420 × $434.40 = $182,000 a year (researcher's estimate). No source counts agencies of 2 to 10 people. Clutch, a directory, lists roughly 350,000 to 400,000 self-listed service providers of all kinds and sizes ([Clutch](https://clutch.co/press-releases/fall-global-2026)); the fact-checker could not verify the figure.

### 4.3 Wider pools, for scale only

These groups are far larger than the number who pay for a tool. None of them is our market.

| Pool | Size | Source and label | Why it is not our market |
|---|---|---|---|
| Freelancers who earn on Upwork | About 570,000 | Upwork last gave a count for the year to June 2018: about 375,000 freelancers worked with 475,000 clients ([Upwork S-1](https://www.sec.gov/Archives/edgar/data/0001627475/000119312518267594/d575528ds1.htm)). 375,000 ÷ 475,000 = 0.79 freelancers per client. 0.79 × 717,000 clients today = 566,000. (researcher's estimate) on an (assumption) that the 2018 ratio still holds. The fact-checker says it has very likely moved, because spending per client rose from about $3,300 to $5,418 | One marketplace. Most of them pay for no tool |
| Payoneer customers who move more than $500 a month | 548,000 in July to September 2025, down 2% from 557,000 | [Payoneer results](https://investor.payoneer.com/news-releases/news-release-details/payoneer-reports-third-quarter-2025-financial-results). More than a year old | Includes online sellers and small businesses, not only freelancers |
| One-person firms in professional, scientific and technical services in the United States | 4,013,209, with average receipts of $57,160 (2022 data) | [US Census Bureau](https://www.census.gov/library/stories/2025/05/smallest-businesses.html) | One country and every profession |
| Independent workers in the United States | 72.9 million in 2025, of whom 27.6 million full-time and 5.6 million earning over $100,000 | A survey of 6,474 adults by MBO Partners ([Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/number-of-independent-workers-rises-again-mbo-partners)) | A survey estimate that covers every kind of independent work |
| Skilled knowledge workers in the United States who freelance | 28%, described as over 20 million people (2025) | (search-snippet only). Upwork's own survey ([Upwork](https://investors.upwork.com/news-releases/news-release-details/upwork-study-finds-1-4-us-skilled-knowledge-workers-now-work)) | A vendor's survey of one country |
| Online gig workers worldwide | 154 million to 435 million (2023) | World Bank ([Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/world-bank-estimates-there-are-435-million-online-gig-workers-globally)) | Every kind of online gig work in every language |

A weak floor for the first row: Upwork's chief executive spoke of "350,000 AI experts" who worked with clients in the last year ([earnings call transcript](https://www.fool.com/earnings/call-transcripts/2026/02/09/upwork-upwk-q4-2025-earnings-call-transcript)). It is a spoken remark with no definition.

### 4.4 Figures we do not use

The fact-checkers found these unsupported. They are left out on purpose.

- "Connects and memberships earn Upwork about $115 million a year." Upwork publishes no such figure.
- "Fiverr has 380,000 sellers." The cited page has no seller count.
- "38% of skilled workers freelance" from a 2026 Upwork study. The cited page does not support it.
- Registered-user totals: Freelancer.com's "more than 90 million registered users" ([half-year results](https://announcements.asx.com.au/asxpdf/20260728/pdf/0723ml7wxlkc9l.pdf)), "18 million Upwork freelancers", and "2.5 to 3 million Pakistani freelancers". A registered account is not an active user. These are not usable as market size.
- The share of freelancers who work "through an agency model" from an Upwork survey. Its groups overlap and add to more than 100%, so it cannot size agencies.

### 4.5 What the research does not measure

- **How many freelancers and small agencies work in English, worldwide.** No count exists in the research.
- **How many freelancers find work only outside marketplaces.** The US survey in section 3.6 suggests most freelancers find work elsewhere. The research sized marketplace freelancers only. This group is the one the narrowed product in section 11.4 would serve.
- **How many freelancers work in India, Bangladesh, the Philippines, Nigeria or Egypt.** No reliable count was found. India's 12 million "gig workers" are mostly drivers and delivery riders ([Xflow](https://www.xflowpay.com/blog/gig-economy-india-statistics)). Bangladesh's figures date from 2017 (search-snippet only, [The Daily Star](https://www.thedailystar.net/node/3543351)).
- **How many sellers Fiverr and Freelancer.com have.** Neither company publishes a count of active sellers.
- **What share of freelancers pays for any business tool, and what they would pay for this one.** We found no survey, no review and no pricing test. The $15 price and the conversion rates in section 9 are untested. The design-partner test in section 11.3 is the first real evidence we will get.

## 5. Competitors

Prices are as read on 2026-12-24, in US dollars, for monthly billing unless stated. "Not documented" means the feature is not on the pricing or help pages we read. App ratings are from the US App Store and US Google Play, read on 2026-12-24 and re-checked by the fact-checker. Full notes for every product, with a link to each store listing, are in `docs/research/raw/0bc_research_competitors-suites.json` and `docs/research/raw/0bc_research_competitors-leadtools.json`.

### 5.1 Group one: business suites

These products start after the lead exists. They handle proposals, contracts, invoices and payment.

| Product | What it does | Price as read | Countries or limits | Phone app | Where it is strong | Where it is weak for our user |
|---|---|---|---|---|---|---|
| [HoneyBook](https://www.honeybook.com/pricing) | Lead forms, pipeline, proposals, contracts, invoices with built-in payments, scheduler, automations, AI helpers | $36, $59, $129. A promotion of 15% to 35% off annual plans was showing and is not used here | US, Canada, UK and Australia only | iOS 4.77 from 16,451 ratings. Android 4.4 | The most mature product. Built-in payments. Finds leads in the user's Gmail | Sold in four countries only. Its [Gmail lead finder](https://help.honeybook.com/en/articles/10412831-use-gmail-suggestions-to-import-leads-and-projects) names wedding and event marketplaces. Freelance marketplaces are not documented there. A lead score with visible reasons is [not documented](https://help.honeybook.com/en/articles/6613042-understanding-priority-lead-insights) |
| [Dubsado](https://www.dubsado.com/pricing) | Forms, proposals, contracts, invoices, workflows, client portal | Starter $35 a month or $335 a year. Premier $55 or $525. Monthly figures come from a [price tracker](https://pricingsaas.com/companies/dubsado) | Sold worldwide. Its own payments work in about 37 to 40 countries (search-snippet only) | iOS 4.82 from 599 ratings. Android 4.4 from 80 | Deep workflow automation. 21-day trial with no card | Price. Reviews say setup takes long (search-snippet only). Marketplace lead intake is not documented |
| [Bonsai](https://www.hellobonsai.com/pricing), owned by Zoom | Contacts, proposals, contracts, invoices, time tracking, projects, client portal | Per user: $15, $25, $39, $59 ($9, $19, $29, $49 on annual billing). Invoices, proposals and contracts start on the $25 plan | Its own payments: US, Canada, UK, Australia. Elsewhere Stripe, except India. PayPal is also offered ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports)) | iOS 4.29 from 311 ratings. Android 4.0 from 108 | Broad suite. Zoom's reach | The real entry price is $19 to $25 per user. The deals pipeline starts at $39. Seven-day trial. Its own payments cover four countries. Outside the countries Stripe serves, only its PayPal option is left |
| [Moxie](https://www.withmoxie.com/pricing) | Full suite: pipeline, proposals, contracts, invoices, time tracking, client portal | $12, $25, $40 ($10, $20, $32 on annual billing). The $40 plan covers up to 5 people | Payments through Stripe and PayPal | iOS 4.57 from 21 ratings. Android 4.0 from 31 | The closest suite on price. The whole suite from $12 | Marketplace lead intake and a lead score with reasons are not documented. Few app ratings. Payments need Stripe or PayPal |
| [Plutio](https://www.plutio.com/pricing) | Projects, proposals, contracts, invoices, portal, automations, own-brand option | $19 (9 active clients), $49, $199 | "100+ countries" (vendor claim). Payment providers not confirmed | iOS 3.54 from 39 ratings. Android 4.2 from 50 | Depth and own-brand portal | Client cap on the cheapest plan. Low iOS rating. Lead intake from outside is not documented |
| [Bloom](https://bloom.io/pricing) | Contacts, booking, invoices, contracts and galleries, built for creatives, photographers first | List $20, $40, $76. A 50% promotion showed $10, $20, $38 | Payment countries not found. Platform fees on top of the card fee | iOS 3.66 from 41 ratings. [Android 2.9 from 49](https://play.google.com/store/apps/details?id=io.bloom&hl=en_US&gl=US) | Strong fit for photographers | Built around photography. Low app ratings. Extra platform fees |
| [Indy](https://weareindy.com/pricing) | Proposals, contracts, invoices, contacts, tasks, time tracking | Free: 3 proposals, 3 contracts, 3 invoices and 3 clients a month. Pro $25 ($12.50 a month when paid for two years) | Payments through Stripe and PayPal | No app found in store searches (not confirmed) | A usable free plan | No phone app found. Lead intake and scoring are not documented. The trial moves the user onto the paid plan unless they cancel |
| [Paymo](https://www.paymoapp.com/pricing/) | Projects, time tracking, invoices | Free. Then $9.90, $15.90, $23.90 per user ($5.90, $10.90, $16.90 on annual billing) | Sold worldwide. The Solo plan is capped at 3 clients | iOS 4.33 from 60 ratings. Android 3.9 from 206 | Time and project tracking | A sales pipeline is not documented. Client cap on the low plan |
| [Zoho Bigin](https://www.bigin.com/pricing.html) with [Zoho Invoice](https://www.zoho.com/invoice/pricing/) | A pipeline app plus a free invoicing app. They are two separate apps | Bigin: free, then $9, $15, $21 per user. Zoho Invoice: free (2 users, 500 invoices a year, Zoho branding) | Zoho Invoice has editions for 19 named countries and a global edition for the rest. Which payment providers work in which country was not checked | Zoho Invoice: iOS 4.86 from 15,595 ratings, Android 4.8. Bigin: iOS 4.75, Android 4.7 | Free or cheap, with highly rated phone apps | Two apps that the user must join by hand. Proposal drafting and marketplace lead intake are not documented |
| [Agiled](https://agiled.app/pricing) | Contacts, deals, projects, invoices, portal, and AI helpers that ask for approval before acting | $24, $59, $99, $199 a month, billed yearly | Countries not checked | iOS 1.8 from 5 ratings | A broad suite. Its AI helpers wait for approval, which is close to our Assisted level | Starts at $24 on yearly billing. Weak phone app. Marketplace intake is not documented |
| [Bookipi](https://bookipi.com/pricing/) | Phone-first invoices, estimates, payment reminders, AI-written proposals and contracts with e-signature | Free: 3 invoices and 3 e-signatures a month. Starter $9.99. Professional $52 | "180+ countries" (search-snippet only). Card-payment coverage not confirmed | iOS 4.89 from 16,483 ratings. Android 4.6 from 66,100 | The best-rated phone apps in this list. A free plan | An invoicing tool: a pipeline is not documented. Its proposal AI writes from a typed prompt, not from a job post. Unlimited proposals need the $52 plan |

Other suites were read and are in the raw research file: FreshBooks, Wave, Kosmo, Harlow, Clientjoy, Flowlu, SuiteDash, Assembly, 17hats, Ignition and Refrens. Entry prices for four of them are in the price table in section 7.4.

### 5.2 Group two: lead and proposal tools

These products find or filter jobs and draft proposals. Most stop when the job is won.

| Product | What it does | Price as read | Countries or limits | Phone app | Where it is strong | Where it is weak for our user |
|---|---|---|---|---|---|---|
| [GigRadar](https://gigradar.io/pricing) | Scans Upwork, scores and filters jobs, writes and sends proposals through a manager account added to the user's agency. Includes a free pipeline with 10 stages, scheduled follow-ups and meeting booking | $129 a month or $1,188 a year. $499 a month. $2,497 one time. Connects cost extra | Upwork only. Needs an Upwork agency profile | None found | Hands-off bidding for agencies. "3,000+ agencies" (vendor claim) | Agency price. One marketplace. Contracts and invoices are not documented |
| [Vollna](https://www.vollna.com/pricing) | Upwork job alerts, an AI "Job Qualifier" that scores jobs, cover letters, automatic bidding | $39 and $79. Automatic bidding $59 to $640. A 50% first-month promotion ran until 27 December | Upwork mainly; also Guru and PeoplePerHour. Does not say how it gets job data | None found | Alerts and job scoring. "4,500+" users (vendor claim) | Price. A pipeline after the proposal and invoices are not documented |
| [Upwex](https://upwex.io/pricing) | Browser extension: a 0 to 100 "Check Fit" score with warning signs, cover letters, automatic bidding | $7.99 a month or $89.99 a year per seat, with 50 AI credits | Upwork only. Desktop Chromium browsers only. It acts inside the user's own Upwork session ([Upwex security page](https://upwex.io/security)) | None | The lowest price with a job score | Extensions are named in Upwork's bot policy (section 3.3). No phone use. Anything after the proposal is not documented |
| [UpHunt](https://uphunt.io/) | Upwork job feed, a fit score and a client score out of 10 with reasons, automatic applying through a business-developer account that UpHunt manages | $27 a month. An $89 option includes 50 applications; more cost $0.40 each | Marketed as Upwork only and as using the official API. Neither is proven: an older post of its own mentions scraping and LinkedIn Jobs ([UpHunt blog](https://uphunt.io/blog/uphunt-unifying-freelancer-platforms-2025)) | None mentioned | Scores come with reasons | One marketplace as marketed. Anything after the proposal is not documented |
| [GigUp](https://giguphq.com/) | Upwork job tracker: a match percentage with a plain explanation, alerts, drafts. No automatic applying | $9, $29, $99 | Upwork only. Watches Upwork's public search from its own servers; permission is not confirmed | None mentioned | Cheap. Explains its match score. "1.1K freelancers" (vendor claim) | One marketplace. Depends on access Upwork may close |
| [SnipeWork](https://snipework.com/pricing) | Upwork alerts through Telegram, AI proposals, optional automatic sending | Free with a 60-minute delay. Then $15, $29, $59 ($115, $229, $469 a year). Charges less in some countries at checkout | Upwork only. Says it uses the official API; no proof shown | None mentioned; uses Telegram, Slack and Discord | Fast alerts. A lower price in some countries | One marketplace. The top plan sends proposals fully automatically |
| [GetMany](https://getmany.com/pricing) | Upwork bidding platform for agencies with its own "Upwork CRM" and a shared inbox | $149. Then $349, $499, $1,200 on six-month terms | Upwork only. For agencies | Claimed on higher plans (vendor claim); no store listing found | Hands-off bidding plus a pipeline. "300+ agencies" (vendor claim) | Agency price. One marketplace |
| [Lancer](https://lancer.app/pricing) | Applies to Upwork jobs automatically. Lists an "Integrated CRM & Sales Pipeline" and a unified inbox | $149 a month or $299 a quarter for 15 leads a quarter, then $19 a lead. $499 a month or $999 a quarter unlimited | Upwork only | None mentioned | Pay per lead | Agency price. One marketplace. Sends proposals automatically |
| [Workup](https://useworkup.com/pricing) | One inbox for leads from several sources with duplicates removed, a weighted score with pass or fail checks, proposals drafted only from the user's profile, a pipeline with win rates by source | Free. Pro $9 a month or $90 a year. Unlimited $19 a month or $190 a year with 5 seats | Live since 2026-12-08 ([Workup home page](https://useworkup.com/)). Upwork listed as "Official API, needs setup", plus a browser extension that reads a job page the user opens | Marked "Soon" | The closest product to ours on the lead side, at a lower price | Phone app and automations marked "Soon". Invoices, contracts and a client portal are not documented |
| [LeadLoq](https://leadloq.com/) | A simple pipeline: leads from email, X direct messages, forms and LinkedIn on one board, with follow-up reminders after 3, 7 and 14 days | Free up to 25 active leads. Then EUR 9 a month or EUR 79 a year | Web only | None | Simple and cheap | Intake of job posts, scoring, proposals and invoices are not documented |

Other tools read: JobAlerts.dev ($20 and $75, [site](https://jobalerts.dev/)), SolidGigs (hand-picked leads from $29 a month billed yearly, [pricing](https://solidgigs.com/pricing)), Contra (free, Pro $29; contracts and invoices inside its own network, [pricing](https://contra.com/pricing)), LinkedIn Sales Navigator ($119.99 a month, [plans](https://business.linkedin.com/sell/sales-navigator/compare-plans)) and Freelancer.com memberships ($4.99 to $99, [membership page](https://www.freelancer.com/membership)).

### 5.3 What each competitor automates, and what risk it carries

**Almost every competitor automates something. The suites automate work on the user's own records, and we found no account risk in that. Most Upwork lead tools automate actions on Upwork itself, and that is the kind that can cost the user their account.**

Everything in the two tables is as the vendor describes it on the pages read on 2026-12-24 (vendor claim). We tested none of it. "Not documented" has the meaning given in section 2.

**Business suites.** None of them acts on a marketplace.

| Product | What it automates | How |
|---|---|---|
| HoneyBook | Automations (workflows the user sets up). "HoneyBook AI" is listed on every plan, and some of its features differ by plan (fact-checker's note): an automation builder, email drafts, follow-up suggestions and notices about priority leads. A Gmail lead finder that turns enquiry emails into contacts and projects | Rules inside the product, on higher plans. The lead finder scans the user's own connected Gmail, first 30 days back and then continuously, up to 50 projects per member per day. Projects it creates do not start automations (fact-checker's note) |
| Dubsado | Automated workflows and a scheduler. The researcher calls its workflow automation deep | Premier plan only ($55). The $35 Starter plan has neither |
| Bonsai | Workflow automation is not documented on its pricing page | A connector lets an AI tool such as Claude or ChatGPT work with the user's Bonsai data |
| Moxie | Workflow automations. An AI assistant on every plan | Automations start on the Pro plan ($25). The assistant's help pages describe an email composer and templates (search-snippet only) |
| Plutio | Automations. An AI helper that acts across the app by voice or text | Listed on its plans. Review snippets call the automations weak (search-snippet only) |
| Bloom | Workflows and automations | The cheapest plan allows 1 workflow |
| Indy | Recurring invoices. An AI assistant that writes contracts and proposals | Both on the Pro plan. Workflow automation is not documented |
| Paymo | Recurring invoices | From the Plus plan ($15.90 per user). Other automation is not documented |
| Zoho Bigin with Zoho Invoice | Bigin: automations, and AI writing tools from the $15 plan. Zoho Invoice: recurring invoices and payment reminders | Leads arrive through web forms, email and official lead-advert integrations |
| Agiled | Workflows. "AI workers" that each do one job, such as chasing an overdue invoice | Workflows start on the Pro plan ($59). The AI workers ask for approval before they act |
| Bookipi | Recurring invoices, overdue reminders, "AI agents" | Inside its invoicing app. What the agents do alone is not documented |

Other suites in the raw file: SuiteDash (full automations on its $99 plan, drip marketing on its $49 plan), 17hats (workflows), Ignition (automatic recurring billing and collection), Wave (automatic late-payment reminders on its $19 plan), Flowlu (automations and recurring invoices on its $22 plan), Assembly (an automation builder), Refrens (follow-up reminders, and bulk WhatsApp marketing), and ClickUp (100 automation actions a month on its free plan).

**Lead and proposal tools.**

| Product | What it automates | How it reaches the marketplace | Kind of risk for the user |
|---|---|---|---|
| GigRadar | Job scanning, scoring and proposal sending. Follow-up sequences are "manually scheduled" | Says it reads public Upwork job feeds without logging in to any Upwork account (the researcher's summary of the vendor's description). Proposals go out through a GigRadar-run "Verified Business Manager" that the customer invites into their Upwork agency | Automatic bidding and automated reading. Its users accept "the possibility of misinterpretation by Upwork" |
| Vollna | Alerts by email, Telegram, push, RSS, Slack, Discord and webhooks. An AI "Job Qualifier". A Chrome extension that fills in proposals. Automatic bidding around the clock | Bids through "real, verified" profiles that join the user's agency. It does not say how it gets job data | Automatic bidding. A browser extension |
| Upwex | A fit score, cover letters, automatic bidding with "human-like delays of 300 to 3000 ms" | A browser extension inside the user's own Upwork session. Its store listing says it "Runs in a background tab" | Automatic bidding from the user's own session. Its [security page](https://upwex.io/security) says "the risk is yours to accept" and "There are no documented Upwex-related account actions to date" |
| UpHunt | Alerts to Slack, Telegram and webhooks. Automatic applying | A business-developer account that UpHunt manages joins the user's agency. UpHunt says "You decide what gets sent". Its claim to use the official API is unproven | Applying through a third party's automation |
| GigUp | Alerts (25, 100 or 500 a day by plan) and drafts. No automatic applying | Its servers watch the user's public Upwork search address | Automated reading of Upwork search. Permission is not confirmed |
| SnipeWork | Scanning "every minute" (vendor claim) and alerts. Pro: up to 10 automatic bids a day, each approved by the user. Ultra: optional fully automatic sending | Says proposals go "from your own account" with the user's own Connects. Claims the official API; no proof shown | Automated reading. Fully automatic bidding on the top plan |
| GetMany | Scan-and-bid automation, an AI "decision maker", automatic replies, automatic buying of Connects | Not stated | Automatic bidding. It also spends the user's money without a tap |
| Lancer | An AI agent submits proposals automatically. Approval by hand through Discord or Slack is optional | Not stated | Automatic bidding |
| Workup | Its automations are marked "Soon" | A browser extension analyses a job page the user opens | Not confirmed. Upwork's policy covers extensions that collect data automatically; whether one that reads a page the user opened is covered was not checked |
| LeadLoq | Follow-up reminders after 3, 7 and 14 days | It does not touch a marketplace | None found |

Other tools: JobAlerts.dev sends alerts and the user applies by hand. UpKit, a browser extension, checks the Upwork feed every 1 to 4 minutes in the background and writes drafts only ([store listing](https://chromewebstore.google.com/detail/upkit-upwork-job-alerts/acbkkgnlakpgbpabjcfognhkkemongkd)). Upwork's own tools give instant alerts to paying members, drafts from Uma, and the free connector, where the user must confirm every submission (section 3.2).

**Which kinds of automation carry risk for the user.**

| Kind of automation | Who does it | Risk for the user | Basis |
|---|---|---|---|
| Submitting proposals or bids on a marketplace automatically | GigRadar, Vollna, Upwex, UpHunt, SnipeWork, GetMany, Lancer | The marketplace account can be restricted or permanently blocked | Upwork's bot policy covers any script, extension or third-party service that automatically sends requests, collects data or acts faster than a human. It says "We are not able to approve or make exceptions". Even with an API key, "spamming proposals" stays forbidden ([Upwork help](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)) |
| Reading marketplace pages or searches automatically (scraping, watchers, background checks) | GigUp, UpKit, and the scanning part of the tools above | The same account risk. It may also break the contract with the marketplace | The same policy names "Job alert or watcher tools that scrape or run searches". Upwork's API terms bar continuous monitoring (section 3.2) |
| Bulk messages to people who did not ask for them | Refrens sells bulk WhatsApp marketing | Legal risk under anti-spam and privacy rules, and risk of being blocked by the messaging service. Which laws apply in which country was not researched | Paddle and Polar both refuse to sell such products (section 7.7) |
| Scanning the user's own mailbox for enquiries | HoneyBook | No marketplace risk. The user gives a product standing access to their email | HoneyBook help article (section 5.1) |
| Workflows on the user's own records: reminders, recurring invoices, follow-ups to people already in the pipeline, document steps | Every suite above, and LeadLoq | No account risk found. What remains is a wrong or badly timed message that goes out in the user's name | Reviews praise this kind (section 3.7) |

**How much harm is documented.** Very little. The rule and its penalty are clear, but we found few cases.

- One self-report on Hacker News about a search extension (section 3.3).
- One Trustpilot review of GigRadar dated 2026-10-29. A ten-year-old Upwork account was restricted a few weeks after the reviewer started. The reviewer cannot say GigRadar caused it, and GigRadar denies a link ([Trustpilot](https://www.trustpilot.com/review/gigradar.io)).
- Five reviews of an Upwork browser extension that report restrictions (`docs/research/raw/0bc_verify_voice-leads.json`).

No ban rate exists. Vendor statistics on bans are unsourced and are left out.

**Where Tapish sits.** Tapish automates the last kind only, on the user's own records. This is the design in `docs/04_PRD.md` section 6 and decisions 39 and 40. It is not built or tested yet.

- **Three levels.** Manual: the app captures, reads and scores, and prepares nothing unless asked. Assisted, the default: the app also prepares each next step and waits for one tap. Autopilot, on Pro and Team only: messages and documents built from templates the user approved go out by rules without a tap.
- **Three things are never automatic, at any level.** Nothing is submitted, sent or fetched on a marketplace. Text written by AI is never sent until the user has approved that exact text. No message goes to a person who did not contact the user first and was not added by the user as a client.
- **Safeguards on every automatic send.** The first send of each rule waits for the user's review. Each send waits in a cancel window, 10 minutes unless the user changes it. There are daily limits and limits per recipient, and quiet hours. A reply, an unsubscribe or a bounce stops what is queued for that person, and a suppression list blocks later sends. One switch pauses all automatic sending, and the app pauses it by itself if bounces or complaints rise. Every automatic action is recorded. Text inside a job post, an email or a form is never read as an instruction.
- **Job boards.** The only outside pages the app reads by itself are the public job feeds of three job boards whose terms allow it: Jobicy, Himalayas and Remote OK (decision 32). No login is used, and nothing is posted there.

Tapish never bids, never reads a marketplace and never sends bulk messages. So we cannot serve the agencies that want bidding around the clock, and we should not say that our automation is "like" theirs.

### 5.4 Free substitutes

| Substitute | What it covers | Price as read | What it does not do |
|---|---|---|---|
| A spreadsheet, or a Notion or ClickUp template, with ChatGPT or Claude | The user pastes a job post and their profile and gets a draft. The sheet tracks leads | ChatGPT: free, Go $8, Plus $20 ([pricing](https://chatgpt.com/pricing)). Claude: free, Pro $20 or $17 a month paid yearly ([pricing](https://claude.com/pricing)). [Notion](https://www.notion.com/pricing) and [ClickUp](https://clickup.com/pricing) have free plans | No reminders that fire by themselves. No sending, signing or collecting. Nothing ties the lead to the proposal and the invoice |
| Upwork's own tools | Job search and alerts, Uma drafts (about 10 messages a week for free members), the free AI connector | Free. The paid membership is $19.99 a month (search-snippet only; its benefits are on [Upwork help](https://support.upwork.com/hc/en-us/articles/211062888-What-is-Freelancer-Plus)) | Upwork leads only. No pipeline across sources. No contracts or invoices for clients outside Upwork |
| Free invoice makers | Invoices and, in some, payment requests | [Zoho Invoice](https://www.zoho.com/invoice/pricing/) free plan; it lists estimates, a client portal, payment reminders and a phone app (search-snippet only, [Zoho features](https://www.zoho.com/invoice/features/)). Payoneer's invoice builder with "Request a payment" (search-snippet only, [Payoneer](https://www.payoneer.com/resources/invoice-payment/)). Free plans from [Indy](https://weareindy.com/pricing), [Bookipi](https://bookipi.com/pricing/) and [Kosmo](https://www.joinkosmo.com/). [Wave](https://www.waveapps.com/pricing) in the US and Canada | No leads, scoring or proposals. No link back to where the client came from |

**What this means.** Both halves of our product have a free substitute. Our Free plan must be better than "a sheet, a chatbot and a free invoice maker" at the one thing those cannot do: keep one record from the first lead to the paid invoice. Reminders alone are not the difference, because free invoice makers already send payment reminders.

### 5.5 What the fact-checkers changed

- **"Missing" became "not documented".** Every missing feature in the research was inferred from pricing and help pages. We do not claim a rival lacks a feature.
- **Pipelines and follow-ups already exist in lead tools.** GigRadar, Lancer and GetMany have them. They are Upwork-only and priced for agencies.
- **Job scoring already exists.** Upwex, GigUp, UpHunt and Vollna score jobs. GigUp and UpHunt show their reasons, and Upwex shows warning signs. Scoring with reasons is not unique to us.
- **Workup is the closest newcomer.** It launched two weeks before this research with a multi-source inbox, scoring, profile-based proposals and a pipeline for $9.
- **Claims from a rival's blog are left out.** Agiled's blog is the source of several negative claims about other suites, so those claims are not repeated here.
- **Review counts are not printed.** G2 and Capterra could not be opened, and counts seen in search text disagreed with each other.
- **Fiverr Workspace's closure is not an opening.** It closed nearly ten months ago, and Fiverr offered its members a free year of HoneyBook (search-snippet only; closure reported by the [Plutio blog](https://www.plutio.com/blog/and-co-shutting-down-migration-guide)).
- **A multi-source lead tool seems to have sold poorly.** Lead To Client offered a $149 lifetime deal that closed on 2026-12-16. Its page still showed "10 of 10 left" afterwards ([Lead To Client](https://leadtoclient.app/)). The fact-checker reads this as a sign that multi-source lead tools are hard to sell.
- **Unsourced vendor statistics are left out**, such as claims about ban rates and average wasted spend.

### 5.6 Not covered

The research did not cover HubSpot's free CRM, Pipedrive, Invoice Ninja, accounting tools (QuickBooks, Xero, Zoho Books) or proposal tools (PandaDoc, Proposify). The fact-checker notes that mainstream CRMs already include lead scoring. Small Upwork extensions seen in 2026 roundups, such as UpCat and Freelancer Suite, were not priced or sized. General automation tools such as Zapier, with which a freelancer can build follow-ups by hand, were not examined. Tools that are not sold in English were not examined either. These are not researched.

Zoho Solo needs a closer look. The fact-checker calls it a nearer comparison than Bigin with Zoho Invoice: a phone-first app for one person with contacts, tasks, expenses and invoices, and a free plan ([Zoho Solo pricing](https://www.zoho.com/solo/pricing.html)). Its price (reported as $9.99 a month at launch) and whether it is sold outside the US and Canada are not confirmed.

## 6. The gap

**The gap in one sentence:** we found no product that takes in leads from any source, marketplace job posts included, scores them with reasons, and then does the routine work by itself up to the paid invoice (the draft that waits for one tap, the follow-ups, the contract, the invoice and the payment reminders) without ever acting on the user's marketplace account.

**As a customer might say it:** "It keeps every lead from any source in one place, shows me which ones are worth my time, and handles the follow-ups and the paperwork until I am paid, without touching my marketplace account." This wording is a (proposal, not tested). No user has said it.

**How deep the search was.** The two competitor files hold 45 entries: 24 business suites and substitutes, and 21 lead and proposal tools. Three more products came from the first research pass (Workup, LeadLoq and Lead To Client). Each was read once, on 2026-12-24, from its pricing, help and home pages. We did not sign up for or test any product. So "we found no product" means "not documented on the pages we read". Reddit, G2 and Capterra could not be opened. Mainstream CRMs, accounting tools, proposal tools and general automation tools were not researched (section 5.6). A product that fills the gap may exist and may have been missed.

It is narrower than it first looks, because every part already exists somewhere. Upwex, GigUp, UpHunt and Vollna score jobs. GigRadar, Lancer and GetMany have pipelines and follow-ups. HoneyBook, Dubsado, Moxie and Agiled automate workflows. Moxie sells a whole business suite for $12. Workup already joins a multi-source inbox to scoring, proposals and a pipeline for $9. Free tools cover both ends: a chatbot drafts the proposal and a free invoice maker sends the bill. So the gap is the join between the parts, and not any single feature.

**Each part of the sentence, and what supports it.**

| Part | Why it holds today | What would erase it |
|---|---|---|
| Leads from any source in one place | The lead tools in section 5.2 work on Upwork only or mainly, except Workup and LeadLoq. The suites take leads from their own forms. HoneyBook also reads the user's Gmail, and its help page names wedding and event marketplaces only | Workup grows. A suite adds paste and email intake |
| A score with reasons | Upwex, GigUp, UpHunt and Vollna score marketplace jobs, almost all of them on Upwork. For the suites, a lead score with visible reasons is not documented | A suite documents its scoring. Mainstream CRMs already score leads (section 5.6) |
| The routine work done by itself, up to the paid invoice | The lead tools automate up to the proposal and document no contracts or invoices. The suites automate from their own form onward and document no intake of job posts. Workup's automations are marked "Soon", and it documents no invoices, contracts or portal. For marketplace clients the last steps are limited by marketplace rules (see the limit below) | Workup ships automations and invoices. Moxie or Dubsado adds lead intake and scoring. Agiled points its AI workers at leads |
| Never acting on the user's marketplace account | No extension, no marketplace API, no fetching of marketplace pages, no automatic bid (decisions 5 and 40). Seven of the ten lead tools in section 5.3 bid automatically, and Upwork's policy treats that as a bot | Nothing technical. It is a promise we must keep |

**Three things that help but are not unique.**

- **A phone app.** No lead tool was found with an app in the stores, and Workup's is marked "Soon". Most suites have one.
- **Working in every country.** We never handle client money (decision 13). Invoices carry the user's own bank, Payoneer, Wise or payment-link details. HoneyBook sells in four countries, and the built-in payments we checked depend mainly on Stripe, which lists 51 countries and regions. But Dubsado, Moxie and Zoho are sold worldwide. Whether the suites already allow plain bank details on an invoice is not researched.
- **Price.** $15 is far below the agency lead tools ($129 or more) and below Dubsado ($35) and HoneyBook ($36). It is above Upwex ($7.99), Workup ($9) and Moxie ($12). Price is not part of the gap.

**A limit on "up to the paid invoice".** For a client found on a marketplace, the marketplace's rules limit the last steps.

- Upwork treats sharing contact details before a contract starts as "circumvention", which can close the account ([Upwork help](https://support.upwork.com/hc/en-us/articles/360052511133-Circumvention-and-why-it-s-against-the-rules)). Work and payment must stay on Upwork for two years unless a Conversion Fee is paid: 13.5% of the hourly rate times 2,080 hours. In Upwork's own example, $30 an hour gives $8,424 ([Upwork help](https://support.upwork.com/hc/en-us/articles/360043723533-What-is-the-Upwork-Conversion-Fee)).
- Freelancer.com lists a penalty of 30% of the maximum project budget for dealing off the platform ([Freelancer.com fees](https://www.freelancer.com/feesandcharges)).
- Fiverr's rule was not read.

So the path runs to a paid invoice for direct clients. For marketplace clients, the marketplace's rules decide whether contact and payment may leave the platform. The app shows the rule and asks the user to confirm before it helps with an email, invoice or portal for such a client (decisions 16 and 34). Our public pages must not suggest taking marketplace clients off the platform.

None of these parts is hard to copy. With customers in every country there is no home advantage to lean on. The founder has no audience among these users, and the research found no channel that belongs to us (section 10). The defence is focus: doing the join well for freelancers whom the agency lead tools and the four-country suites do not serve, and keeping the promise about the marketplace account.

**Where competitors are ahead, and where we will not compete.**

- **Built-in card payments.** HoneyBook, Bonsai and Dubsado collect the money inside the product. In the United States, Canada, the United Kingdom and Australia that is a real advantage over us. We will not hold or process client money (decision 13).
- **Hands-off bidding.** GigRadar, GetMany, Vollna, Lancer and UpHunt send proposals for the user. We never submit a bid, at any automation level (decision 40 and the hard product rule in `CLAUDE.md`). Agencies that want bidding around the clock will stay with those tools.
- **Deeper workflows.** Dubsado and SuiteDash offer long multi-step workflows, and HoneyBook has an AI automation builder. They have had years to build them. Ours are ready-made rules, with a rule builder on paid plans.
- **AI helpers that wait for approval.** Agiled already sells them. Our Assisted level is the same idea, so it is not new.
- **Own-brand (white-label) portals.** Plutio and SuiteDash let an agency present the whole product as its own. We offer the user's logo and colours on client pages only.
- **Speed of capture.** Scanning tools say they check Upwork every minute (vendor claim, section 3.3). Our capture by paste, share and forward is slower, and Autopilot does not change that.
- **Trust.** HoneyBook's iOS app has 16,451 ratings. We start with none.

## 7. Pricing

All of our prices are **(proposal, not tested)**. There is one price in every country (decision 38). Decision 9 calls the prices assumptions to test on the first 500 sign-ups, and decision 47 corrects two of the reasons first given for them.

### 7.1 Our plans

This is the plan table from `docs/04_PRD.md` section 4.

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

- The yearly price is about 20% lower than twelve monthly payments: $144 ÷ ($15 × 12) = 0.80 and $372 ÷ ($39 × 12) = 0.79.
- The price is the same for every buyer in every country. No plan has a lower price for any region.
- **The three AI allowances are provisional.** They are set after the real cost is measured, so that a workspace that uses its whole allowance costs at most 40% of what it pays after payment fees (decision 46, section 8.5). They are server settings and can change without a new app release.
- Work the app does by itself uses the same allowances as work the user starts. Automatic drafting stops when only 20% of the month's allowance is left, so up to 32 of the 40 Pro drafts can be written without the user asking.
- A limit never deletes or hides data. When a paid plan ends, nothing is deleted. The lead score does not use the AI allowance (`docs/04_PRD.md`).

### 7.2 The trial

Every new workspace gets all Pro features for 21 days with no card, then moves to Free by itself (decision 10).

- The reason in decision 10: trials of 17 to 32 days convert best, and no card means no surprise charge.
- The evidence: in RevenueCat's data, 42.5% of users who started a 17 to 32 day trial went on to pay, against 25.5% for trials of under four days ([RevenueCat blog](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026), [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/)). This is a correlation in one vendor's data on phone apps, and it counts only users who started a trial.
- The cost of "no card": per 1,000 website visitors, a free trial without a card gives 45 sign-ups and 3.6 paying customers. A trial that asks for a card gives 35 sign-ups and 10.5 paying customers ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). So asking for a card gives about three times as many payers. We choose no card for trust, and we should know what it costs.
- A trial with the full Pro allowance also costs AI money for people who never pay (section 8.6).

### 7.3 Billing promises

Decision 11 builds five promises into the product:

1. The price stays the same while the user stays subscribed.
2. A reminder goes out 7 days before a yearly renewal.
3. The user can cancel inside the app.
4. Access continues until the paid period ends.
5. Data export is never locked.

The reason in decision 11: price rises, silent renewals and lock-in are among the top complaints in competitor reviews. Two examples from this document: HoneyBook's rise of 53% to 81% (section 3.4), and trials that move users onto a paid plan (Indy, section 5.1).

### 7.4 Competitor prices

Cheapest paid plan of each product, as read on 2026-12-24. "Yearly" is the yearly price divided by 12, unless the row says otherwise.

| Product | Monthly billing | Yearly billing, per month | Note |
|---|---|---|---|
| **Tapish Pro (proposal, not tested)** | **$15** | **$12** | The same price in every country |
| **Tapish Team, 5 seats (proposal, not tested)** | **$39** | **$31** | $7.80 a seat with five people |
| Upwex | $7.99 per seat | $7.50 | Lead tool, Upwork only |
| Workup | $9 | $7.50 | 5 seats for $19 ($15.83 on yearly). Free plan |
| GigUp | $9 | Monthly only | Lead tool, Upwork only |
| LeadLoq | EUR 9 | EUR 6.58 | Free plan |
| Zoho Bigin | $9 per user | $7 | Zoho Invoice is free |
| Paymo | $9.90 per user | $5.90 | Free plan. Proposals and contracts on the $23.90 plan |
| Bookipi | $9.99 | $7.60 | Free plan |
| Moxie | $12 | $10 | Whole suite. 5 people for $40 |
| Bonsai | $15 per user | $9 | Invoices start at $25 ($19 on yearly) |
| [Kosmo](https://www.joinkosmo.com/) | $15 | None shown | Free plan |
| SnipeWork | $15 | $9.58 | Free plan with delay |
| Plutio | $19 | $15.83 | 9 active clients |
| [Harlow](https://www.meetharlow.com/pricing) | $19 | $17.42 | |
| [Clientjoy](https://www.clientjoy.io/pricing) | $19 per member | $16.58 | Trial needs a card |
| Bloom | $20 list | Not shown | A 50% promotion showed $10 |
| FreshBooks | $23 | Not confirmed | From a [third-party page](https://tech.co/accounting-software/freshbooks-pricing); an 80% promotion was showing |
| Agiled | Not shown | $24 | |
| Indy | $25 | $12.50 on two-year billing | Free plan |
| UpHunt | $27 | None found | Lead tool, marketed as Upwork only |
| Dubsado | $35 | $27.92 | |
| HoneyBook | $36 | $29 list | Four countries only |
| Vollna | $39 | Monthly only | Lead tool. Automatic bidding from $59, or $45 on yearly billing |
| GigRadar | $129 | $99 | Agency lead tool |
| GetMany | $149 | Monthly only on this plan | Agency lead tool |
| Lancer | $149 | $99.67 ($299 a quarter) | Agency lead tool. No yearly price shown |
| ChatGPT | $8 (Go), $20 (Plus) | Not read | Free plan |
| Claude | $20 (Pro) | $17 | Free plan |
| Upwork paid membership | $19.99 | Not read | (search-snippet only) |

Links for products without one here are in sections 5.1, 5.2 and 5.4.

### 7.5 Why we chose these prices

- **Pro at $15** sits above the cheapest tools (Upwex $7.99, Workup $9, Moxie $12) and below most suites: Plutio, Harlow and Clientjoy at $19, Bloom at $20, Indy at $25, Dubsado at $35 and HoneyBook at $36. It equals Bonsai's cheapest plan ($15, or $9 a user on yearly billing). That Bonsai plan has no invoices, proposals or contracts; they start at $25 (decision 47).
- **Team at $39 for five people** is just under Moxie's $40 for five. It is far under per-user suites (Bonsai: 5 × $25 = $125) and agency lead tools ($129 and up).
- **Yearly at 20% off** is inside what rivals do. Moxie: $10 ÷ $12 = 17% off. Dubsado: $335 ÷ ($35 × 12) = 20% off. Bonsai: $9 ÷ $15 = 40% off.
- **One price in every country** keeps billing simple (decision 38). It also keeps the price well above the AI cost on our own estimates: an account that uses its whole Pro allowance costs $3.20 to $7.70 a month, against $13.75 left after the payment fee (section 8.4). At a much lower price that account would lose money.
- **A Free plan** is needed because the substitutes are free (section 5.4).

### 7.6 Evidence that argues against these prices

- **Lead tools with scoring cost $8 to $9.** Upwex, Workup and GigUp are all below $10. A user who compares us with those sees $15 as the dearer choice. The first research pass on this idea suggested about $6 to $9 a month for one person and $19 to $29 for agencies (`docs/research/raw/0a_research_idea-leading.json`).
- **Workup sells five seats for $19.** Our Team plan is $39.
- **Fewer people can pay $15 in lower-income countries.** This is a risk, not a plan: we do not offer a lower price anywhere (decision 38). In phone-app data, the share of downloads that pay in India and Southeast Asia is about a quarter of North America's: 0.7% against 2.8% ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). One rival, SnipeWork, charges less in some countries at checkout. The one page we found on country-based discounts shows demonstration values, not measured ones: 50% off for India, 50% for Nigeria (60% in a second example), 40% for Indonesia and 21% for Brazil, with no measured gain in sales ([ParityDeals](https://www.paritydeals.com/solution/saas), vendor claim). So the research cannot say how many sign-ups from such countries we would lose at $15, or how many a lower price would win.
- **The allowances may have to shrink.** If measured AI cost is high, decision 46 lowers the allowances, and $15 then buys less than the plan table shows today (section 8.5).
- **Nobody has asked the buyers.** No evidence exists on what freelancers in any country will pay for this product (section 4.5).

### 7.7 Payment-provider facts that shape pricing

The owner sells from Pakistan to buyers in every country. This section is about how that money is charged and how it reaches the owner.

**Web sales through Paddle** (first choice, decision 12). Paddle charges 5% plus 50 cents per sale, with no monthly fee. For products under $10 it asks sellers to contact it for a custom rate; none of our paid plans is under $10 ([Paddle pricing](https://www.paddle.com/pricing)).

| Plan price | Paddle fee | Fee as a share of the price | Left after the fee |
|---|---|---|---|
| $15 (Pro, monthly) | $15 × 5% + $0.50 = $1.25 | 8.3% | $13.75 |
| $39 (Team, monthly) | $1.95 + $0.50 = $2.45 | 6.3% | $36.55 |
| $144 (Pro, yearly) | $7.20 + $0.50 = $7.70 | 5.3% | $136.30 |
| $372 (Team, yearly) | $18.60 + $0.50 = $19.10 | 5.1% | $352.90 |

The 50 cents is fixed. On a $15 sale it is 3.3% of the price. On a $144 sale it is 0.3%. So a yearly plan loses less to fees than twelve monthly payments.

**Getting the money to Pakistan.**

- Paddle pays out monthly once the balance reaches $100, by bank wire or Payoneer ([Paddle payouts](https://www.paddle.com/help/manage/get-paid/when-and-how-do-i-get-paid)). The rupee is not one of its payout currencies ([Paddle currencies](https://www.paddle.com/help/manage/get-paid/can-i-be-paid-in-my-local-currency)). So a Pakistani bank receives a US dollar wire, and Paddle charges $15 for each one ([Paddle payout fees](https://www.paddle.com/help/manage/get-paid/is-there-a-fee-taken-for-payouts)). Paddle may also charge up to 1.5% if the payout currency differs from the currency of the balance.
- $15 is 15% of a $100 payout and 3% of a $500 payout. The fact-checker advises raising the payout threshold, for example to $500.
- Banks in Pakistan deduct 0.25% tax on export proceeds for exporters registered with the Pakistan Software Export Board, and 1% otherwise. This is in the tax authority's own rate card, section 154A, for tax years 2024 to 2029 ([FBR rate card](https://download1.fbr.gov.pk/Docs/202681113864992WithholdingTaxRatesCard2027.pdf)). Two things are not confirmed from a primary source: whether payouts from Paddle and the app stores count as IT export proceeds, and the conditions under which this tax is final. A secondary source says it is final only if a tax return is filed ([ICT blog](https://www.ict.edu.pk/blogs/withholding-tax-exemptions-it-exports-pakistan)).

**App stores.**

- Google Play: $25 once to register ([Google](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)). The fee on subscriptions is 15%. In markets on Google's new fee model it is 10% plus a 5% billing fee when Google's billing is used, which is again 15% ([Google](https://support.google.com/googleplay/android-developer/answer/112622?hl=en)). The new model started in the European Economic Area, the UK and the US on 2026-06-30 and reaches the "rest of world" on 2027-09-30 ([Google](https://support.google.com/googleplay/android-developer/answer/16954621)). Payout is a US dollar wire with a $100 minimum, and the receiving bank may charge "US$0 to US$50 or more" ([Google](https://support.google.com/googleplay/android-developer/answer/2700656?hl=en)).
- Apple: $99 a year ([Apple](https://developer.apple.com/help/account/membership/program-enrollment/)) and 15% under its Small Business Program ([Apple](https://developer.apple.com/app-store/small-business-program/)). Whether enrolment from Pakistan and payout to a Pakistani bank work is not confirmed. Apple's developer forums carry reports of failed individual enrolments from Pakistan ([forum thread](https://developer.apple.com/forums/thread/853504)). These are user reports that we could not confirm. They are not Apple policy.
- At $15 the store fee is $2.25 against Paddle's $1.25. At $39 it is $5.85 against $2.45. At $144 it is $21.60 against $7.70.
- Some sellers pass the store fee on. Upwork charges $27 a month for its paid membership through Apple against $19.99 on the web (search-snippet only, from `docs/research/raw/0bc_verify_market-sizing.json`).
- RevenueCat, which connects store billing to our app, is free until $2,500 of tracked revenue a month. From there it charges 1% of all tracked revenue, not only the part above $2,500. Tracked revenue is counted before the store's cut and includes web sales that RevenueCat tracks ([RevenueCat pricing](https://www.revenuecat.com/pricing/)).

**How buyers pay.**

- In phone-app data, web billing brings 4.9% of subscription revenue in North America and 0.8% in India and Southeast Asia ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). So people who find a phone app mostly pay through the store, at 15%. Tapish is also sold on the web. What share of our buyers will pay through a store is not known. Sections 8 and 9 show both routes for this reason.
- Across all regions and app types, failed payments cause 31% of Google Play cancellations against 14% on the App Store (same RevenueCat report).
- Which payment methods buyers in each country can use (cards, wallets, phone credit) is not researched. The one example in the research comes from its earlier focus on Pakistan: paying on Google Play there has needed a card since phone-credit billing was suspended in 2022, and the status in 2026 is not confirmed ([The News](https://thenews.com.pk/print/1014814-dcb-crisis-google-changes-payment-mechanism-to-purchase-apps)).
- What refunds and chargebacks will cost is not researched.

**Approval is not certain.**

- Pakistan is not on Paddle's list of unsupported countries ([Paddle](https://www.paddle.com/help/start/intro-to-paddle/which-countries-are-supported-by-paddle)). Approval is at Paddle's discretion. The only direct evidence from 2026 is one Pakistani founder's report of a final rejection with no reason given. The same founder says Polar approved them in about 30 minutes ([founder's blog](https://alwaisy.dev/blog/paddle-to-polar/)). The post is one person's account, and it does not say that a payout reached Pakistan. No source shows a Pakistani individual being approved by Paddle.
- Polar, the fallback in decision 12, charges 5% plus 50 cents, plus 1.5% on cards from outside the US ([Polar fees](https://polar.sh/docs/merchant-of-record/fees)). Payouts cost more on top: 0.25% plus $0.25 each, a cross-border fee of 0% to 1.25%, and $2 if there was no other payout in the last 30 days ([Polar payouts](https://polar.sh/docs/features/finance/payouts)). For 100 sales of $10 on non-US cards, the fact-checker's arithmetic gives about $115 in total costs through Paddle (with the wire fee), about $118 to $129 through Polar, and $150 through a store at 15%.
- Polar lists Pakistan for payouts ([Polar countries](https://polar.sh/docs/merchant-of-record/supported-countries)). The payout bank must use the local currency, so the money would arrive in rupees and not as a US dollar wire ([Polar payout accounts](https://polar.sh/docs/features/finance/accounts)). Whether a bank treats such a rupee credit as export proceeds is not confirmed. Whether an individual in Pakistan qualifies is not confirmed either.
- **Automatic sending makes the policy question sharper.** Polar's policy prohibits "lead generation, bulk SMS and automated outreach" and puts "Marketing & outreach tools" under closer review ([Polar policy](https://polar.sh/legal/acceptable-use-policy)). Paddle's bans "Mass Marketing Products, including but not limited to SMS marketing and Message App marketing" and automated social media marketing ([Paddle policy](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle)). Tapish has "leads" in its description, and it sends follow-up emails by rules: a sequence the user started runs at every level, and at the Autopilot level templates the user approved go out without a tap. Tapish sells no lead lists and collects no contact data. The only leads it brings in by itself are public job posts from three job boards whose terms allow it (decision 32). It sends nothing to a person who did not contact the user first and was not added as a client, and it sends no bulk messages (decision 40). Whether either company accepts that difference is not known. Both keep reviewing after approval, and Polar can hold payouts. The fact-checker's advice: keep those limits real, describe the product exactly as it is, and get clearance in writing, with the feature list, before relying on either.
- Stripe does not serve Pakistan ([Stripe](https://stripe.com/global)). Lemon Squeezy stopped taking new sellers on 2026-11-16 and closes on 2027-03-31 ([Lemon Squeezy](https://docs.lemonsqueezy.com/migration)).

**What this means for pricing.** The fact-checker's advice is to price web plans at $10 or more, or to sell them yearly. Both paid plans meet it. The open points are approval, the $15 wire on each payout, and the share of sales that will go through the stores at 15%.

## 8. Unit economics

"Unit economics" means the money made or lost on one paying account.

**The result in short.**

- **With typical use, every paid plan keeps most of its price.** After the payment fee and AI, a Pro monthly account keeps $11.18 to $12.68 of its $15 (75% to 85%) and a Team monthly account keeps $26.88 to $32.55 of its $39 (69% to 83%). These use the project's own AI cost estimates, which are not measured.
- **A paid account can lose money when two things happen together:** it uses most of its allowance, and the model reasons heavily or writes several full angles for each draft. With the reasoning ratio in Anthropic's own example (written for an older model at the same price), a Pro account at its limit costs $15.03 in AI against $13.75 received.
- **Automatic drafting makes heavy use more likely.** Up to 32 of the 40 Pro drafts can be written without the user asking.
- **Team is the weakest plan.** Five people share $39, but the allowance is 3.75 times Pro's while the price is 2.6 times Pro's.
- **The Free plan and the trial always cost money.**
- **Today's allowances do not meet the 40% rule of decision 46.** Team fails it in every case we modelled. Pro passes every limit only at the low end of our own estimate. The allowances are provisional for this reason (section 8.5).

### 8.1 AI cost per action

These are **the project's own estimates, worked out from published token prices. They are not measured.** Nobody has run real job posts through the models yet. Decision 46 has the real cost measured in Phase 3, before the allowances are published.

| Action | Model (decision 19) | Model price per million tokens | Estimated cost per action (the project's own estimate, not measured) |
|---|---|---|---|
| One proposal draft | Claude Opus 5.6 | $4 input, $20 output | $0.04 to $0.08 |
| One assistant message | Claude Opus 5.6 | $4 input, $20 output | $0.02 to $0.05 |
| Reading one pasted lead | Claude Haiku 5.5 | $0.10 input, $0.50 output | Well under $0.001 |

- Model prices are from [Anthropic's price list](https://platform.claude.com/docs/en/about-claude/pricing). A token is a piece of a word.
- Opus 5.6 produces reasoning tokens before it answers. They are billed as output ([Anthropic](https://platform.claude.com/docs/en/build-with-claude/thinking/pricing)). They cannot be switched off on Opus 5.6, only reduced with a low effort setting ([Anthropic](https://platform.claude.com/docs/en/models/opus-5-6/migration-guide)).
- **Where the ranges come from.** The research assumed token counts (assumption) and no reasoning tokens:
  - Draft: 4,000 input and 1,200 output tokens. 4,000 × $4 ÷ 1,000,000 + 1,200 × $20 ÷ 1,000,000 = $0.016 + $0.024 = $0.04. If reasoning doubles the billed output: $0.016 + $0.048 = $0.064.
  - Assistant message: 6,000 input and 500 output tokens. $0.024 + $0.010 = $0.034. With doubled output: $0.024 + $0.020 = $0.044.
  - Lead reading on Haiku 5.5: 1,500 input and 300 output tokens. $0.00015 + $0.00015 = $0.0003.
  - Our ranges are drawn around those figures (assumption). The top of each range is the doubled-output figure rounded up: $0.064 becomes $0.08 and $0.044 becomes $0.05. The bottom of the draft range is the figure with no reasoning, $0.04. The bottom of the assistant range stands for a shorter conversation, for example 3,000 input and 400 output tokens: $0.012 + $0.008 = $0.02.
- **The ranges may be too low.** The fact-checker says to treat the research's figures as a floor until measured. The research's monthly total of $3.69 for 150 lead readings, 40 drafts and 60 assistant messages does follow from the token counts above (150 × $0.0003 + 40 × $0.04 + 60 × $0.034 = $3.69), but it has no reasoning tokens in it. Anthropic's own worked example has 3,000 reasoning tokens for a 500-token answer, six times the answer. That example is for Opus 5.5, an older model at the same price. Newer models also count about 30% more tokens for the same text. If reasoning ran at six times the answer, a draft would cost $0.016 + 7 × $0.024 = $0.184 and an assistant message $0.024 + 7 × $0.010 = $0.094 (researcher's estimate). That is about two to five times our ranges.
- The fact-checker's advice: run 20 to 50 real job posts through Haiku 5.5, Sonnet 5.6 and Opus 5.6, at low and medium effort, and measure cost and quality before fixing prices and limits.

### 8.2 What one counted draft really includes

Section 8.1 prices one piece of writing. In the product, one draft that counts against the allowance is more than that.

1. **Other angles.** With each draft, the server also returns the first paragraph of every other angle on offer, up to three (`docs/prd/03_proposals_contracts.md` section 4.2). Each one is extra output.
2. **AI changes.** Each counted draft brings 5 AI changes. A change can rewrite one paragraph, or the whole draft in another angle (same document, section 4.5).
3. **Claims checks.** A check runs after every draft and every change. It never counts against the allowance, but it is a model call.
4. **Automatic drafting.** At the Assisted and Autopilot levels the app writes a draft for each lead that scores at or above the user's line (80 unless the user changes it). It stops at a daily cap the user sets (3 a day unless changed), and when only 20% of the month's allowance is left. Each draft waits for the user's approval. The app never sends it. On Pro that is up to 32 drafts a month that nobody asked for. A user who would have asked for 13 may receive 32.

**Three cases for reasoning, and three shapes of a draft.** The cases are our own model (researcher's estimate). They are not in the research files. Case A is the research's assumption. Case B is the research's own caveat. Case C follows the worked example the fact-checker pointed to, and decision 46 rests on it.

- Case A: no reasoning tokens. This is what the research assumed.
- Case B: reasoning doubles the billed output.
- Case C: reasoning at the ratio in Anthropic's own worked example, 3,000 reasoning tokens for a 500-token answer. Billed output is then 7 times the answer. The example is for Opus 5.5, so the ratio on Opus 5.6 may differ.

| Shape of one draft | Output tokens for the answer | Case A | Case B | Case C |
|---|---|---|---|---|
| One angle (the research's assumption) | 1,200 | $0.016 + $0.024 = $0.040 | $0.016 + $0.048 = $0.064 | $0.016 + 7 × $0.024 = $0.184 |
| One angle plus three other openings, as the product is designed | 1,200 + 3 × 300 = 2,100 | $0.016 + $0.042 = $0.058 | $0.016 + $0.084 = $0.100 | $0.016 + 7 × $0.042 = $0.310 |
| Four angles written in full (upper bound) | 4 × 1,200 = 4,800 | $0.016 + $0.096 = $0.112 | $0.016 + $0.192 = $0.208 | $0.016 + 7 × $0.096 = $0.688 |
| One assistant message, for comparison | 500 | $0.034 | $0.044 | $0.024 + 7 × $0.010 = $0.094 |

- All figures are a (researcher's estimate) on Opus 5.6 prices, with 4,000 input tokens for a draft and 6,000 for an assistant message, as in section 8.1.
- Each opening is taken as a quarter of a draft, 300 tokens. That is our assumption.
- We assume reasoning grows in step with the answer. It may not.
- **Not in this table:** AI changes and claims checks. If a user spent all five changes on whole-draft rewrites, one counted draft would cost about six times the one-angle figure: 6 × $0.040 = $0.24 in case A (researcher's estimate). The cost of a claims check is not estimated anywhere in the research.
- The project's own range for a draft, $0.04 to $0.08, covers cases A and B with one angle. It does not cover the other openings in case B, or anything in case C.

### 8.3 AI cost per account per month

**On the project's own estimates.** "Typical use" is one third of the plan's allowance (our assumption). "At the limit" is the whole allowance. All rows use the cost ranges from section 8.1: $0.04 to $0.08 a draft, $0.02 to $0.05 an assistant message, and under $0.001 a lead reading.

| Use | Drafts | Assistant messages | Lead readings | AI cost per month |
|---|---|---|---|---|
| Pro, at the limit | 40 | 80 | 500 | 40 × $0.04 to $0.08 = $1.60 to $3.20, plus 80 × $0.02 to $0.05 = $1.60 to $4.00, plus under $0.50. Total **$3.20 to $7.70** |
| Pro, typical | 13 | 27 | 167 | One third of the above: **$1.07 to $2.57** |
| Pro, automatic drafting at its ceiling and other use typical | 32 | 27 | 167 | 32 × $0.04 to $0.08 = $1.28 to $2.56, plus $0.53 to $1.33, plus under $0.17. Total **$1.81 to $4.06** |
| Team, at the limit | 150 | 300 | 2,000 | $6.00 to $12.00, plus $6.00 to $15.00, plus under $2.00. Total **$12.00 to $29.00** |
| Team, typical | 50 | 100 | 667 | One third of the above: **$4.00 to $9.67** |
| Free, at the limit | 5 | 10 | 30 | $0.20 to $0.40, plus $0.20 to $0.50, plus under $0.03. Total **$0.40 to $0.93** |

**In the three cases.** The same accounts at the limit, with the per-action costs from section 8.2 and $0.0003 for a lead reading.

| Case | Shape of a draft | Pro at the limit (40, 80, 500) | Team at the limit (150, 300, 2,000) | Free at the limit (5, 10, 30) |
|---|---|---|---|---|
| A | One angle | 40 × $0.040 + 80 × $0.034 + 500 × $0.0003 = $1.60 + $2.72 + $0.15 = **$4.47** | $6.00 + $10.20 + $0.60 = **$16.80** | $0.55 |
| A | With openings | $2.32 + $2.72 + $0.15 = **$5.19** | $8.70 + $10.20 + $0.60 = **$19.50** | $0.64 |
| A | Four in full | $4.48 + $2.72 + $0.15 = **$7.35** | $16.80 + $10.20 + $0.60 = **$27.60** | $0.91 |
| B | One angle | $2.56 + $3.52 + $0.15 = **$6.23** | $9.60 + $13.20 + $0.60 = **$23.40** | $0.77 |
| B | With openings | $4.00 + $3.52 + $0.15 = **$7.67** | $15.00 + $13.20 + $0.60 = **$28.80** | $0.95 |
| B | Four in full | $8.32 + $3.52 + $0.15 = **$11.99** | $31.20 + $13.20 + $0.60 = **$45.00** | $1.49 |
| C | One angle | $7.36 + $7.52 + $0.15 = **$15.03** | $27.60 + $28.20 + $0.60 = **$56.40** | $1.87 |
| C | With openings | $12.40 + $7.52 + $0.15 = **$20.07** | $46.50 + $28.20 + $0.60 = **$75.30** | $2.50 |
| C | Four in full | $27.52 + $7.52 + $0.15 = **$35.19** | $103.20 + $28.20 + $0.60 = **$132.00** | $4.39 |

- The project's range for Pro at the limit, $3.20 to $7.70, covers cases A and B up to "with openings". Case C is two to five times the top of that range: $15.03 ÷ $7.70 = 2.0 and $35.19 ÷ $7.70 = 4.6.
- **Automatic drafting alone.** 32 automatic drafts cost 32 × $0.040 = $1.28 in case A, 32 × $0.064 = $2.05 in case B and 32 × $0.184 = $5.89 in case C with one angle. With openings in case C they cost 32 × $0.310 = $9.92.
- **A Pro account with automatic drafting at its ceiling and other use typical** costs $2.24 in case A, $3.27 in case B and $8.45 in case C with one angle, and $12.48 in case C with openings. Example for case C with one angle: $5.89 + 26.7 × $0.094 + 167 × $0.0003 = $5.89 + $2.51 + $0.05 = $8.45.
- Newer models also count about 30% more tokens for the same text (section 8.1). That is not added here.

### 8.4 Contribution and margin per paying account

**Web sales through Paddle, on the project's own estimates.** "Margin" is the contribution as a share of the price.

| | Pro, monthly | Pro, yearly | Team, monthly | Team, yearly |
|---|---|---|---|---|
| Price | $15.00 | $144.00 a year | $39.00 | $372.00 a year |
| Payment fee | $1.25 (8.3%) | $7.70 a year (5.3%) | $2.45 (6.3%) | $19.10 a year (5.1%) |
| Left after the fee | $13.75 | $136.30 a year ($11.36 a month) | $36.55 | $352.90 a year ($29.41 a month) |
| AI cost, typical use | $1.07 to $2.57 | $12.80 to $30.80 a year | $4.00 to $9.67 | $48.00 to $116.00 a year |
| **Contribution, typical use** | **$11.18 to $12.68** | **$105.50 to $123.50 a year ($8.79 to $10.29 a month)** | **$26.88 to $32.55** | **$236.90 to $304.90 a year ($19.74 to $25.41 a month)** |
| Margin, typical use | 75% to 85% | 73% to 86% | 69% to 83% | 64% to 82% |
| AI cost, at the limit | $3.20 to $7.70 | $38.40 to $92.40 a year | $12.00 to $29.00 | $144.00 to $348.00 a year |
| **Contribution, at the limit** | **$6.05 to $10.55** | **$43.90 to $97.90 a year ($3.66 to $8.16 a month)** | **$7.55 to $24.55** | **$4.90 to $208.90 a year ($0.41 to $17.41 a month)** |
| Margin, at the limit | 40% to 70% | 30% to 68% | 19% to 63% | 1% to 56% |

- A Pro monthly account with automatic drafting at its ceiling and other use typical keeps $13.75 − $4.06 = $9.69 to $13.75 − $1.81 = $11.94, a margin of 65% to 80%.
- The $15 wire fee on each Paddle payout is not in this table (section 7.7).

**Through an app store (15%).**

| | Pro, monthly | Pro, yearly | Team, monthly | Team, yearly |
|---|---|---|---|---|
| Left after the store fee | $12.75 | $122.40 a year ($10.20 a month) | $33.15 | $316.20 a year ($26.35 a month) |
| Contribution, typical use | $10.18 to $11.68 | $91.60 to $109.60 a year | $23.48 to $29.15 | $200.20 to $268.20 a year |
| Contribution, at the limit | $5.05 to $9.55 | $30.00 to $84.00 a year | $4.15 to $21.15 | **Minus $31.80 to plus $172.20 a year** |

**In the three cases.** Monthly plans sold through Paddle, with the account at its limit.

| Case | Shape of a draft | Pro: AI cost | Pro: contribution of $13.75 | Pro: margin | Team: AI cost | Team: contribution of $36.55 | Team: margin |
|---|---|---|---|---|---|---|---|
| A | One angle | $4.47 | $9.28 | 62% | $16.80 | $19.75 | 51% |
| A | With openings | $5.19 | $8.56 | 57% | $19.50 | $17.05 | 44% |
| A | Four in full | $7.35 | $6.40 | 43% | $27.60 | $8.95 | 23% |
| B | One angle | $6.23 | $7.52 | 50% | $23.40 | $13.15 | 34% |
| B | With openings | $7.67 | $6.08 | 41% | $28.80 | $7.75 | 20% |
| B | Four in full | $11.99 | $1.76 | 12% | $45.00 | **Minus $8.45** | Minus 22% |
| C | One angle | $15.03 | **Minus $1.28** | Minus 9% | $56.40 | **Minus $19.85** | Minus 51% |
| C | With openings | $20.07 | **Minus $6.32** | Minus 42% | $75.30 | **Minus $38.75** | Minus 99% |
| C | Four in full | $35.19 | **Minus $21.44** | Minus 143% | $132.00 | **Minus $95.45** | Minus 245% |

With typical use (one third of these AI costs) a Pro monthly account stays in profit in every row of this table: in case C with one angle it costs $5.01 and keeps $8.74, and in the worst row it costs $11.73 and keeps $2.02. A Team monthly account with typical use loses money only in the worst row ($44.00 against $36.55).

**Which plan can lose money, and when.**

| Plan | With typical use | At the limit |
|---|---|---|
| Free, and the 21-day trial | Always a cost. There is no revenue | Always a cost: $0.40 to $0.93 a month for Free and $3.20 to $7.70 once for a trial on our estimates, and up to $1.87 and $15.03 in case C with one angle |
| Pro, monthly | No loss in any case we modelled | A loss in case C, whatever the shape of the draft. In case B with four full angles only $1.76 is left, and $0.76 through a store |
| Pro, yearly | A loss only in case C with four full angles: $136.30 − 12 × $11.73 = minus $4.46 a year | A loss in case C. A small loss in case B with four full angles: $136.30 − 12 × $11.99 = minus $7.58 a year |
| Team, monthly | A loss only in case C with four full angles | A loss in case B with four full angles and in all of case C. On our own estimates $7.55 to $24.55 is left |
| Team, yearly | A loss only in case C with four full angles | The thinnest plan. On our own estimates it keeps $0.41 to $17.41 a month through Paddle, and through a store it can lose up to $31.80 a year. A loss in case B with four full angles and in all of case C |

**The owner's options.** Decision 19 keeps model names and limits in server settings, and decision 46 sets the reasoning effort for each task. So none of these needs an app release.

1. **Lower the reasoning effort.** Reasoning cannot be switched off on Opus 5.6 or Sonnet 5.6, only reduced. How far a low setting cuts the cost is exactly what the measurement must show.
2. **Use a cheaper model for drafts.** Claude Sonnet 5.6 costs $2 and $10 per million tokens, half the price of Opus 5.6 ([Anthropic's price list](https://platform.claude.com/docs/en/about-claude/pricing)). If token use is the same (assumption), drafts and assistant messages cost half as much, and a Pro account at its limit in case C with one angle costs ($15.03 − $0.15) ÷ 2 + $0.15 = $7.59. Draft quality must be checked first. Anthropic's own guide also describes a cheaper route: start on Haiku 5.5 and move up only where quality falls short ([Anthropic](https://platform.claude.com/docs/en/about-claude/models/choosing-a-model)).
3. **Lower the allowances** (section 8.5).
4. **Lower the default daily cap for automatic drafts,** or write automatic drafts with Anthropic's batch service, which costs 50% less and usually finishes within an hour ([Anthropic](https://platform.claude.com/docs/en/build-with-claude/batch-processing)). Both are a (proposal, not tested).

The spending cap per workspace in decision 19 is the safety net in every case.

### 8.5 The 40% rule

Decision 46: after the real cost is measured, the published allowances are set so that a workspace that uses its whole allowance costs at most 40% of what it pays after payment fees.

| Plan and route | Received per month after fees | 40% of that: the most AI may cost at full use |
|---|---|---|
| Pro monthly, Paddle | $13.75 | $5.50 |
| Pro monthly, store | $12.75 | $5.10 |
| Pro yearly, Paddle | $11.36 | $4.54 |
| Pro yearly, store | $10.20 | **$4.08** (the tightest for Pro) |
| Team monthly, Paddle | $36.55 | $14.62 |
| Team monthly, store | $33.15 | $13.26 |
| Team yearly, Paddle | $29.41 | $11.76 |
| Team yearly, store | $26.35 | **$10.54** (the tightest for Team) |

**Today's provisional allowances against the rule.**

- **Pro (40 drafts, 80 messages, 500 readings).** In case A with one angle the cost is $4.47. That is inside three of the four Pro limits and above the tightest one ($4.08). In case A with openings it is $5.19, which passes only the monthly Paddle limit ($5.50). From $6.23 upward it fails every limit.
- **Team (150, 300, 2,000).** Even the cheapest row, $16.80, is above every Team limit. The Team allowance fails the rule in every case.
- On the project's own ranges, the low end of Pro ($3.20) passes every limit and the high end ($7.70) fails every limit. The low end of Team ($12.00) passes the two monthly limits and fails the two yearly ones. The high end of Team ($29.00) fails every limit.

**How large the change could be.** These allowances would meet the tightest limit in each case. They are an illustration (researcher's estimate), not a decision. Lead readings stay at 500 and 2,000.

| Case | Shape of a draft | Pro: drafts and messages | Pro: cost (limit $4.08) | Team: drafts and messages | Team: cost (limit $10.54) |
|---|---|---|---|---|---|
| A | One angle | 35 and 70 | $1.40 + $2.38 + $0.15 = $3.93 | 90 and 180 | $3.60 + $6.12 + $0.60 = $10.32 |
| B | One angle | 25 and 50 | $1.60 + $2.20 + $0.15 = $3.95 | 60 and 120 | $3.84 + $5.28 + $0.60 = $9.72 |
| C | One angle | 10 and 20 | $1.84 + $1.88 + $0.15 = $3.87 | 25 and 50 | $4.60 + $4.70 + $0.60 = $9.90 |
| C | With openings | 6 and 20 | $1.86 + $1.88 + $0.15 = $3.89 | 15 and 50 | $4.65 + $4.70 + $0.60 = $9.95 |

So if reasoning is as heavy as in case C and nothing else changes, Pro could include about 10 drafts a month, a quarter of today's 40. A cheaper model or a lower effort setting would raise that. This is why the measurement comes before the plan table is published.

### 8.6 Accounts that do not pay

This cost is not in the tables above, and it matters.

- **Trial.** A new workspace has the full Pro allowance for 21 days. A trial user who uses all of it costs $3.20 to $7.70 once on our estimates, and $15.03 in case C. Automatic drafting is part of the default Assisted level. A trial workspace that connects a lead source can therefore use drafts without anyone asking, up to 3 a day and 32 in the trial.
- **Free plan.** A Free user who uses the whole allowance costs $0.40 to $0.93 a month on our estimates, and $1.87 in case C. Up to 4 of the 5 Free drafts can be automatic.
- **What one payer can carry.** A Pro monthly account with typical use contributes $11.18 to $12.68. That covers 12 to 31 Free users at their limit ($11.18 ÷ $0.93 = 12.0; $12.68 ÷ $0.40 = 31.7).
- **The ratio we should expect.** In section 9, 1.5% to 5% of sign-ups pay. That is 19 to 66 non-paying sign-ups for each payer (100 ÷ 5 − 1 = 19; 100 ÷ 1.5 − 1 = 66). So the plan works only if most free users use little AI, or if the Free and trial allowances are lower than today's. How much free users will use is not measured.
- **A hard stop exists.** Anthropic's "Start" tier pauses API use once $500 has been spent in a month, until the first of the next month or until a higher limit is granted ([Anthropic rate limits](https://platform.claude.com/docs/en/api/rate-limits)). That limits a surprise bill. It would also stop the product's AI for every user. $500 is about 65 trial workspaces at $7.70 each, or about 33 at $15.03. A brand-new account may begin on a lower "Evaluation" tier whose limits are not published. The fact-checker's advice: check the tier after the first purchase, set a lower limit of our own, and ask for a higher tier before launch.

### 8.7 Lifetime value

"Lifetime value" is the contribution one account brings before it cancels.

- **Churn.** Companies whose average account pays under $25 a month keep 41% of monthly-plan customers after a year and 62% of yearly-plan customers ([ChartMogul](https://chartmogul.com/reports/saas-billing-report/)). 41% a year is 0.41^(1/12) = 0.928 a month, so about 7% leave each month. A second ChartMogul benchmark gives a median of 6.0% ([ChartMogul benchmarks](https://chartmogul.com/benchmarks/)). We use 7%.
- **Average life on a monthly plan:** 1 ÷ 0.07 = 14.3 months.

| Plan | Contribution with typical use | Life | Lifetime value (researcher's estimate) |
|---|---|---|---|
| Pro, monthly | $11.18 to $12.68 a month | 14.3 months | $160 to $181 |
| Team, monthly | $26.88 to $32.55 a month | 14.3 months (assumption; no benchmark for team plans) | $384 to $465 |
| Pro, yearly | $105.50 to $123.50 a year | 1 ÷ (1 − 0.62) = 2.63 years | $278 to $325 |

- These may be too high. Phone-app data is worse: for business apps, 61% of monthly subscribers renew the first time, 40% are left after six months, and 40% of yearly subscribers renew ([RevenueCat business apps](https://www.revenuecat.com/state-of-subscription-apps-2026-business)). With a 40% yearly renewal the yearly plan's life is 1 ÷ 0.6 = 1.67 years and its value is $176 to $206.
- AI-native products priced under $50 a month keep only 23% of the revenue of their existing customers, before any upgrades are counted ([ChartMogul](https://chartmogul.com/reports/saas-retention-the-ai-churn-wave/)). That study covers only businesses with more than $250,000 of yearly recurring revenue. It is one more reason not to sell Tapish as an AI product (decision 22).

### 8.8 What we can afford to spend to win a customer

- Rule used here: spend at most one third of lifetime value to win a customer (assumption). The research holds no benchmark for the cost of paid advertising.
- Pro monthly: $160 to $181 ÷ 3 = **$53 to $60** per paying customer.
- A website with a free plan turns 1,000 visitors into 90 sign-ups and 5 paying customers ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). That is 200 visitors for one payer. So we could pay at most $53 ÷ 200 = $0.27 for a visitor.
- Our offer is a free trial with no card followed by a Free plan. For a trial with no card the same report gives 45 sign-ups and 3.6 payers per 1,000 visitors, or 278 visitors for one payer. Then the most we could pay is $53 ÷ 278 = $0.19 for a visitor.
- Visitors from lower-income countries are worth less to us at one price. In phone-app data the share of downloads that pay in India and Southeast Asia is a quarter of North America's (0.7% against 2.8%, [RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). If the same ratio held for website visitors (assumption), such a visitor would be worth at most $0.27 ÷ 4 = $0.07.
- Visitors from paid search also convert worse than visitors from search content: 0.7% become leads against 2.1% (search-snippet only; one agency's sample of about 50 business-software clients, [First Page Sage figures as quoted by Cirrus Insight](https://www.cirrusinsight.com/blog/sales-conversion-rate-benchmarks)).

**Conclusion: growth must be organic.** We can afford about $0.19 to $0.27 for a visitor, and the research has no advertising prices to compare with that. We plan no paid advertising. Growth has to come from search content, communities, referrals and direct contact (section 10). No benchmark exists for how many community members become sign-ups.

### 8.9 Fixed costs in year one

| Item | Cost | Source |
|---|---|---|
| Supabase Pro (database, sign-in, server functions) | $25 a month once the product is live. $300 if live for all 12 months | [Supabase pricing](https://supabase.com/pricing). The free plan pauses a project after about a week without activity. The recommended region is Frankfurt (decision 42) |
| Apple developer membership | $99 a year | [Apple](https://developer.apple.com/help/account/membership/program-enrollment/) |
| Google Play registration | $25 once | [Google](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en) |
| Domain name (.com) | About $11.17 a year | An unofficial tracker of Cloudflare's prices ([tracker](https://cfdomainpricing.com/)); the real price shows at checkout |
| Sending email | $0 on Resend's free plan: 3,000 emails a month and 100 a day. $20 a month on Resend Pro: 50,000 emails a month and no daily limit. We plan on $20 a month, $240 a year | [Resend pricing](https://resend.com/pricing) |
| Everything else | $0 on free plans: web hosting and incoming email (Cloudflare), crash reports (Sentry), usage analytics (PostHog), push notifications (Firebase), uptime checks, build servers (GitHub, Codemagic), RevenueCat | `docs/research/raw/0f_research_hosting-ops.json` and, for RevenueCat, `docs/research/raw/0f_research_payments.json` |
| **Total for year one, with paid email** | **$300 + $99 + $25 + $11.17 + $240 = $675.17, about $675** | |
| Total for year one, if the free email plan is enough | $435.17, about $435 | |

- **Why we plan on paid email.** The product now sends follow-ups, reminders and invoices by itself, and the business side sends its own trial and billing emails (decision 41). A Pro workspace may send up to 100 emails a day, and any workspace up to 20 a day in its first 14 days (server settings in `docs/prd/04_pipeline_clients_followups.md`). One busy Pro workspace, or five new ones, would use the whole daily limit of Resend's free plan. That the free plan will not hold is our assumption; it is not measured. If volume grows much further, Amazon SES costs $0.10 per 1,000 emails (hosting research).
- $675.17 ÷ 12 = $56.26 a month. If the free email plan is enough it is $435.17 ÷ 12 = $36.26. From year two it is $25 + $99 ÷ 12 + $11.17 ÷ 12 = about $34 a month, or about $54 with paid email.
- The hosting research expects $34 to $59 a month at 1,000 users, once some free plans are outgrown: Supabase Pro at $25, and possibly Resend Pro at $20 and a paid Cloudflare plan at $5 (researcher's estimate).
- Not counted: the founder's time, AI (it varies with use), payment fees, and the $15 wire fee on each Paddle payout.
- Not counted: a second Supabase project for testing. Supabase sets the plan per organisation. A second project inside the paid organisation adds at least $10 a month. A project in a separate free organisation costs nothing but pauses when it is quiet (fact-checker's note, [Supabase billing](https://supabase.com/docs/guides/platform/billing-faq)).
- Not confirmed: whether cards issued in Pakistan work for Supabase, Anthropic, Cloudflare, Apple and Resend. Supabase accepts credit cards only and bills in US dollars. Its charges may show as coming from Singapore, so the fact-checker advises telling the bank beforehand, and adds that only the real $25 charge proves the card works. Anthropic sells prepaid credit from $5, which expires after a year and is not refunded. Test each with a small real payment.

### 8.10 How many payers cover the fixed costs

Fixed cost of $675.17 ÷ 12 = $56.26 a month, divided by the typical contribution per account and rounded up to whole accounts:

- Pro monthly: $56.26 ÷ $12.68 = 4.4 and $56.26 ÷ $11.18 = 5.03. **5 to 6 accounts.**
- Team monthly: $56.26 ÷ $32.55 = 1.7 and $56.26 ÷ $26.88 = 2.1. **2 to 3 accounts.**
- If the free email plan is enough ($36.26 a month): $36.26 ÷ $12.68 = 2.9 and $36.26 ÷ $11.18 = 3.2, so 3 to 4 Pro accounts, or 2 Team accounts.
- With a $15 wire every month the fixed cost is ($675.17 + $180) ÷ 12 = $71.26 a month. $71.26 ÷ $12.68 = 5.6 and $71.26 ÷ $11.18 = 6.4, so 6 to 7 Pro accounts.

This covers the bills only. It does not cover AI used by free accounts (section 8.6) or pay the founder anything.

## 9. Revenue scenarios for month 12

Three scenarios, each a **(researcher's estimate)**. They are not forecasts and not promises. They show what follows from a set of inputs. **Plan on the conservative case.** The brief calls the middle case "realistic". We call it "base", because the benchmarks in section 9.6 make it a good outcome and not the expected one.

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Sign-ups in year one | 500 | 1,500 | 5,000 |
| Paying accounts active at month 12 | 6.0 | 28.8 | 200.0 |
| Monthly recurring revenue at month 12 | $82 | $426 | $2,956 |
| Cash collected in the year, after Paddle fees | about $699 | about $3,627 | about $25,190 |
| Left after all costs, before the founder's time | −$529 to −$241 | $1,149 to $2,167 | $16,522 to $21,157 |
| Does revenue cover costs? | Fixed bills from month 9. All costs: not in year one | All costs from month 3 to month 6 | All costs from month 1 to month 2 |

The sections below show every input and every step.

### 9.1 Inputs

| Input | Conservative | Base | Optimistic | Where it comes from |
|---|---|---|---|---|
| Sign-ups in year one | 500 | 1,500 | 5,000 | Our assumption. Nothing in the research measures how many sign-ups a founder with no audience can bring in from other countries. The research's own cases were 3,000, 8,000 and 20,000, and the fact-checker judged 8,000 unsupported. Ours are far lower on purpose |
| Activation: share of sign-ups that add at least one real lead during the trial | 30% | 40% | 50% | Our assumption. The raw files hold no benchmark for it |
| Trial-to-paid: share of activated workspaces that pay within six months | 5% | 6% | 10% | Our assumption, chosen so that the next row can be checked against benchmarks |
| Result: share of all sign-ups that pay | 1.5% | 2.4% | 5.0% | Activation × trial-to-paid. Benchmarks for established products: with a free plan, 3% to 5% is typical and one product in four is below 2.5%; with a free trial and no card, 4% to 6% ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). 3% to 5% is "good" ([Lenny Rachitsky survey](https://www.lennysnewsletter.com/p/what-is-a-good-free-to-paid-conversion)). Business phone apps: median 2.6% of downloads, top quarter above 5.0% ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026-business)) |
| Plan mix: share of payers on Team | 0% | 5% | 5% | Our assumption. The raw files hold no benchmark for team plans |
| Annual share: payers who choose yearly | 35% | 35% | 35% | Loose. 34% of phone-app subscriptions of all kinds are yearly ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)) |
| Monthly churn of monthly payers | 7% | 7% | 7% | Benchmark. Products under $25 a month keep 41% of monthly-plan customers after a year, which is about 7% leaving each month ([ChartMogul](https://chartmogul.com/reports/saas-billing-report/); section 8.7) |
| Churn of yearly payers inside year one | 0% | 0% | 0% | They have paid for the year |
| When payers start | Evenly, one twelfth each month | The same | The same | Our assumption. It is generous: a new product usually starts slowly |
| Share of those who ever paid who are still active at month 12 | 80% | 80% | 80% | (researcher's estimate), shown below |

**Where the 80% comes from.** Yearly payers are all still inside their first year. Monthly payers started evenly through the year and 7% leave each month, so the share still active at month 12 is (1 − 0.93^12) ÷ (12 × 0.07) = 0.692. Then 35% + 65% × 0.692 = 35% + 45% = 80%. Of every 100 who ever paid, 35 are active yearly payers and 45 are active monthly payers.

**Why a cautious reader can accept the conservative case, and where it could still be too high.**

- Its paid share, 1.5%, is below the median of every benchmark above and below the line under which the weakest quarter of free-plan products falls (2.5%).
- 500 sign-ups a year is about 42 a month. That needs about 460 to 930 website visitors a month (section 9.7).
- It could still be too high in two ways. The sign-ups are not evidence: nothing shows the founder can bring in even 42 a month. And if most sign-ups come from lower-income countries, the paid share could be nearer 0.7%, the median for India and Southeast Asia in phone-app data ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). Section 9.7 shows that case.

All benchmark rates come from established products. A new product from a founder with no audience may do worse.

### 9.2 Arithmetic

| Step | Conservative | Base | Optimistic |
|---|---|---|---|
| A. Sign-ups | 500 | 1,500 | 5,000 |
| B. Activated (A × activation) | 150 | 600 | 2,500 |
| C. Ever paid (B × trial-to-paid) | 7.5 | 36.0 | 250.0 |
| D. Of these, Team accounts (C × Team share) | 0 | 1.8 | 12.5 |
| E. Of these, Pro accounts (C − D) | 7.5 | 34.2 | 237.5 |
| F. Accounts active at month 12 (80% of C) | 6.0 | 28.8 | 200.0 |
| G. Pro: yearly payers (35% of E) and monthly payers (45% of E) | 2.625 and 3.375 | 11.97 and 15.39 | 83.125 and 106.875 |
| H. Team: yearly payers (35% of D) and monthly payers (45% of D) | 0 and 0 | 0.63 and 0.81 | 4.375 and 5.625 |
| I. Pro monthly revenue (yearly × $12 + monthly × $15) | $31.50 + $50.63 = $82.13 | $143.64 + $230.85 = $374.49 | $997.50 + $1,603.13 = $2,600.63 |
| J. Team monthly revenue (yearly × $31 + monthly × $39) | $0 | $19.53 + $31.59 = $51.12 | $135.63 + $219.38 = $355.00 |
| **K. Monthly recurring revenue (I + J)** | **$82** | **$426** | **$2,956** |
| L. Paddle fees per month | $5.90 | $29.90 | $207.68 |
| **M. Monthly recurring revenue after fees (K − L)** | **$76** | **$396** | **$2,748** |
| **N. Annual run rate after fees (M × 12)** | **about $915** | **about $4,750** | **about $32,980** |
| O. Annual run rate if every sale went through an app store at 15% (K × 0.85 × 12) | about $840 | about $4,340 | about $30,150 |

- Row L uses the fees from section 7.7. Per month they are $0.642 for a Pro yearly payer ($7.70 ÷ 12), $1.25 for a Pro monthly payer, $1.592 for a Team yearly payer ($19.10 ÷ 12) and $2.45 for a Team monthly payer. Base case: 11.97 × $0.642 + 15.39 × $1.25 + 0.63 × $1.592 + 0.81 × $2.45 = $7.68 + $19.24 + $1.00 + $1.98 = $29.90.
- The real result lies between rows N and O, because some sales go through Paddle and some through the stores.
- AI is not in this table. With typical use, paying accounts cost $6.42 to $15.42 a month in AI at month 12 in the conservative case, $35 to $84 in the base case and $243 to $585 in the optimistic case (active Pro accounts × $1.07 to $2.57, plus active Team accounts × $4.00 to $9.67).

### 9.3 Cash actually collected in year one

The run rate in row N is the speed at the end of the year. The cash collected during the year is lower, because payers arrive gradually.

- A yearly payer pays the whole year on the day they start.
- A monthly payer makes 5.09 payments in the year on average. A payer who starts in month 1 makes up to 12 payments and one who starts in month 12 makes one, and 7% leave each month. The average over the twelve starting months is (1 ÷ 0.07) × (1 − 0.93 × 0.692) = 5.09.

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Pro yearly payers (35% of E × $144) | $378.00 | $1,723.68 | $11,970.00 |
| Pro monthly payers (65% of E × 5.09 × $15) | $372.21 | $1,697.26 | $11,786.53 |
| Team yearly payers (35% of D × $372) | $0 | $234.36 | $1,627.50 |
| Team monthly payers (65% of D × 5.09 × $39) | $0 | $232.26 | $1,612.89 |
| **Cash collected** | **$750** | **$3,888** | **$26,997** |
| Paddle fees on those sales | $51 | $260 | $1,807 |
| **Cash after Paddle fees** | **about $699** | **about $3,627** | **about $25,190** |
| Cash if every sale went through a store at 15% | about $638 | about $3,304 | about $22,947 |

This is probably generous. It assumes payers start evenly through the year. A new product usually grows slowly at first, and people pay some weeks after they sign up, so more of the payers arrive late. If every payer started in the second half of the year, a monthly payer would make 3.12 payments on average in place of 5.09. The conservative case would then collect 2.625 × $144 + 4.875 × 3.12 × $15 = $378 + $228 = $606, or about $567 after Paddle fees in place of $699 (researcher's estimate).

### 9.4 Costs in year one, and what is left

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Cash after Paddle fees | $699 | $3,627 | $25,190 |
| Fixed costs with paid email (section 8.9) | −$675 | −$675 | −$675 |
| Paddle payout wires, four a year at $15 (our assumption) | −$60 | −$60 | −$60 |
| AI for paying accounts, typical use | −$45 to −$108 | −$245 to −$588 | −$1,698 to −$4,083 |
| AI for trials, if the average sign-up uses one tenth of the Pro allowance once: $0.32 to $0.77 each (our assumption) | −$160 to −$385 | −$480 to −$1,155 | −$1,600 to −$3,850 |
| **Left, before the founder's time** | **−$529 to −$241** | **$1,149 to $2,167** | **$16,522 to $21,157** |
| The same, if the free email plan is enough (fixed costs of $435) | −$289 to −$1 | $1,389 to $2,407 | $16,762 to $21,397 |

- **AI for paying accounts.** A yearly payer is active for 6.5 months of the year on average and a monthly payer for 5.09. Conservative case: 2.625 × 6.5 + 4.875 × 5.09 = 17.1 + 24.8 = 41.9 account-months, times $1.07 to $2.57, gives $45 to $108. The other cases are built the same way, with Team account-months at $4.00 to $9.67. Base case: 191.0 Pro account-months and 10.05 Team account-months give 191.0 × $1.07 + 10.05 × $4.00 = $245 to 191.0 × $2.57 + 10.05 × $9.67 = $588. Optimistic case: 1,326.1 and 69.8 account-months give $1,698 to $4,083.
- **AI for trials.** One tenth of the Pro allowance is 4 drafts, 8 assistant messages and 50 lead readings: $0.16 to $0.32, plus $0.16 to $0.40, plus under $0.05.
- AI used by people who stay on the Free plan after the trial is not included. It is not measured.
- **If reasoning is heavy.** In case C of section 8.2 with one angle, one tenth of the Pro allowance costs about $15.03 ÷ 10 = $1.50 per sign-up. In the conservative case that is 500 × $1.50 = $750 for trials alone, more than the $699 collected. In the base case it is 1,500 × $1.50 = $2,250 of the $3,627 collected (researcher's estimate). This is why the AI cost must be measured, and the trial allowance set, before launch.
- **What the year costs if nobody pays.** About $835 to $1,060: $675 of fixed costs plus $160 to $385 of AI for 500 trials. That is the money at risk in the conservative case, apart from the founder's time. It rests on our assumption that a trial uses one tenth of the Pro allowance. Automatic drafting is on by default, so trials may use more. If all 500 trials used the whole allowance, their AI would cost 500 × $3.20 to $7.70 = $1,600 to $3,850 on our estimates. The spending cap for the whole product (decision 19) and a lower trial allowance are the ways to limit this.
- In no case does year one pay the founder a wage.

### 9.5 In which month revenue covers costs

"Revenue" here is monthly recurring revenue after Paddle fees, built up month by month with the same inputs. "All monthly costs" are the fixed bills of $56.26, $5 for wires, AI for paying accounts and AI for that month's trials.

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Revenue at month 3, 6, 9 and 12 | $23, $43, $61, $76 | $120, $224, $315, $396 | $832, $1,553, $2,186, $2,748 |
| All monthly costs at month 12 | $81 to $109 | $136 to $242 | $438 to $967 |
| Revenue first covers the fixed bills | Month 9. Month 5 if the free email plan is enough ($36.26) | Month 2 | Month 1 |
| Revenue first covers all monthly costs | **Not in year one.** At month 12 it is $76 against $81 to $109 | **Month 3 to month 6** | **Month 1 to month 2** |
| Cash collected in the year covers the year's costs | No. Short by $241 to $529 | Yes | Yes |

- Conservative costs at month 12: $56.26 + $5 + (500 ÷ 12) × $0.32 to $0.77 + 6.0 × $1.07 to $2.57 = $56.26 + $5 + $13.33 to $32.08 + $6.42 to $15.42 = $81 to $109.
- In the conservative case, revenue would cover all monthly costs in month 9 only if the free email plan were enough and AI cost were at the low end.
- In the base and optimistic cases, cash collected stays ahead of costs from the first month, because yearly payers pay up front.

### 9.6 How this compares with other subscription apps

- Only 14.7% of business apps reach $1,000 of monthly revenue within two years. Only 1.6% reach $10,000 ([RevenueCat business apps](https://www.revenuecat.com/state-of-subscription-apps-2026-business)).
- One year after launch, the median business app earns about $90 a month. The top quarter earns about $452 or more, and the top tenth about $1,606 or more ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/); chart data as read by the researcher and confirmed by the fact-checker, in `docs/research/raw/0a_verify_headstart.json`). These figures come from RevenueCat's own customers (vendor claim).
- **Our conservative case ($82 a month) is just under the median. Our base case ($426) is just under the top-quarter line, so it is a good outcome and not the expected one. Our optimistic case ($2,956) would put Tapish in the top tenth.**
- The base case stays below $1,000 a month at month 12. Reaching $1,000 a month in the second year would put Tapish among the 14.7%.
- RevenueCat's data is mostly consumer phone apps. Tapish also sells on the web, so the comparison is rough.

### 9.7 What moves these numbers most

- **Sign-ups.** Everything scales with them, and nothing in the research measures them. A site with a free plan turns about 9% of visitors into sign-ups, and a site with a free trial and no card about 4.5% ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). Our offer has both. At 9% the three cases need about 5,600, 16,700 and 55,600 visitors in the year (500 ÷ 0.09, and so on), or about 460, 1,390 and 4,630 a month. At 4.5% they need twice as many.
- **The share that pays.** Each account that ever pays adds 0.35 × $12 + 0.45 × $15 = $10.95 to monthly recurring revenue at month 12. If only 0.7% of 500 sign-ups paid, that would be 3.5 payers and 3.5 × $10.95 = $38 a month, less than half the conservative case.
- **Where sign-ups come from.** At one price, a sign-up from a lower-income country is likely to be worth less (section 7.6). The research cannot say what share of our sign-ups will come from which countries.
- **The yearly share.** The 35% is loose, and yearly payers pay up front. If nobody chose the yearly plan, the conservative case would have 7.5 × 0.692 × $15 = $78 of monthly recurring revenue at month 12 and would collect 7.5 × 5.09 × $15 = $573 in the year, or about $525 after Paddle fees (researcher's estimate).
- **Churn.** If monthly payers leave at the rate of business phone apps (40% left after six months, section 8.7), the share still active at month 12 falls from 80% to about 67%, and conservative revenue falls from $82 to about $68.
- **Team accounts.** In the base case, 1.44 active Team accounts bring $51 of the $426. Without them the base case is $374.
- **The store share.** If every sale went through a store, revenue after fees would be about 8% lower (row O against row N).
- **RevenueCat's fee.** If tracked revenue passes $2,500 a month (possible only in the optimistic case), RevenueCat charges 1% of all of it, web sales included. At $2,956 a month that is about $30.
- **AI cost.** Sections 8.3 and 9.4 show how much heavy reasoning or heavy use changes the result.

## 10. Reaching international customers from Pakistan with little money

**The research does not answer this question.** It was planned for a launch in Pakistan and measured no channel for reaching English-working freelancers in other countries. It gives a few benchmarks, some community sizes that are out of date, one community rule, and several untested suggestions. Everything else in this section is a (proposal, not tested). The week-by-week plan will be written in `docs/LAUNCH_PLAN.md`.

**What the money allows.** We can afford about $0.19 to $0.27 for a visitor (section 8.8), and we plan no paid advertising. The founder's time is the budget. The conservative case needs about 460 to 930 visitors a month (section 9.7).

| Channel | What the raw files hold | Label | How we would use it (proposal, not tested) |
|---|---|---|---|
| Search content and free web tools | Visitors from search content become leads at 2.1%, against 0.7% from paid search ([First Page Sage figures as quoted by Cirrus Insight](https://www.cirrusinsight.com/blog/sales-conversion-rate-benchmarks)). Rivals already do this: Agiled "publishes many competitor reviews so ranks well in search", and the researcher calls this space "crowded with vendor content from GigRadar, UpHunt, SnipeWork and others". The researcher suggests free tools such as a proposal checker and a free invoice generator | The rates are (search-snippet only), from one agency's sample of about 50 business-software clients. The suggestion is untested | Publish plain pages that answer one question each, and one or two free tools that end in "save this to your pipeline". Expect slow results: nothing in the research says how long ranking takes |
| LinkedIn | In a US survey, 51.5% of freelancers find work through LinkedIn-type sites ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)). Visitors from LinkedIn become leads at 2.2% (same search-snippet source). The researcher suggests posts by the founder with real numbers | A survey of one country, and a search-snippet benchmark. The suggestion is untested | Regular posts by the founder about building the product. Freelancers are there to find clients, so whether they notice a tool is unknown |
| Reddit | Sizes: r/forhire 711,000, r/Upwork 204,000, r/agency 105,000, r/Fiverr 82,000, r/Freelancers 78,000 ([GummySearch](https://gummysearch.com/r/Upwork/)), and r/freelance about 687,000 (search text only). r/Upwork bans promotion of outside tools; a tracker says a text mention is tolerated, links are not, and enforcement varies ([tracker, last checked 2026-12-23](https://willitstay.com/r/upwork)). The rules of r/freelance are not confirmed | The sizes are a year or more old and the fact-checker could not verify them. No Reddit page was opened. No benchmark exists for turning community members into sign-ups | Answer questions without links, and read what people complain about. Treat it as a place to learn, not as a source of sign-ups. Never promote in r/Upwork |
| Launch sites: Product Hunt, Indie Hackers, r/SideProject | The researcher names them for a launch. The raw files hold no numbers for them | (proposal, not tested) | One launch on each when the product is ready. Whether their readers include freelancers who need the product is not known |
| YouTube | Upwork's channel has 161,000 subscribers and Fiverr's 84,400 (`docs/research/raw/0bc_research_market-sizing.json`; confirmed by the fact-checker, who adds that subscriber counts are not reach) | Counts only. Nothing on what a small new channel can expect | Short screen recordings of the product doing one job. Low priority until a search page shows demand |
| App stores | The median business app turns 2.6% of downloads into payers ([RevenueCat business apps](https://www.revenuecat.com/state-of-subscription-apps-2026-business)). Web billing brings 4.9% of phone-app subscription revenue in North America and less elsewhere ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). Nothing in the raw files says how many people will find a new app by store search | Benchmark from one vendor's customers | A complete, honest store listing. Store buyers pay through the store at 15% |
| Design partners and referrals | `docs/01_IDEAS.md` sets a test with 30 design partners. The raw files hold nothing on how to find them abroad, and nothing on referral rates | (proposal, not tested) | Find the 30 through the channels above and through the founder's own freelance contacts in any country. Ask each one who else has the problem |
| Paid advertising | The research has no advertising prices. Paid-search visitors convert a third as well as search-content visitors (same search-snippet source) | Not researched | Not planned |
| Cold email or bulk messages to freelancers | Paddle and Polar both ban products for bulk outreach (section 7.7), and the product itself never sends to people who did not write first (decision 40) | Policy facts | Not used. Our own marketing keeps the rule the product keeps |

**What is harder from Pakistan.**

- **No home advantage.** The founder cannot meet these users, speak at their events or join their local groups. The researcher's remark that the first 100 sign-ups could come in 4 to 8 weeks was made for a launch through local groups in Pakistan. It does not apply here, and we have no figure to put in its place.
- **A crowded space.** Reaching freelancers in the United States and Europe "is possible through search content, Product Hunt and LinkedIn, but that space is crowded with vendor content" (researcher's remark in `docs/research/raw/0a_research_idea-leading.json`).
- **The most valuable users are taken.** The researcher notes that agencies "are already locked into GigRadar/Getmany/Vollna workflows".
- **Payment and store accounts.** Paddle approval, Apple enrolment and card payments for our own bills are all unconfirmed for a seller in Pakistan (section 7.7). A launch cannot take money until one payment route works.
- **Support hours.** Users will be in every time zone. Support is a help centre and a contact form (decision 41). Whether that is enough for paying users was not researched; user reviews of other suites complain most about support with no real person (`docs/research/raw/0bc_research_voice-suites.json`).

**What we will measure from the first day** (proposal, not tested): visitors and sign-ups by source and by country, activation, and payment. Section 11.3 sets the numbers that narrow or stop the project. Without these counts the sign-up assumption in section 9 can never be checked.

## 11. Go or no-go

**Decision: go, as a low-cost staged bet.** Decision 3 chose the idea and decisions 36 to 40 set the direction. This section sets the conditions for continuing. The case rests on a small cost, not on strong evidence of demand.

### 11.1 What speaks against going ahead

1. **The advantage of selling at home is gone.** `docs/01_IDEAS.md` gave the founder's reach 5 out of 5 when the first users were to be nearby. It now gives reach 3, and the idea's total falls from 3.75 to 3.45, against 3.20 for the next ideas. The 3 is a judgement, not a measurement. Section 10 found no channel that belongs to us.
2. **There is no first-hand evidence from users.** Nobody was interviewed, in any country. Nobody has said they would pay $15. The reviews we cite were written about other products.
3. **Compliant capture is slower than rivals' feeds.** Scanning tools say they check Upwork every minute. We wait for the user to paste, share or forward. Autopilot does not close that gap, and agencies that want bidding around the clock are not our customers (sections 3.3 and 5.3).
4. **Year-one revenue is small.** The planning case is about $82 a month at month 12 and about $699 collected in the year, $241 to $529 less than the year's costs. Even the base case is about $426 a month (section 9).
5. **The research was done for another plan.** It has no count of the target group and no data on how to reach it (sections 4.5 and 10).
6. **The AI cost is not measured, and automation raises it.** A Pro account at its limit costs $3.20 to $7.70 on our estimates, and $15.03 with heavy reasoning, against $13.75 received. Team is weaker. Today's allowances do not meet the 40% rule. Trials and Free accounts always cost money (section 8).
7. **Payment-provider approval is not certain, and automatic sending makes the question sharper.** The only direct evidence on Paddle is one rejection. Paddle and Polar both restrict outreach products. Apple enrolment and payout from Pakistan are not confirmed (section 7.7).
8. **Automation is not a gap by itself.** The suites already automate workflows, and Agiled sells AI helpers that wait for approval. In the posts we read, users accept AI as a helper and not as a pilot (sections 3.7 and 5.3).
9. **Both halves have free substitutes.** A chatbot and Upwork's own tools draft proposals for free. Free invoice makers send the bill and the reminders (section 5.4).
10. **The marketplaces are shrinking.** Upwork's active clients are down 10% and Fiverr's buyers down 26% in a year (section 3.1).
11. **Customers leave quickly at this price.** About 7% of monthly payers leave each month, and phone-app data is worse (section 8.7).
12. **We are not the cheapest.** Upwex costs $7.99, Workup $9 and Moxie $12. Workup is the closest rival, launched on 2026-12-08, and it is moving (section 5.2).
13. **At one price, fewer people in lower-income countries can pay.** Phone-app data suggests they pay about a quarter as often (section 7.6).

### 11.2 What supports going ahead

1. **The money at risk is small.** Fixed costs are about $435 to $675 in year one, and five or six Pro accounts cover the higher figure. If nobody paid at all, the year would cost about $835 to $1,060 on our assumption about trial use (sections 8.9, 8.10 and 9.4).
2. **The pain is real and repeated.** Finding clients is the top problem in the largest survey we read. A third of US freelancers name clients who stop replying. Each Upwork proposal costs about $1.80 and most get no answer (sections 3.1 and 3.6). The surveys come from Germany and the United States, which are inside the target.
3. **People already pay for tools of this kind.** The vendors that publish a number claim about 168,000 customers between them (vendor claims, section 4.1).
4. **The kind of automation we build is the kind reviewers praise.** Reviewers of HoneyBook and Dubsado name automatic follow-ups, reminders and workflows as time savers. The risky kind, automatic bidding, is the kind we refuse (sections 3.7 and 5.3).
5. **No product we found covers the join** from a lead in any source to a paid invoice, with the routine work done by itself and no action on the user's marketplace account. The search was one day of reading public pages (section 6).
6. **Each paying account is healthy with typical use.** On our estimates a Pro account keeps 75% to 85% of its price and a Team account 69% to 83% (section 8.4).
7. **A narrower product remains if the full one fails.** The pipeline, follow-up and invoice side does not depend on any marketplace, and it uses little AI.
8. **Each stage can end the project cheaply.** The stages below cost time, not money.

### 11.3 Stages, and the numbers that should make the owner narrow or stop

The first threshold comes from `docs/01_IDEAS.md`. The others are **(proposal, not tested)**.

| Stage | What we measure | Continue | Narrow | Stop |
|---|---|---|---|---|
| 1. Design partners. 30 freelancers or small agencies, in any country, use the product for four weeks before public launch | How many still use the pipeline every week after four weeks | 10 or more of 30 | Fewer than 10 of 30 (the rule in `docs/01_IDEAS.md`) | Fewer than 3 of 30. Stop building and ask the 30 why |
| 2. AI cost. Run the evaluation set of decision 46 in Phase 3 | The cost of one draft with all its angles, and of one assistant message, on the model and effort setting whose drafts pass the quality check | A Pro allowance of 20 or more drafts a month fits inside the $4.08 limit of section 8.5 | 10 to 19 drafts fit: publish the lower allowance and say so on the pricing page | Fewer than 10 drafts fit on every model that passes: narrow the product (section 11.4), because AI drafting cannot be part of a $15 plan |
| 3. Payment approval. Apply to Paddle as soon as the site shows the product, prices, terms, privacy and refund pages. Give the true feature list, automatic sending included | Whether Paddle approves a seller from Pakistan and this product | Approved in writing | Rejected: use Polar after it confirms in writing that the product is allowed (decision 12). If both refuse: sell through the app stores only | No route can pay out to the owner's bank. Do not launch paid plans until one can |
| 4. Reach. Count 90 days after public launch | Sign-ups, by source and by country | 125 or more (the pace of the conservative case) | 40 to 124: keep only the one or two sources that produced sign-ups, and aim the product's pages at the kind of freelancer who came | Fewer than 40 in the first 90 days and again in the next 90 |
| 5. First 500 sign-ups. Count 60 days after the 500th sign-up, or 12 months after launch if that comes first | Workspaces that have paid at least once | 12 or more per 500 (2.4%, the base-case rate) | 5 to 11: continue at low cost and test the price and the allowances on the next sign-ups. Fewer than 5 (under 1%): narrow | 0 or 1 payers |
| 6. Paying customers kept. For each monthly payer, look three months after the first payment | Share still paying | 70% or more | 50% to 70%: fix this before looking for more sign-ups. Under 50%: narrow | Still under 50% three months after narrowing |

How the numbers were set:

- **Stage 2.** $4.08 is the tightest 40% limit for Pro (section 8.5). Ten drafts is where the heavy-reasoning case lands. Twenty is half of today's allowance and is our own line.
- **Stage 4.** The conservative case has 500 sign-ups in a year, which is 125 in 90 days. Forty is about a third of that.
- **Stage 5.** With 500 sign-ups, the scenario inputs give 500 × 1.5% = 7.5 payers in the conservative case, 500 × 2.4% = 12 in the base case and 500 × 5.0% = 25 in the optimistic case.
- **Stage 6.** At 7% monthly churn, 0.93³ = 80% of monthly payers remain after three months. Business phone apps keep 61% after the first renewal and 40% after six months (section 8.7). 70% sits between the two.
- **These samples are small.** The difference between 5 and 12 payers can be luck. Treat each number as a signal, and look at why people did or did not pay.

Standing rules, all **(proposal, not tested)**:

- **AI cost.** If AI spending on accounts that do not pay is more than the money collected in a month, lower the trial and Free allowances, switch off automatic drafting for trials, or move drafts to a cheaper model. Decisions 19 and 46 allow all of these from server settings.
- **Money at risk.** If the project has spent $1,100 more than it has collected, stop spending and review. That is just above what the year costs with 500 sign-ups and no payers, on our AI estimates (section 9.4).
- **Automation.** If fewer than one paying workspace in five has switched Autopilot on 60 days after it paid, automatic sending is not what people pay for: stop adding Autopilot features and keep the Assisted level. If a payment provider or the email service warns us about automatic sending, pause it for every workspace at once until the question is settled.

One more trigger from `docs/01_IDEAS.md`: we also narrow if Upwork's general Terms of Service turn out to forbid users from pasting job text they can see into their own tools. Those terms have not been read.

### 11.4 What "narrow" means

The product becomes a pipeline, follow-up and invoice tool for clients the freelancer deals with directly.

- **Kept:** the client pipeline, follow-up reminders and sequences, invoices and payment reminders, with the same automation levels.
- **No further work:** capturing marketplace leads, lead scoring and AI proposal drafting. Marketing stops mentioning marketplaces.
- **Effect on cost:** most of the AI cost in section 8 disappears.
- **Effect on the market:** the target becomes freelancers who find work outside marketplaces. That group was not sized (section 4.5). The narrowed product also competes directly with the suites on their own ground, where Moxie costs $12 and Zoho Invoice is free.

In stage 4, "narrow" has a second meaning: fewer channels and one kind of freelancer, with the product unchanged.

### 11.5 What "stop" means

No new features. The app keeps running for existing users at about $34 to $54 a month, or closes with notice. In both cases the billing promises hold: access until the paid period ends, and data export always available (decision 11).

## 12. Open questions

For the owner:

1. **Will Paddle approve a seller from Pakistan, and a product that sends follow-up emails by rules?** Apply early (stage 3) with the full feature list. Ask Polar in writing whether its bans on "lead generation" and "automated outreach" cover Tapish. Polar would pay in rupees, so also ask the bank and a tax adviser how such a credit is treated.
2. **Does Apple enrolment work from Pakistan, and will Apple pay a Pakistani bank?** Not confirmed. Start enrolment before setting iOS dates.
3. **Do cards issued in Pakistan work for Supabase, Anthropic, the domain, Apple, Google and the email service?** Not confirmed. Test each with a small real payment.
4. **Which model and effort setting will write the drafts, and which allowances follow from the 40% rule?** This needs the measurement in question 8 (stage 2).
5. **Should the trial ask for a card, have a lower AI allowance, or start with automatic drafting off?** No card gives about a third as many payers per visitor, and a full trial costs AI money (sections 7.2 and 8.6).
6. **Who are the 30 design partners, and how will they be found outside Pakistan?** The decision test depends on them.
7. **How many hours a week can the founder give to content and community work?** Section 10 has no paid channel, so reach depends on this.

For a later phase:

8. **What does one draft really cost, with all its angles, its AI changes and its claims checks?** Measure 20 to 50 real job posts on Haiku 5.5, Sonnet 5.6 and Opus 5.6, at low and medium effort, before fixing allowances and prices.
9. **Will freelancers pay $15, and which freelancers?** Not researched. The design partners and the first 500 sign-ups are the test. Ask every design partner what they pay for tools today and what they would pay for this one.
10. **Is $15 right when lead tools with scoring cost $8 to $9, and is $39 right when Workup sells five seats for $19?** Test on the first 500 sign-ups (decision 9).
11. **How many sign-ups can the founder bring in from other countries, and through which channel?** No benchmark exists for turning community members into sign-ups. Track visitors and sign-ups by source and by country from the first day.
12. **How large is the target group?** The research has no count of freelancers and small agencies who work in English, or of freelancers who work outside marketplaces (section 4.5).
13. **From which countries will buyers come, and how can they pay?** Cards, wallets and phone credit by country are not researched. Failed payments cause 31% of Google Play cancellations across all regions (section 7.7). What refunds and chargebacks will cost is not researched either.
14. **Do users want Autopilot, or only Assisted?** The evidence supports automatic follow-ups and reminders. Sending without a tap is not tested with our users, and neither is the name.
15. **Will automatic email reach the inbox?** Delivery from a new sender domain, and whether Resend's free plan is enough, are not researched.
16. **Do Upwork's general Terms of Service allow a user to paste a job post into their own tool? What do Fiverr's rules say?** Neither was read.
17. **How many target users get leads from more than one source, and how many are Fiverr sellers?** Not confirmed. Fiverr sellers do not bid on jobs, so a lead inbox matters less to them.
18. **Do the business suites already allow bank or Payoneer details on an invoice?** Not researched. It decides how much "works in every country" is worth.
19. **What are Workup and Agiled doing?** Re-check their sites each month. Workup's phone app, its automations and any invoice feature would close part of the gap.
20. **Which competitors were missed?** HubSpot's free CRM, Pipedrive, Invoice Ninja, accounting tools, proposal tools and general automation tools were not researched. Zoho Solo may be a closer rival than the Zoho apps in our table (section 5.6).
21. **What tax applies to the owner's income from Paddle and the stores?** The 0.25% and 1% rates in section 7.7 are in the tax authority's rate card. Whether these payouts count as IT export proceeds, and when the tax is final, is not confirmed. Ask a tax adviser.
