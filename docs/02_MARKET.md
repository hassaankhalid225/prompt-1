# Market: trends, size, competitors, pricing and the go or no-go decision

Date: 2026-12-24

Product: Tapish, an app for freelancers and small agencies. It takes a lead from any source, scores it with reasons, helps write an honest proposal, tracks the pipeline and follow-ups, sends a contract for e-signature, and sends the invoice and payment reminders.

This document follows `docs/DECISIONS.md` and cites decisions by number. It builds on `docs/01_IDEAS.md` and `docs/04_PRD.md`.

## 1. Summary and decision

**Decision: go, as a low-cost staged bet.** We build in stages and narrow or stop the project if the numbers in section 10 are missed.

- **Year-one money is small.** In the base case we reach about 43 paying accounts plus 2 Team accounts and about $550 of monthly subscription revenue at month 12. About $4,100 is collected in year one after payment fees. In the conservative case it is about 10 paying accounts, about $106 a month, and about $835 collected (section 9). Plan on the conservative case: it is close to the median business app in RevenueCat's data.
- **The cost of trying is also small.** Fixed costs are about $435 in year one. Three or four Pro accounts at the global price cover them (section 8). The founder's time is the real cost and is not counted.
- **The market is not growing.** Upwork's and Fiverr's marketplaces are shrinking, and Upwork now gives proposal drafting away. That is why the product is a lead-to-paid pipeline for any source and not an Upwork tool (decisions 4 and 5).
- **The gap is real but narrow.** We found no product that takes leads from many sources through to a paid invoice, on a phone, without touching the user's marketplace account, at a low price, in countries where card processors do not work. Every single part of that exists in some other product (sections 5 and 6).
- **The market size is an estimate built on assumptions.** About 1 million reachable seats, and a long-run ceiling of roughly $1 million to $5 million of revenue a year, where the lower end is better supported (section 4). No source measures demand among Pakistani freelancers.
- **Three money risks need attention before launch.** The $6 regional plan loses 13% to payment fees, and a heavy user on it can cost more in AI than they pay. AI used during free trials is a real cost that paying accounts must cover. Paddle may not approve a seller from Pakistan (sections 7 and 8).
- **The AI costs are not measured.** Every AI figure here is an estimate. The fact-checker calls the research's figures a floor, and the real cost could be well above our ranges (section 8.1).

## 2. How to read this

**How the research was done.** All research was done on 2026-12-24 by web search and by opening pages. Nobody was interviewed. The raw output is in `docs/research/raw/` (decision 7). Each research file has a matching fact-check file. Where the fact-checker corrected a claim, this document uses the correction.

**Labels.** The first five are defined in `docs/01_IDEAS.md` section 2. The last three are added here.

- **(vendor claim)**: the number comes from the company itself, or from a company that sells a related product. Nobody independent has checked it.
- **(search-snippet only)**: the page could not be opened. The claim rests on the short text a search engine showed.
- **not confirmed**: we looked and found no reliable source, or sources disagree. Do not rely on it.
- **(researcher's estimate)**: our own arithmetic on sourced numbers.
- **(proposal, not tested)**: our own suggested prices and thresholds.
- **(assumption)**: an input we chose because no source exists. It is the weakest kind of researcher's estimate, so it gets its own label here.
- **not researched**: the research does not cover it. We say so instead of guessing.
- **not documented**: a feature does not appear on the product's pricing or help pages. That is not proof the feature is missing.

**Limits of the evidence.**

- **Pages that could not be opened.** Reddit (login wall, so no thread was read). G2 and Capterra (blocked, so review counts are not printed here). Upwork's help centre and legal pages (blocked; some help articles were read through Upwork's public help-centre API). Fiverr's help centre. Payoneer's pages. FreshBooks' own pricing page. Useme's pricing page.
- **Terms that were not read.** Upwork's general Terms of Service and Fiverr's rules on taking work off the platform.
- **Voices that are missing.** No Pakistani freelancer, agency owner or client was asked anything. No survey of South Asian freelancers about paying for tools was found. Forum voices are missing because Reddit was closed. The surveys we cite come mostly from Germany and from the United States.
- **Benchmarks describe established products.** ChartMogul and the Lenny Rachitsky survey cover web business software. RevenueCat covers mostly consumer phone apps. None describes a first-year product from a solo founder with no audience. Our product sits between the two groups.
- **Company numbers are self-reported.** Customer counts and revenue figures from vendors are labelled (vendor claim).
- **Prices** are as read on 2026-12-24. Several pages showed holiday promotions. We use list prices and note the promotion. App ratings are from the US App Store and US Google Play.
- **Arithmetic is shown** for every derived number. Section 9 keeps fractions of a payer (for example 4.2) so that each step can be checked.

**Terms.**

- **Lead**: a possible job or client, such as a job post, an enquiry email or a referral.
- **Seat**: one person using the product.
- **Monthly recurring revenue**: what all active subscriptions pay in one month. A yearly plan counts as one twelfth of its price.
- **Annual run rate**: monthly recurring revenue times 12. It is a speed, not money in the bank.
- **Churn**: the share of paying accounts that cancel in a period.
- **Contribution**: price minus payment fee minus AI cost, for one paying account.
- **Merchant of record**: a company (Paddle, Polar) that sells to the customer in its own name, handles sales tax and pays us the rest.
- **Regional price**: our lower price for South Asia and Africa (decision 9). "Global" means everywhere else.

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

### 3.4 Business suites raised prices and serve few countries

- HoneyBook raised prices from 2025-02-04. On annual plans the rise was 81% for Starter, 53% for Essentials and 65% for Premium ([price tracker](https://pricingsaas.com/companies/honeybook)). It serves only the US, Canada, the UK and Australia ([HoneyBook pricing](https://www.honeybook.com/pricing)). It cut about 14% of its staff in October 2026 ([Calcalist](https://www.calcalistech.com/ctechnews/article/syg9pbhizx)).
- Bonsai's invoices, proposals and contracts start on its second plan: $25 a month per user, or $19 on annual billing ([Bonsai pricing](https://www.hellobonsai.com/pricing)). Its own payment service works in four countries. Elsewhere it uses Stripe, except in India. PayPal is also offered ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports)).
- Stripe lists 51 countries and regions. Pakistan is not one of them ([Stripe](https://stripe.com/global)). So a suite whose payments run only on Stripe cannot pay out to a freelancer registered in Pakistan. Whether PayPal works for a seller in Pakistan is not confirmed.
- Wave, the free invoicing tool, is open only to businesses in the US and Canada (search-snippet only, [Wave support](https://support.waveapps.com/hc/en-us/articles/27277914806804-Changes-for-Wave-users-outside-the-United-States-and-Canada)). Its [pricing page](https://www.waveapps.com/pricing) shows prices in US and Canadian dollars only.
- Cheap plans cap the number of clients: Plutio's $19 plan allows 9 active clients ([Plutio pricing](https://www.plutio.com/pricing)).
- Fiverr closed its own freelancer suite, Fiverr Workspace, on 2026-03-01 (reported by a competitor, [Plutio blog](https://www.plutio.com/blog/and-co-shutting-down-migration-guide); Fiverr's own page is search-snippet only).

**What it means for us.**

- There is room for a low-priced product in the countries the large suites skip.
- The room is smaller than it looks. Dubsado is sold worldwide, Moxie costs $12, and Zoho Invoice is free. What a freelancer in Pakistan probably cannot get from them is built-in card payment, because Stripe does not serve Pakistan. The other payment routes these suites offer were not confirmed for Pakistan either way. We will not offer card payment either (decision 13). Our answer is an invoice that carries the user's own bank, Payoneer or other payment details.
- Nobody checked which suites let a user put Payoneer or bank details on an invoice. This is not researched.

### 3.5 Pakistan's freelance earnings are growing

- Freelancers in Pakistan earned a record $1.76 billion in the year to June 2026, up 78% from $984 million ([Arab News](https://www.arabnews.pk/node/2651521/pakistan), [The News](https://www.thenews.pk/print/1427151-freelancers-earn-record-1-76bn-in-fy26)). Check: 1.76 ÷ 0.984 = 1.79, so the rounded figures give 79%. Both sources report 78%.
- The IT part was $1.16 billion, up 49.4% from $779.4 million ([TechJuice](https://techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion)). The rest is non-IT work: $592 million, as reported by The News. A year before it was $984 million − $779.4 million = about $205 million (researcher's estimate). That is a rise of about 188%, the fact-checker's figure (592 ÷ 205 = 2.89). The article does not explain the jump. The fact-checker thinks it may partly reflect how payments are labelled or reported, and not new work; that is an inference, not a sourced fact. The jump needs explaining before the total is used to count active freelancers.
- October 2026 was a record month at $210 million, up 53% (search-snippet only, [Radio Pakistan](https://radio.gov.pk/18-11-2026/freelancers-earned-record-210m-in-exports-last-month-khurram)).
- Registrations with the Pakistan Software Export Board reached 35,300 in October 2026, against 19,699 a year before ([TechJuice](https://techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion)).
- The often-quoted "2.5 to 3 million freelancers" has no stated method. It is not confirmed and we do not use it.
- A LUMS study of more than 16,000 Pakistani profiles on Upwork and Freelancer.com found listed hourly rates of about $19 for men and $16 for women, and median total earnings in Karachi of about $1,700 ([LUMS](https://mhrc.lums.edu.pk/skills-cities-and-gender-what-affects-freelance-earnings-pakistan)). These are listed rates and lifetime totals, not yearly income.
- Blogs say Fiverr is the most used marketplace in Pakistan. This is not confirmed. It matters because Fiverr sellers do not bid on jobs, so a lead inbox is worth less to them.

**What it means for us.**

- Reported earnings of the people the founder can reach in Urdu are growing fast. The IT part alone rose 49%. That is the best trend in this document, with the open question above about the non-IT jump.
- Growth in earnings does not show that these freelancers will pay for a tool. No source measures that (section 4).
- Typical earnings in the one study we have look low. The regional price must stay low, and that makes the money per account thin (section 8).

### 3.6 The problems are common, but the surveys are not from Pakistan

- In a survey of 5,412 freelancers, 62% named winning clients as their biggest challenge. 83% of the respondents are in Germany, and most are IT and consulting contractors ([summary of the freelancermap study](https://freelancing.eu/news/freelancer-study-2026-report/)).
- In a US survey of 2,250 workers, 33.1% named possible clients who stop replying as a problem in finding freelance work, and 25.8% named getting paid on time. Freelancers find work through LinkedIn-type sites (51.5%), word of mouth (49.7%), job boards (47.4%) and marketplaces (21.5%) ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)). These are the figures in the page's charts. Its text gives 49.5% for word of mouth and 26.3% for getting paid on time.
- 85% of freelancers have invoices paid late at least some of the time. The sample size is not stated (vendor claim, [Remote](https://remote.com/blog/contractor-management/reversing-late-payment-culture)).

**What it means for us.** Finding work, chasing replies and chasing payment are repeated problems. In the US survey only about one freelancer in five named marketplaces as a way of finding work. That supports taking leads from any source. Whether the same holds in Pakistan is not researched.

## 4. Market size, built from the bottom up

We count people who could use the product, then ask what share might pay. Every input is labelled.

### 4.1 Reachable segments, in seats

| Segment | Seats | How the number is built | Label |
|---|---|---|---|
| a. Freelancers who earn on Upwork | About 570,000 | Upwork last gave a count for the year to June 2018: about 375,000 freelancers worked with 475,000 clients ([Upwork S-1](https://www.sec.gov/Archives/edgar/data/0001627475/000119312518267594/d575528ds1.htm)). 375,000 ÷ 475,000 = 0.79 freelancers per client. 0.79 × 717,000 clients today = 566,000 | (researcher's estimate) on an (assumption) that the 2018 ratio still holds. It has probably moved |
| b. Accounts that send at least one Upwork proposal a year but may not win | 1.0 to 1.5 million | No source | (assumption) |
| c. Freelancers in Pakistan who earn in a year | 290,000 to 490,000; we use 400,000 | $1.76 billion ÷ ($500 × 12) = 293,000. $1.76 billion ÷ ($300 × 12) = 489,000 | (researcher's estimate) on an (assumption) that an active earner makes $300 to $500 a month. Overlaps with a |
| d. Freelancers in India, Bangladesh, the Philippines, Nigeria and Egypt who earn on marketplaces | 0.5 to 1.0 million together | No reliable count exists. India's 12 million "gig workers" are mostly drivers and delivery riders ([Xflow](https://www.xflowpay.com/blog/gig-economy-india-statistics)). Bangladesh's figures date from 2017 (search-snippet only, [The Daily Star](https://www.thedailystar.net/node/3543351)) | (assumption) |
| e. Fiverr and Freelancer.com sellers | Not counted | Neither company publishes a count of active sellers. Heavy overlap with a | Not usable |
| f. Small agencies of 2 to 10 people that bid on marketplaces | 20,000 to 50,000 agencies | No count exists | (assumption) |
| g. Freelancers who find work only outside marketplaces | Not counted | Not researched | Not researched |

A weak floor for segment a: Upwork's chief executive spoke of "350,000 AI experts" who worked with clients in the last year ([earnings call transcript](https://www.fool.com/earnings/call-transcripts/2026/02/09/upwork-upwk-q4-2025-earnings-call-transcript)). It is a spoken remark with no definition.

Segment g matters. Our product takes leads from any source, and the US survey in section 3.6 suggests most freelancers find work outside marketplaces. The research sized only marketplace freelancers. So the count below may miss a large group, and that group is the one the narrowed product in section 10 would serve.

### 4.2 Figures we do not use

The fact-checkers found these unsupported. They are left out on purpose.

- "Connects and memberships earn Upwork about $115 million a year." Upwork publishes no such figure.
- "Fiverr has 380,000 sellers." The cited page has no seller count.
- "38% of skilled workers freelance" from a 2026 Upwork study. The cited page does not support it.
- Registered-user totals: Freelancer.com's "more than 90 million registered users" ([half-year results](https://announcements.asx.com.au/asxpdf/20260728/pdf/0723ml7wxlkc9l.pdf)), "18 million Upwork freelancers", and "2.5 to 3 million Pakistani freelancers". A registered account is not an active user. These are not usable as market size.
- The share of freelancers who work "through an agency model" from an Upwork survey. Its groups overlap and add to more than 100%, so it cannot size agencies.

For scale only: the World Bank estimated 154 million to 435 million online gig workers worldwide in 2023 ([Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/world-bank-estimates-there-are-435-million-online-gig-workers-globally)). That is not our market.

### 4.3 Serviceable market

**About 1.0 million seats, with a range of 0.7 to 1.5 million (assumption).** This is segments a to f after removing overlap. The fact-checker's verdict: it rests on three stacked assumptions with no source. Treat it as an order of magnitude.

Average list price per seat per year, using decision 9 prices, 35% of payers on yearly plans (assumption, section 9) and 60% of seats on the regional price (assumption):

- Regional Pro: 65% × ($6 × 12) + 35% × $58 = $46.80 + $20.30 = $67.10
- Global Pro: 65% × ($15 × 12) + 35% × $144 = $117.00 + $50.40 = $167.40
- Blend: 60% × $67.10 + 40% × $167.40 = $40.26 + $66.96 = $107.22, about $107

If every seat paid, that would be 1.0 million × $107 = $107 million a year. Nobody should plan on that. It only shows the scale.

### 4.4 A realistic paid share

- The researcher assumed 2% to 5% of seats would pay for a tool like this (assumption). That gives 20,000 to 50,000 paying accounts and 1.0 million × 2% × $107 = $2.1 million to 1.0 million × 5% × $107 = $5.4 million a year.
- A cross-check points lower. GigRadar and Vollna, the two best-known Upwork lead tools, claim about 3,000 and 4,500 customers (vendor claims, [GigRadar pricing](https://gigradar.io/pricing), [Vollna pricing](https://www.vollna.com/pricing)). 7,500 ÷ 570,000 = 1.3%. The fact-checker says to treat 1.3% as a ceiling: GigRadar's own page cites 2,679 subscriptions, and Vollna's 33,241 proposals in 30 days suggest only a few hundred heavy accounts.
- At 1%: 1.0 million × 1% × $107 = $1.07 million a year.

### 4.5 Long-run ceiling

**About $1 million to $5 million of yearly revenue after three to five years (researcher's estimate). The lower end is better supported.** This is a ceiling for the whole category of tool at our prices, not a forecast for Tapish.

Two smaller cuts of the same arithmetic:

- Pakistan alone: 400,000 × 1% × $67.10 = $268,000 to 400,000 × 2% × $67.10 = $537,000 a year, from 4,000 to 8,000 paying accounts.
- Agencies alone: 20,000 × 2% × ($39 × 12) = $187,000 to 50,000 × 2% × $468 = $468,000 a year, from 400 to 1,000 Team accounts.

### 4.6 What nobody has measured

**No source measures demand among Pakistani freelancers.** We found no survey, no review and no pricing test that shows whether they will pay for a tool like this, or how much. The $6 price and the regional conversion rates in section 9 are untested. How South Asian freelancers would pay (cards, wallets, phone credit) is not researched. The design-partner test in section 10 is the first real evidence we will get.

## 5. Competitors

Prices are as read on 2026-12-24, in US dollars, for monthly billing unless stated. "Not documented" means the feature is not on the pricing or help pages we read. App ratings are from the US App Store and US Google Play, read on 2026-12-24 and re-checked by the fact-checker. Full notes for every product, with a link to each store listing, are in `docs/research/raw/0bc_research_competitors-suites.json` and `docs/research/raw/0bc_research_competitors-leadtools.json`.

### 5.1 Group one: business suites

These products start after the lead exists. They handle proposals, contracts, invoices and payment.

| Product | What it does | Price as read | Countries or limits | Phone app | Where it is strong | Where it is weak for our user |
|---|---|---|---|---|---|---|
| [HoneyBook](https://www.honeybook.com/pricing) | Lead forms, pipeline, proposals, contracts, invoices with built-in payments, scheduler, automations, AI helpers | $36, $59, $129. A promotion of 15% to 35% off annual plans was showing and is not used here | US, Canada, UK and Australia only | iOS 4.77 from 16,451 ratings. Android 4.4 | The most mature product. Built-in payments. Finds leads in the user's Gmail | Not sold in Pakistan or most other countries. Its [Gmail lead finder](https://help.honeybook.com/en/articles/10412831-use-gmail-suggestions-to-import-leads-and-projects) names wedding and event marketplaces. Freelance marketplaces are not documented there. A lead score with visible reasons is [not documented](https://help.honeybook.com/en/articles/6613042-understanding-priority-lead-insights) |
| [Dubsado](https://www.dubsado.com/pricing) | Forms, proposals, contracts, invoices, workflows, client portal | Starter $35 a month or $335 a year. Premier $55 or $525. Monthly figures come from a [price tracker](https://pricingsaas.com/companies/dubsado) | Sold worldwide. Its own payments work in about 37 to 40 countries (search-snippet only) | iOS 4.82 from 599 ratings. Android 4.4 from 80 | Deep workflow automation. 21-day trial with no card | Price. Reviews say setup takes long (search-snippet only). Marketplace lead intake is not documented |
| [Bonsai](https://www.hellobonsai.com/pricing), owned by Zoom | Contacts, proposals, contracts, invoices, time tracking, projects, client portal | Per user: $15, $25, $39, $59 ($9, $19, $29, $49 on annual billing). Invoices, proposals and contracts start on the $25 plan | Its own payments: US, Canada, UK, Australia. Elsewhere Stripe, except India. PayPal is also offered ([Bonsai help](https://help.hellobonsai.com/en/articles/1867512-integrated-payment-methods-bonsai-supports)) | iOS 4.29 from 311 ratings. Android 4.0 from 108 | Broad suite. Zoom's reach | The real entry price is $19 to $25 per user. The deals pipeline starts at $39. Seven-day trial. Its own payments and Stripe do not cover Pakistan. Whether its PayPal option works for a seller in Pakistan is not confirmed |
| [Moxie](https://www.withmoxie.com/pricing) | Full suite: pipeline, proposals, contracts, invoices, time tracking, client portal | $12, $25, $40 ($10, $20, $32 on annual billing). The $40 plan covers up to 5 people | Payments through Stripe and PayPal | iOS 4.57 from 21 ratings. Android 4.0 from 31 | The closest suite on price. The whole suite from $12 | Marketplace lead intake and a lead score with reasons are not documented. Few app ratings. Payments need Stripe or PayPal |
| [Plutio](https://www.plutio.com/pricing) | Projects, proposals, contracts, invoices, portal, automations, own-brand option | $19 (9 active clients), $49, $199 | "100+ countries" (vendor claim). Payment providers not confirmed | iOS 3.54 from 39 ratings. Android 4.2 from 50 | Depth and own-brand portal | Client cap on the cheapest plan. Low iOS rating. Lead intake from outside is not documented |
| [Bloom](https://bloom.io/pricing) | Contacts, booking, invoices, contracts and galleries, built for creatives, photographers first | List $20, $40, $76. A 50% promotion showed $10, $20, $38 | Payment countries not found. Platform fees on top of the card fee | iOS 3.66 from 41 ratings. [Android 2.9 from 49](https://play.google.com/store/apps/details?id=io.bloom&hl=en_US&gl=US) | Strong fit for photographers | Built around photography. Low app ratings. Extra platform fees |
| [Indy](https://weareindy.com/pricing) | Proposals, contracts, invoices, contacts, tasks, time tracking | Free: 3 proposals, 3 contracts, 3 invoices and 3 clients a month. Pro $25 ($12.50 a month when paid for two years) | Payments through Stripe and PayPal | No app found in store searches (not confirmed) | A usable free plan | No phone app found. Lead intake and scoring are not documented. The trial moves the user onto the paid plan unless they cancel |
| [Paymo](https://www.paymoapp.com/pricing/) | Projects, time tracking, invoices | Free. Then $9.90, $15.90, $23.90 per user ($5.90, $10.90, $16.90 on annual billing) | Sold worldwide. The Solo plan is capped at 3 clients | iOS 4.33 from 60 ratings. Android 3.9 from 206 | Time and project tracking | A sales pipeline is not documented. Client cap on the low plan |
| [Zoho Bigin](https://www.bigin.com/pricing.html) with [Zoho Invoice](https://www.zoho.com/invoice/pricing/) | A pipeline app plus a free invoicing app. They are two separate apps | Bigin: free, then $9, $15, $21 per user. Zoho Invoice: free (2 users, 500 invoices a year, Zoho branding) | Pakistan is not a named edition; a global edition exists. Whether any payment provider pays out in Pakistan is not confirmed | Zoho Invoice: iOS 4.86 from 15,595 ratings, Android 4.8. Bigin: iOS 4.75, Android 4.7 | Free or cheap, with highly rated phone apps | Two apps that the user must join by hand. Proposal drafting and marketplace lead intake are not documented |
| [Agiled](https://agiled.app/pricing) | Contacts, deals, projects, invoices, portal, and AI helpers that ask for approval before acting | $24, $59, $99, $199 a month, billed yearly | Countries not checked. It appears to be built by a company in Pakistan (ZTABS (Private) Limited; an Abbottabad address appears in App Store listing text, search-snippet only) | iOS 1.8 from 5 ratings | A broad suite that appears to come from a builder in Pakistan. AI helpers wait for approval | Starts at $24 on yearly billing. Weak phone app. Marketplace intake is not documented |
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
| [SnipeWork](https://snipework.com/pricing) | Upwork alerts through Telegram, AI proposals, optional automatic sending | Free with a 60-minute delay. Then $15, $29, $59 ($115, $229, $469 a year). Applies a regional price at checkout | Upwork only. Says it uses the official API; no proof shown | None mentioned; uses Telegram, Slack and Discord | Fast alerts. Regional pricing already in place | One marketplace. The top plan sends proposals fully automatically |
| [GetMany](https://getmany.com/pricing) | Upwork bidding platform for agencies with its own "Upwork CRM" and a shared inbox | $149. Then $349, $499, $1,200 on six-month terms | Upwork only. For agencies | Claimed on higher plans (vendor claim); no store listing found | Hands-off bidding plus a pipeline. "300+ agencies" (vendor claim) | Agency price. One marketplace |
| [Lancer](https://lancer.app/pricing) | Applies to Upwork jobs automatically. Lists an "Integrated CRM & Sales Pipeline" and a unified inbox | $149 a month or $299 a quarter for 15 leads a quarter, then $19 a lead. $499 a month or $999 a quarter unlimited | Upwork only | None mentioned | Pay per lead | Agency price. One marketplace. Sends proposals automatically |
| [Workup](https://useworkup.com/pricing) | One inbox for leads from several sources with duplicates removed, a weighted score with pass or fail checks, proposals drafted only from the user's profile, a pipeline with win rates by source | Free. Pro $9 a month or $90 a year. Unlimited $19 a month or $190 a year with 5 seats | Live since 2026-12-08 ([Workup home page](https://useworkup.com/)). Upwork listed as "Official API, needs setup", plus a browser extension that reads a job page the user opens | Marked "Soon" | The closest product to ours on the lead side, at a lower price | Phone app and automations marked "Soon". Invoices, contracts and a client portal are not documented |
| [LeadLoq](https://leadloq.com/) | A simple pipeline: leads from email, X direct messages, forms and LinkedIn on one board, with follow-up reminders after 3, 7 and 14 days | Free up to 25 active leads. Then EUR 9 a month or EUR 79 a year | Web only | None | Simple and cheap | Intake of job posts, scoring, proposals and invoices are not documented |

Other tools read: JobAlerts.dev ($20 and $75, [site](https://jobalerts.dev/)), SolidGigs (hand-picked leads from $29 a month billed yearly, [pricing](https://solidgigs.com/pricing)), Contra (free, Pro $29; contracts and invoices inside its own network, [pricing](https://contra.com/pricing)), LinkedIn Sales Navigator ($119.99 a month, [plans](https://business.linkedin.com/sell/sales-navigator/compare-plans)) and Freelancer.com memberships ($4.99 to $99, [membership page](https://www.freelancer.com/membership)).

### 5.3 Free substitutes

| Substitute | What it covers | Price as read | What it does not do |
|---|---|---|---|
| A spreadsheet, or a Notion or ClickUp template, with ChatGPT or Claude | The user pastes a job post and their profile and gets a draft. The sheet tracks leads | ChatGPT: free, Go $8, Plus $20 ([pricing](https://chatgpt.com/pricing)). Claude: free, Pro $20 or $17 a month paid yearly ([pricing](https://claude.com/pricing)). [Notion](https://www.notion.com/pricing) and [ClickUp](https://clickup.com/pricing) have free plans | No reminders that fire by themselves. No sending, signing or collecting. Nothing ties the lead to the proposal and the invoice |
| Upwork's own tools | Job search and alerts, Uma drafts (about 10 messages a week for free members), the free AI connector | Free. The paid membership is $19.99 a month (search-snippet only; its benefits are on [Upwork help](https://support.upwork.com/hc/en-us/articles/211062888-What-is-Freelancer-Plus)) | Upwork leads only. No pipeline across sources. No contracts or invoices for clients outside Upwork |
| Free invoice makers | Invoices and, in some, payment requests | [Zoho Invoice](https://www.zoho.com/invoice/pricing/) free plan; it lists estimates, a client portal, payment reminders and a phone app (search-snippet only, [Zoho features](https://www.zoho.com/invoice/features/)). Payoneer's invoice builder with "Request a payment" (search-snippet only, [Payoneer](https://www.payoneer.com/resources/invoice-payment/)). Free plans from [Indy](https://weareindy.com/pricing), [Bookipi](https://bookipi.com/pricing/) and [Kosmo](https://www.joinkosmo.com/). [Wave](https://www.waveapps.com/pricing) in the US and Canada | No leads, scoring or proposals. No link back to where the client came from |

**What this means.** Both halves of our product have a free substitute. Our Free plan must be better than "a sheet, a chatbot and a free invoice maker" at the one thing those cannot do: keep one record from the first lead to the paid invoice. Reminders alone are not the difference, because free invoice makers already send payment reminders.

### 5.4 What the fact-checkers changed

- **"Missing" became "not documented".** Every missing feature in the research was inferred from pricing and help pages. We do not claim a rival lacks a feature.
- **Pipelines and follow-ups already exist in lead tools.** GigRadar, Lancer and GetMany have them. They are Upwork-only and priced for agencies.
- **Job scoring already exists.** Upwex, GigUp, UpHunt and Vollna score jobs. GigUp and UpHunt show their reasons, and Upwex shows warning signs. Scoring with reasons is not unique to us.
- **Workup is the closest newcomer.** It launched two weeks before this research with a multi-source inbox, scoring, profile-based proposals and a pipeline for $9.
- **Agiled appears to be built in Pakistan.** It is a local competitor. Its blog is also the source of several negative claims about other suites, so those claims are not repeated here.
- **Review counts are not printed.** G2 and Capterra could not be opened, and counts seen in search text disagreed with each other.
- **Fiverr Workspace's closure is not an opening.** It closed nearly ten months ago, and Fiverr offered its members a free year of HoneyBook (search-snippet only; closure reported by the [Plutio blog](https://www.plutio.com/blog/and-co-shutting-down-migration-guide)).
- **A multi-source lead tool seems to have sold poorly.** Lead To Client offered a $149 lifetime deal that closed on 2026-12-16. Its page still showed "10 of 10 left" afterwards ([Lead To Client](https://leadtoclient.app/)). The fact-checker reads this as a sign that multi-source lead tools are hard to sell.
- **Unsourced vendor statistics are left out**, such as claims about ban rates and average wasted spend.

### 5.5 Not covered

The research did not cover HubSpot's free CRM, Pipedrive, Invoice Ninja, accounting tools (QuickBooks, Xero, Zoho Books) or proposal tools (PandaDoc, Proposify). The fact-checker notes that mainstream CRMs already include lead scoring. Small Upwork extensions seen in 2026 roundups, such as UpCat and Freelancer Suite, were not priced or sized. Free or cheap invoicing and client tools that are popular in South Asia were not examined. These are not researched.

Zoho Solo needs a closer look. The fact-checker calls it a nearer comparison than Bigin with Zoho Invoice: a phone-first app for one person with contacts, tasks, expenses and invoices, and a free plan ([Zoho Solo pricing](https://www.zoho.com/solo/pricing.html)). Its price (reported as $9.99 a month at launch) and whether it is sold outside the US and Canada are not confirmed.

## 6. The gap

**The gap in one sentence:** we found no product that takes leads from many sources, scores them with reasons, and carries the same record through proposal, follow-up, contract and invoice to payment, in a phone-first app at $6 to $15 a month that never touches the user's marketplace account and works where card processors do not.

It is narrower than it first looks, because every part already exists: Upwex, GigUp, UpHunt and Vollna score jobs, GigRadar, Lancer and GetMany have pipelines and follow-ups, Moxie sells a whole business suite for $12, and Workup already joins a multi-source inbox to scoring, proposals and a pipeline for $9. Free tools cover both ends: a chatbot drafts the proposal and a free invoice maker sends the bill. So the gap is the join between the parts, for users the others skip, and not any single feature. What makes it defensible is six things that no rival offers together today: many sources in one place, the whole path to a paid invoice, phone first, safe for the user's marketplace account, working where card processors do not, and a low price.

**The six parts in detail.**

| Part | Why it holds today | What would erase it |
|---|---|---|
| Many sources in one place | The lead tools in section 5.2 work on Upwork only or mainly, except Workup and LeadLoq. The suites take leads from their own forms | Workup grows. A suite adds paste and email intake |
| The whole path to a paid invoice | The lead tools document no contracts or invoices. Workup documents no invoices, contracts or portal. Suites start after the lead. For marketplace clients the path is limited by marketplace rules (see below the table) | Workup adds invoices. Moxie adds lead intake |
| Phone first | No lead tool was found with an app in the stores. Workup's is marked "Soon". No app was found for Indy | Workup ships its app |
| Safe for the user's marketplace account | No extension, no marketplace API, no fetching of marketplace pages (decision 5). Upwork's policy names extensions and scripts as bots | Nothing technical. It is a promise we must keep |
| Works where card processors do not | We never handle client money (decision 13). Invoices carry the user's own bank or Payoneer details. The built-in payments we checked depend mainly on Stripe, which does not serve Pakistan | A suite adds plain bank-detail invoices. Whether some already do is not researched |
| Low price | $6 regional and $15 global against $129 or more for agency lead tools and $19 to $36 for most suites | Already under pressure: Upwex $7.99, Workup $9, Moxie $12 |

**A limit on "the whole path".** For a client found on a marketplace, the marketplace's rules limit the last steps.

- Upwork treats sharing contact details before a contract starts as "circumvention", which can close the account ([Upwork help](https://support.upwork.com/hc/en-us/articles/360052511133-Circumvention-and-why-it-s-against-the-rules)). Work and payment must stay on Upwork for two years unless a Conversion Fee is paid: 13.5% of the hourly rate times 2,080 hours. In Upwork's own example, $30 an hour gives $8,424 ([Upwork help](https://support.upwork.com/hc/en-us/articles/360043723533-What-is-the-Upwork-Conversion-Fee)).
- Freelancer.com lists a penalty of 30% of the maximum project budget for dealing off the platform ([Freelancer.com fees](https://www.freelancer.com/feesandcharges)).
- Fiverr's rule was not read.

So the path runs to a paid invoice for direct clients. For marketplace clients, the marketplace's rules decide whether contact and payment may leave the platform. The app shows the rule and asks the user to confirm before it helps with an email, invoice or portal for such a client (decisions 16 and 34). Our public pages must not suggest taking marketplace clients off the platform.

None of these is hard to copy. The defence is focus on a user the larger products skip, and the founder's reach among Urdu-speaking freelancers. That reach has not been measured.

**Where competitors are ahead, and where we will not compete.**

- **Built-in card payments.** HoneyBook, Bonsai and Dubsado collect the money inside the product. We will not hold or process client money (decision 13).
- **Hands-off bidding.** GigRadar, GetMany, Vollna, Lancer and UpHunt send proposals for the user. We never submit a bid automatically (hard product rule in `CLAUDE.md`). Agencies that want bidding around the clock will stay with those tools.
- **Deep automation.** Dubsado and SuiteDash offer long multi-step workflows. We offer simple automations on paid plans.
- **Own-brand (white-label) portals.** Plutio and SuiteDash let an agency present the whole product as its own. We offer the user's logo and colours on client pages only.
- **Speed of capture.** Scanning tools say they check Upwork every minute (vendor claim, section 3.3). Our capture by paste, share and forward is slower.

## 7. Pricing

All of our prices are **(proposal, not tested)**. Decision 9 calls them assumptions to test on the first 500 sign-ups.

### 7.1 Our plans

This is the plan table from `docs/04_PRD.md` Part 1 section 4, with the prices of decision 9.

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

- The yearly price is 20% lower than twelve monthly payments: $144 ÷ ($15 × 12) = 0.80.
- The regional price is 60% lower than the global price: $6 ÷ $15 = 0.40.
- A limit never deletes or hides data. When a paid plan ends, nothing is deleted. The AI limits are server settings and can change without a new app release. The lead score does not use the AI limit (`docs/04_PRD.md`).

### 7.2 The trial

Every new workspace gets all Pro features for 21 days with no card, then moves to Free by itself (decision 10).

- The reason in decision 10: trials of 17 to 32 days convert best, and no card means no surprise charge.
- The evidence: in RevenueCat's data, 42.5% of users who started a 17 to 32 day trial went on to pay, against 25.5% for trials of under four days ([RevenueCat blog](https://www.revenuecat.com/blog/growth/subscription-app-trends-benchmarks-2026), [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/)). This is a correlation in one vendor's data on phone apps, and it counts only users who started a trial.
- The cost of "no card": per 1,000 website visitors, a free trial without a card gives 45 sign-ups and 3.6 paying customers. A trial that asks for a card gives 35 sign-ups and 10.5 paying customers ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). So asking for a card gives about three times as many payers. We choose no card for trust, and we should know what it costs.
- A trial with full Pro limits also costs AI money for people who never pay (section 8.4).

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
| **Tapish Pro (proposal, not tested)** | **$15** | **$12** | Regional: $6, or $4.83 on yearly |
| **Tapish Team, 5 seats (proposal, not tested)** | **$39** | **$31** | Regional: $15, or $12 on yearly |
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

Links for products without one here are in sections 5.1 to 5.3.

### 7.5 Why we chose these prices

- **Pro at $15** sits between Moxie ($12) and the group at $19 to $25: Plutio, Harlow, Clientjoy, Bloom, Indy and Bonsai's real entry plan (decision 9).
- **Team at $39 for five people** is just under Moxie's $40 for five. It is far under per-user suites (Bonsai: 5 × $25 = $125) and agency lead tools ($129 and up).
- **Yearly at 20% off** is inside what rivals do. Moxie: $10 ÷ $12 = 17% off. Dubsado: $335 ÷ ($35 × 12) = 20% off. Bonsai: $9 ÷ $15 = 40% off.
- **Regional at 60% off** is meant to match local buying power. One rival, SnipeWork, already sets a regional price at checkout.
- **A Free plan** is needed because the substitutes are free (section 5.3).

### 7.6 Evidence that argues against these prices

- **Lead tools with scoring cost $8 to $9.** Upwex, Workup and GigUp are all below $10. A user who compares us with those sees $15 as the dearer choice. The first research pass on this idea suggested about $6 to $9 for individuals and $19 to $29 for agencies (`docs/research/raw/0a_research_idea-leading.json`).
- **Workup sells five seats for $19.** Our Team plan is $39.
- **The 60% regional discount is not well supported.** Decision 9 says the discount "matches purchasing-power practice". The page behind that shows demonstration values, not measured ones: 50% off for India, 50% for Nigeria (60% in a second example), 40% for Indonesia and 21% for Brazil. Pakistan is not on the page, and no measured gain in sales is published ([ParityDeals](https://www.paritydeals.com/solution/saas), vendor claim). Our 60% equals the deepest example on that page. Nothing there supports it for Pakistan.
- **The $6 monthly plan is heavy on fees** (section 7.7) and can lose money on a heavy user (section 8.3).
- **Nobody has asked the buyers.** No evidence exists on what freelancers in Pakistan will pay (section 4.6).

### 7.7 Payment-provider facts that shape pricing

**Web sales through Paddle** (first choice, decision 12). Paddle charges 5% plus 50 cents per sale, with no monthly fee. For products under $10 it asks sellers to contact it for a custom rate ([Paddle pricing](https://www.paddle.com/pricing)).

| Plan price | Paddle fee | Fee as a share of the price |
|---|---|---|
| $6 (regional Pro, monthly) | $6 × 5% + $0.50 = $0.80 | 13.3% |
| $15 (Pro monthly; regional Team monthly) | $0.75 + $0.50 = $1.25 | 8.3% |
| $39 (Team monthly) | $1.95 + $0.50 = $2.45 | 6.3% |
| $58 (regional Pro, yearly) | $2.90 + $0.50 = $3.40 | 5.9% |
| $144 (Pro yearly; regional Team yearly) | $7.20 + $0.50 = $7.70 | 5.3% |
| $372 (Team yearly) | $18.60 + $0.50 = $19.10 | 5.1% |

**Why very low prices are fee-heavy.** The 50 cents is fixed. On a $6 sale it is 8.3% of the price by itself. On a $144 sale it is 0.3%.

**Getting the money to Pakistan.**

- Paddle pays out monthly once the balance reaches $100, by bank wire or Payoneer ([Paddle payouts](https://www.paddle.com/help/manage/get-paid/when-and-how-do-i-get-paid)). The rupee is not one of its payout currencies ([Paddle currencies](https://www.paddle.com/help/manage/get-paid/can-i-be-paid-in-my-local-currency)). So a Pakistani bank receives a US dollar wire, and Paddle charges $15 for each one ([Paddle payout fees](https://www.paddle.com/help/manage/get-paid/is-there-a-fee-taken-for-payouts)). Paddle may also charge up to 1.5% if the payout currency differs from the currency of the balance.
- $15 is 15% of a $100 payout and 3% of a $500 payout. The fact-checker advises raising the payout threshold, for example to $500.
- Banks in Pakistan deduct 0.25% tax on export proceeds for exporters registered with the Pakistan Software Export Board, and 1% otherwise. This is in the tax authority's own rate card, section 154A, for tax years 2024 to 2029 ([FBR rate card](https://download1.fbr.gov.pk/Docs/202681113864992WithholdingTaxRatesCard2027.pdf)). Two things are not confirmed from a primary source: whether payouts from Paddle and the app stores count as IT export proceeds, and the conditions under which this tax is final. A secondary source says it is final only if a tax return is filed ([ICT blog](https://www.ict.edu.pk/blogs/withholding-tax-exemptions-it-exports-pakistan)).

**App stores.**

- Google Play: $25 once to register ([Google](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en)). The fee on subscriptions is 15%. In markets on Google's new fee model it is 10% plus a 5% billing fee when Google's billing is used ([Google](https://support.google.com/googleplay/android-developer/answer/112622?hl=en)). The new model started in the European Economic Area, the UK and the US on 2026-06-30 and reaches the "rest of world" on 2027-09-30. Pakistan is not named, so it presumably stays on 15% until then ([Google](https://support.google.com/googleplay/android-developer/answer/16954621)). Payout is a US dollar wire with a $100 minimum, and the receiving bank may charge "US$0 to US$50 or more" ([Google](https://support.google.com/googleplay/android-developer/answer/2700656?hl=en)).
- Apple: $99 a year ([Apple](https://developer.apple.com/help/account/membership/program-enrollment/)) and 15% under its Small Business Program ([Apple](https://developer.apple.com/app-store/small-business-program/)). Whether enrolment from Pakistan and payout to a Pakistani bank work is not confirmed. Apple's developer forums carry reports of failed individual enrolments from Pakistan ([forum thread](https://developer.apple.com/forums/thread/853504)). These are user reports, not Apple policy.
- At $15 the store fee is $2.25 against Paddle's $1.25. At $6 it is $0.90 against $0.80.
- Some sellers pass the store fee on. Upwork charges $27 a month for its paid membership through Apple against $19.99 on the web (search-snippet only, from `docs/research/raw/0bc_verify_market-sizing.json`).
- RevenueCat, which connects store billing to our app, is free until $2,500 of tracked revenue a month. From there it charges 1% of all tracked revenue, not only the part above $2,500. Tracked revenue is counted before the store's cut and includes web sales that RevenueCat tracks ([RevenueCat pricing](https://www.revenuecat.com/pricing/)).

**How regional buyers pay.**

- In India and Southeast Asia, web billing brings only 0.8% of subscription revenue, against 4.9% in North America ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). So most regional buyers will probably pay through a store, at 15% (researcher's estimate). This is phone-app data and Pakistan is not measured.
- Across all regions and app types, failed payments cause 31% of Google Play cancellations against 14% on the App Store (same RevenueCat report). The report gives no figure for South Asia.
- Paying on Google Play in Pakistan has needed a card since phone-credit billing was suspended in 2022. The status in 2026 is not confirmed ([The News](https://thenews.com.pk/print/1014814-dcb-crisis-google-changes-payment-mechanism-to-purchase-apps)).

**Approval is not certain.**

- Pakistan is not on Paddle's list of unsupported countries ([Paddle](https://www.paddle.com/help/start/intro-to-paddle/which-countries-are-supported-by-paddle)). Approval is at Paddle's discretion. The only direct evidence from 2026 is one Pakistani founder's report of a final rejection with no reason given. The same founder says Polar approved them in about 30 minutes ([founder's blog](https://alwaisy.dev/blog/paddle-to-polar/)). The post is one person's account, and it does not say that a payout reached Pakistan. No source shows a Pakistani individual being approved by Paddle.
- Polar, the fallback in decision 12, charges 5% plus 50 cents, plus 1.5% on cards from outside the US ([Polar fees](https://polar.sh/docs/merchant-of-record/fees)). Payouts cost more on top: 0.25% plus $0.25 each, a cross-border fee of 0% to 1.25%, and $2 if there was no other payout in the last 30 days ([Polar payouts](https://polar.sh/docs/features/finance/payouts)). For 100 sales of $10 on non-US cards, the fact-checker's arithmetic gives about $115 in total costs through Paddle (with the wire fee), about $118 to $129 through Polar, and $150 through a store at 15%.
- Polar lists Pakistan for payouts ([Polar countries](https://polar.sh/docs/merchant-of-record/supported-countries)). The payout bank must use the local currency, so the money would arrive in rupees and not as a US dollar wire ([Polar payout accounts](https://polar.sh/docs/features/finance/accounts)). Whether a bank treats such a rupee credit as export proceeds is not confirmed. Whether an individual in Pakistan qualifies is not confirmed either.
- Polar's policy prohibits "lead generation, bulk SMS and automated outreach" ([Polar policy](https://polar.sh/legal/acceptable-use-policy)). Paddle's bans mass-marketing products such as SMS and messaging-app marketing ([Paddle policy](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle)). Tapish does not generate leads or send bulk messages, but it has "leads" in its description. Both companies keep reviewing after approval. So we must describe the product exactly as it is and get clearance in writing before relying on either.
- Stripe does not serve Pakistan ([Stripe](https://stripe.com/global)). Lemon Squeezy stopped taking new sellers on 2026-11-16 and closes on 2027-03-31 ([Lemon Squeezy](https://docs.lemonsqueezy.com/migration)).

**What this means for pricing.** The fact-checker's advice is to price web plans at $10 or more, or to sell them yearly. Our $6 monthly plan goes against that advice. Section 8.3 lists the options.

## 8. Unit economics

"Unit economics" means the money made or lost on one paying account.

### 8.1 AI cost per action

These are **estimates to be measured before launch**. Nobody has run real job posts through the models yet.

| Action | Model (decision 19) | Model price per million tokens | Estimated cost per action (researcher's estimate) |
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
  - Our ranges are drawn around those figures. The low end assumes little reasoning and, for the assistant, a shorter conversation than the research assumed.
- **The ranges may be too low.** The fact-checker could not reproduce the research's monthly total and says to treat its figures as a floor until measured. Anthropic's own worked example has 3,000 reasoning tokens for a 500-token answer, six times the answer. Newer models also count about 30% more tokens for the same text. If reasoning ran at six times the answer, a draft would cost $0.016 + 7 × $0.024 = $0.184 and an assistant message $0.024 + 7 × $0.010 = $0.094 (researcher's estimate). That is about two to five times our ranges.
- The fact-checker's advice: run 20 to 50 real job posts through Haiku 5.5, Sonnet 5.6 and Opus 5.6, at low and medium effort, and measure cost and quality before fixing prices and limits.

### 8.2 AI cost per account per month

"Typical use" is one third of the plan limit (assumption). "At the limit" is the heaviest use the plan allows. All rows use the cost ranges from section 8.1.

| Use | Drafts | Assistant messages | Lead readings | AI cost per month |
|---|---|---|---|---|
| Pro, at the limit | 40 | 80 | 500 | 40 × $0.04 to $0.08 = $1.60 to $3.20, plus 80 × $0.02 to $0.05 = $1.60 to $4.00, plus under $0.50. Total **$3.20 to $7.70** |
| Pro, typical | 13 | 27 | 167 | One third of the above: **$1.07 to $2.57** |
| Team, at the limit | 150 | 300 | 2,000 | $6.00 to $12.00, plus $6.00 to $15.00, plus under $2.00. Total **$12.00 to $29.00** |
| Team, typical | 50 | 100 | 667 | One third of the above: **$4.00 to $9.67** |
| Free, at the limit | 5 | 10 | 30 | $0.20 to $0.40, plus $0.20 to $0.50, plus under $0.03. Total **$0.40 to $0.93** |

**If reasoning is heavy.** With the six-times figures from section 8.1, Pro at the limit would cost 40 × $0.184 + 80 × $0.094 + 500 × $0.0003 = $7.36 + $7.52 + $0.15 = $15.03 a month (researcher's estimate). That is more than the $13.75 a global Pro monthly account leaves after the payment fee. The tables below use our ranges, so read them as the hopeful end until the cost is measured.

### 8.3 Contribution per paying account

Web sales through Paddle. All figures per month unless marked.

| | Global Pro, monthly | Global Pro, yearly | Regional Pro, monthly | Team, monthly (global) |
|---|---|---|---|---|
| Price | $15.00 | $144.00 a year | $6.00 | $39.00 |
| Payment fee | $1.25 (8.3%) | $7.70 a year (5.3%) | $0.80 (13.3%) | $2.45 (6.3%) |
| Left after the fee | $13.75 | $136.30 a year ($11.36 a month) | $5.20 | $36.55 |
| AI cost, typical use | $1.07 to $2.57 | $12.80 to $30.80 a year | $1.07 to $2.57 | $4.00 to $9.67 |
| **Contribution, typical use** | **$11.18 to $12.68** | **$105.50 to $123.50 a year ($8.79 to $10.29 a month)** | **$2.63 to $4.13** | **$26.88 to $32.55** |
| AI cost, at the limit | $3.20 to $7.70 | $38.40 to $92.40 a year | $3.20 to $7.70 | $12.00 to $29.00 |
| **Contribution, at the limit** | **$6.05 to $10.55** | **$43.90 to $97.90 a year ($3.66 to $8.16 a month)** | **Minus $2.50 to plus $2.00** | **$7.55 to $24.55** |

- Through an app store the fee is 15%. Global Pro monthly leaves $12.75 and regional Pro monthly leaves $5.10, so each contribution is $1.00 or $0.10 lower.
- The $15 wire fee on each Paddle payout is not in this table (section 7.7).

**A heavy user on the regional price can cost more in AI than they pay.** At the Pro limit the AI cost is $3.20 to $7.70 a month. After the fee, a regional monthly account brings $5.20. The result runs from a gain of $2.00 to a loss of $2.50. The other regional plans show the same problem:

- Regional Pro yearly ($58): $54.60 after the fee. At the limit, AI costs $38.40 to $92.40 a year. The result runs from a gain of $16.20 to a loss of $37.80 a year.
- Regional Team monthly ($15, with the Team limits): $13.75 after the fee. At the limit, AI costs $12.00 to $29.00. The result runs from a gain of $1.75 to a loss of $15.25 a month.

**The owner's options.** Decision 19 keeps model names and limits in server settings, so the first two need no app release.

1. **Use a cheaper model for drafts.** Claude Sonnet 5.6 costs $2 and $10 per million tokens, half the price of Opus 5.6 ([Anthropic's price list](https://platform.claude.com/docs/en/about-claude/pricing)). If token use is the same (assumption), drafts and assistant messages cost half as much. A regional account at the limit then costs $1.60 to $4.10 ($0.80 to $1.60, plus $0.80 to $2.00, plus under $0.50) and stays in profit. Draft quality must be checked first. Anthropic's own guide also describes a cheaper route: start on Haiku 5.5 and move up only where quality falls short ([Anthropic](https://platform.claude.com/docs/en/about-claude/models/choosing-a-model)).
2. **Lower the limits.** For example, 20 drafts and 40 assistant messages on the regional plan would cut the worst case to the same $1.60 to $4.10.
3. **Raise the regional price, or sell it yearly only.** At $8 the fee is $0.90 and $7.10 is left. At $10 the fee is $1.00 and $9.00 is left.

The spending cap per workspace in decision 19 is the safety net in every case.

### 8.4 Accounts that do not pay

This cost is not in the table above, and it matters.

- **Trial.** A new workspace has the full Pro limits for 21 days. A trial user who uses all of them costs $3.20 to $7.70 once.
- **Free plan.** A Free user who uses the whole allowance costs $0.40 to $0.93 a month.
- **What one payer can carry.** A global Pro monthly account with typical use contributes $11.18 to $12.68. That covers 12 to 32 Free users at their limit ($11.18 ÷ $0.93 = 12; $12.68 ÷ $0.40 = 32). A regional account covers 3 to 10 ($2.63 ÷ $0.93 = 2.8; $4.13 ÷ $0.40 = 10.3).
- **The ratio we should expect.** At a conversion of 1% to 3% there are 33 to 100 non-paying sign-ups for each payer. So the plan works only if most free users use little AI, or if the Free and trial AI limits are lower than today's. How much free users will use is not measured.
- **A hard stop exists.** Anthropic's "Start" tier pauses API use once $500 has been spent in a month, until the first of the next month or until a higher limit is granted ([Anthropic rate limits](https://platform.claude.com/docs/en/api/rate-limits)). That limits a surprise bill. It would also stop the product's AI for every user. A brand-new account may begin on a lower "Evaluation" tier whose limits are not published. The fact-checker's advice: check the tier after the first purchase, set a lower limit of our own, and ask for a higher tier before launch.

### 8.5 Lifetime value

"Lifetime value" is the contribution one account brings before it cancels.

- **Churn.** Companies whose average account pays under $25 a month keep 41% of monthly-plan customers after a year and 62% of yearly-plan customers ([ChartMogul](https://chartmogul.com/reports/saas-billing-report/)). 41% a year is 0.41^(1/12) = 0.928 a month, so about 7% leave each month. A second ChartMogul benchmark gives a median of 6.0% ([ChartMogul benchmarks](https://chartmogul.com/benchmarks/)). We use 7%.
- **Average life on a monthly plan:** 1 ÷ 0.07 = 14.3 months.

| Plan | Contribution with typical use | Life | Lifetime value (researcher's estimate) |
|---|---|---|---|
| Global Pro, monthly | $11.18 to $12.68 a month | 14.3 months | $160 to $181 |
| Regional Pro, monthly | $2.63 to $4.13 a month | 14.3 months | $38 to $59 |
| Team, monthly | $26.88 to $32.55 a month | 14.3 months (assumption; no benchmark for team plans) | $384 to $465 |
| Global Pro, yearly | $105.50 to $123.50 a year | 1 ÷ (1 − 0.62) = 2.63 years | $278 to $325 |

- These may be too high. Phone-app data is worse: for business apps, 61% of monthly subscribers renew the first time, 40% are left after six months, and 40% of yearly subscribers renew ([RevenueCat business apps](https://www.revenuecat.com/state-of-subscription-apps-2026-business)). With a 40% yearly renewal the yearly plan's life is 1 ÷ 0.6 = 1.67 years and its value is $176 to $206.
- AI-native products priced under $50 a month keep only 23% of the revenue of their existing customers, before any upgrades are counted ([ChartMogul](https://chartmogul.com/reports/saas-retention-the-ai-churn-wave/)). That study covers only businesses with more than $250,000 of yearly recurring revenue. It is one more reason not to sell Tapish as an AI product (decision 22).

### 8.6 What we can afford to spend to win a customer

- Rule used here: spend at most one third of lifetime value to win a customer (assumption). The research holds no benchmark for the cost of paid advertising.
- Global Pro monthly: $160 to $181 ÷ 3 = **$53 to $60** per paying customer.
- Regional Pro monthly: $38 to $59 ÷ 3 = **$13 to $20** per paying customer.
- A website with a free plan turns 1,000 visitors into 90 sign-ups and 5 paying customers ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). That is 200 visitors for one payer. So we could pay at most $53 ÷ 200 = $0.27 for a global visitor.
- In phone-app data, the share of downloads that pay in India and Southeast Asia is about a quarter of North America's (0.7% against 2.8%, [RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). If the same ratio holds for website visitors (assumption), one regional payer needs about 200 × 4 = 800 visitors, and we could pay at most $13 ÷ 800 = $0.02 per visitor (researcher's estimate).

**Conclusion: growth must be organic.** There is no room for paid advertising at these prices, least of all in the region where the founder's reach is. Growth has to come from communities, content, referrals and direct contact. No benchmark exists for how many community members become sign-ups.

### 8.7 Fixed costs in year one

| Item | Cost | Source |
|---|---|---|
| Supabase Pro (database, sign-in, server functions) | $25 a month once the product is live. $300 if live for all 12 months | [Supabase pricing](https://supabase.com/pricing). The free plan pauses a project after about a week without activity |
| Apple developer membership | $99 a year | [Apple](https://developer.apple.com/help/account/membership/program-enrollment/) |
| Google Play registration | $25 once | [Google](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en) |
| Domain name (.com) | About $11.17 a year | An unofficial tracker of Cloudflare's prices ([tracker](https://cfdomainpricing.com/)); the real price shows at checkout |
| Sending email | $0 on Resend's free plan: 3,000 emails a month, 100 a day. $20 a month if the daily cap is passed | [Resend pricing](https://resend.com/pricing) |
| Everything else | $0 on free plans: web hosting and incoming email (Cloudflare), crash reports (Sentry), usage analytics (PostHog), push notifications (Firebase), uptime checks, build servers (GitHub, Codemagic), RevenueCat | `docs/research/raw/0f_research_hosting-ops.json` and, for RevenueCat, `docs/research/raw/0f_research_payments.json` |
| **Total for year one** | **$300 + $99 + $25 + $11.17 = $435.17, about $435** | |

- That is $435 ÷ 12 = about $36 a month. From year two it is $25 + $99 ÷ 12 + $11.17 ÷ 12 = about $34 a month.
- The hosting research expects $34 to $59 a month at 1,000 users, once some free plans are outgrown (researcher's estimate).
- Not counted: the founder's time, AI (it varies with use), payment fees, and the $15 wire fee on each Paddle payout.
- Not counted: a second Supabase project for testing. Supabase sets the plan per organisation. A second project inside the paid organisation adds at least $10 a month. A project in a separate free organisation costs nothing but pauses when it is quiet (fact-checker's note, [Supabase billing](https://supabase.com/docs/guides/platform/billing-faq)).
- Not confirmed: whether cards issued in Pakistan work for Supabase, Anthropic, Cloudflare, Apple and Resend. Supabase accepts credit cards only and bills in US dollars from Singapore. Anthropic sells prepaid credit from $5, which expires after a year and is not refunded. Test each with a small real payment.

### 8.8 How many payers cover the fixed costs

Fixed cost of $435.17 ÷ 12 = $36.26 a month, divided by the typical contribution per account and rounded up to whole accounts:

- Global Pro monthly: $36.26 ÷ $12.68 = 2.9 and $36.26 ÷ $11.18 = 3.2. **3 to 4 accounts.**
- Regional Pro monthly: $36.26 ÷ $4.13 = 8.8 and $36.26 ÷ $2.63 = 13.8. **9 to 14 accounts.**
- Team monthly: $36.26 ÷ $32.55 = 1.1 and $36.26 ÷ $26.88 = 1.3. **2 accounts.**
- With a $15 wire every month the fixed cost is ($435.17 + $180) ÷ 12 = $51.26 a month. $51.26 ÷ $12.68 = 4.04 and $51.26 ÷ $11.18 = 4.6: 5 global accounts. $51.26 ÷ $4.13 = 12.4 and $51.26 ÷ $2.63 = 19.5: 13 to 20 regional accounts.

This covers the bills only. It does not cover AI used by free accounts (section 8.4) or pay the founder anything.

## 9. Revenue scenarios for month 12

Three cases, each a **(researcher's estimate)**. They are not forecasts. They show what follows from a set of inputs.

### 9.1 Inputs

| Input | Conservative | Base | Optimistic | Where it comes from |
|---|---|---|---|---|
| Sign-ups in year one | 1,000 | 3,000 | 10,000 | (assumption). No research measures the founder's reach. The researcher's own base case of 8,000 was judged unsupported by the fact-checker, so these are lower on purpose |
| Share from South Asia and Africa | 60% | 60% | 60% | (assumption), from the founder's location and language |
| Share from the rest of the world | 40% | 40% | 40% | (assumption) |
| Rest of the world: sign-ups that pay within six months | 2% | 3% | 5% | 3% to 5% is "good" for products with a free plan, and one in five is below 2.5% ([Lenny Rachitsky survey](https://www.lennysnewsletter.com/p/what-is-a-good-free-to-paid-conversion)). Business phone apps: median 2.6% of downloads, top quarter above 5.0% ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026-business)) |
| South Asia and Africa: sign-ups that pay within six months | 0.7% | 1.0% | 1.9% | India and Southeast Asia: median 0.7% of downloads, top quarter above 1.9% ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)). Nothing measures Pakistan |
| Share of payers who choose yearly | 35% | 35% | 35% | Loose. 34% of phone-app subscriptions of all kinds are yearly ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)) |
| Share of those who ever paid who are still active at month 12 | 80% | 80% | 80% | (researcher's estimate), shown below |
| Team accounts active at month 12, at $39 | 0 | 2 | 10 | (assumption) |

**Where the 80% comes from.** Yearly payers are all still inside their first year. Monthly payers have been paying for five months on average (assumption), and 7% leave each month, so 0.93^5 = 0.70 of them remain. 35% + 65% × 0.70 = 80%. This means that of every 100 who ever paid, 35 are active yearly payers and 45 are active monthly payers.

All these rates come from established products. A new product from a founder with no audience may do worse.

### 9.2 Arithmetic

| Step | Conservative | Base | Optimistic |
|---|---|---|---|
| A. Sign-ups, rest of the world (40%) | 400 | 1,200 | 4,000 |
| B. Sign-ups, South Asia and Africa (60%) | 600 | 1,800 | 6,000 |
| C. Ever paid, rest of the world (A × rate) | 8.0 | 36.0 | 200.0 |
| D. Ever paid, South Asia and Africa (B × rate) | 4.2 | 18.0 | 114.0 |
| E. Ever paid, total (C + D) | 12.2 | 54.0 | 314.0 |
| F. Active Pro accounts at month 12 (80% of E) | 9.8 | 43.2 | 251.2 |
| G. Global: yearly payers (35% of C) and monthly payers (45% of C) | 2.8 and 3.6 | 12.6 and 16.2 | 70.0 and 90.0 |
| H. Regional: yearly payers (35% of D) and monthly payers (45% of D) | 1.47 and 1.89 | 6.3 and 8.1 | 39.9 and 51.3 |
| I. Global monthly revenue (yearly × $12 + monthly × $15) | $33.60 + $54.00 = $87.60 | $151.20 + $243.00 = $394.20 | $840.00 + $1,350.00 = $2,190.00 |
| J. Regional monthly revenue (yearly × $4.83 + monthly × $6) | $7.11 + $11.34 = $18.45 | $30.45 + $48.60 = $79.05 | $192.85 + $307.80 = $500.65 |
| K. Team monthly revenue (accounts × $39) | $0 | $78.00 | $390.00 |
| **L. Monthly recurring revenue (I + J + K)** | **$106** | **$551** | **$3,081** |
| M. Paddle fees per month | $8.23 | $41.50 | $234.26 |
| **N. Monthly recurring revenue after fees (L − M)** | **$98** | **$510** | **$2,846** |
| **O. Annual run rate after fees (N × 12)** | **about $1,170** | **about $6,120** | **about $34,160** |
| P. Annual run rate if every sale went through an app store at 15% (L × 0.85 × 12) | about $1,080 | about $5,620 | about $31,420 |

- Row M uses the fees from section 7.7. Per month they are $0.642 for a global yearly payer ($7.70 ÷ 12), $1.25 for a global monthly payer, $0.283 for a regional yearly payer ($3.40 ÷ 12), $0.80 for a regional monthly payer and $2.45 for a Team account. Base case: 12.6 × $0.642 + 16.2 × $1.25 + 6.3 × $0.283 + 8.1 × $0.80 + 2 × $2.45 = $8.09 + $20.25 + $1.78 + $6.48 + $4.90 = $41.50.
- The real result lies between rows O and P, because some sales go through Paddle and some through the stores.
- AI is not in this table. With typical use, paying accounts cost $10 to $25 a month in AI in the conservative case, $54 to $130 in the base case and $309 to $742 in the optimistic case (active Pro accounts × $1.07 to $2.57, plus Team accounts × $4.00 to $9.67).
- In every case most revenue comes from outside South Asia: 83% in the conservative case ($87.60 ÷ $106.05).

### 9.3 Cash actually collected in year one

The run rate in row O is the speed at the end of the year. The cash collected during the year is lower, because payers arrive gradually.

- A yearly payer pays the whole year on day one.
- A monthly payer who started five months ago (assumption, as above) has made 1 + 0.93 + 0.93² + 0.93³ + 0.93⁴ = 4.35 payments on average.
- Team accounts are counted as five monthly payments each (assumption).

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Yearly payers: global (35% of C × $144) plus regional (35% of D × $58) | $403 + $85 = $488 | $1,814 + $365 = $2,180 | $10,080 + $2,314 = $12,394 |
| Monthly payers: global (65% of C × 4.35 × $15) plus regional (65% of D × 4.35 × $6) | $339 + $71 = $411 | $1,527 + $305 = $1,832 | $8,483 + $1,934 = $10,417 |
| Team accounts (accounts × 5 × $39) | $0 | $390 | $1,950 |
| **Cash collected** | **$899** | **$4,402** | **$24,761** |
| Paddle fees on those sales | $64 | $311 | $1,762 |
| **Cash after Paddle fees** | **about $835** | **about $4,090** | **about $23,000** |
| Cash if every sale went through a store at 15% | about $764 | about $3,740 | about $21,050 |

This is probably generous. It assumes sign-ups arrive evenly through the year. A new product usually grows slowly at first, so more of the payers arrive late.

### 9.4 What is left in year one

| | Conservative | Base | Optimistic |
|---|---|---|---|
| Cash after Paddle fees | $835 | $4,091 | $22,999 |
| Fixed costs (section 8.7) | −$435 | −$435 | −$435 |
| Paddle payout wires, four a year at $15 (assumption) | −$60 | −$60 | −$60 |
| AI for paying accounts, typical use. About six times the month-12 figure, because accounts build up through the year (researcher's estimate) | −$63 to −$150 | −$325 to −$782 | −$1,853 to −$4,454 |
| AI for trials, if the average sign-up uses one tenth of the Pro allowance once: $0.32 to $0.77 each (assumption) | −$320 to −$770 | −$960 to −$2,310 | −$3,200 to −$7,700 |
| **Left, before the founder's time** | **−$580 to −$40** | **$500 to $2,310** | **$10,350 to $17,450** |

- One tenth of the Pro allowance is 4 drafts, 8 assistant messages and 50 lead readings: $0.16 to $0.32, plus $0.16 to $0.40, plus under $0.05.
- AI used by people who stay on the Free plan after the trial is not included. It is not measured.
- Both AI lines use the cost ranges from section 8.1. If reasoning is as heavy as in the case in section 8.2, one tenth of the Pro allowance costs about $15.03 ÷ 10 = $1.50 per sign-up. In the base case that is 3,000 × $1.50 = $4,500 for trials alone, more than the $4,091 collected (researcher's estimate). This is why the AI cost must be measured, and the trial limits set, before launch.
- In the conservative case the project about breaks even on bills, or loses a few hundred dollars. In no case does year one pay the founder a wage.

### 9.5 How this compares with other subscription apps

- Only 14.7% of business apps reach $1,000 of monthly revenue within two years. Only 1.6% reach $10,000 ([RevenueCat business apps](https://www.revenuecat.com/state-of-subscription-apps-2026-business)).
- One year after launch, the median business app earns about $90 a month. The top quarter earns about $452 or more, and the top tenth about $1,606 or more ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/); chart data as read by the researcher and confirmed by the fact-checker, in `docs/research/raw/0a_verify_headstart.json`). These figures come from RevenueCat's own customers (vendor claim).
- **Our conservative case ($106 a month) is close to the median. Our base case ($551) is above the top-quarter line, so it is a good outcome and not the expected one. Our optimistic case ($3,081) would put Tapish in the top tenth.**
- The base case stays below $1,000 a month at month 12. Reaching $1,000 a month in the second year would put Tapish among the 14.7%.
- RevenueCat's data is mostly consumer phone apps. Tapish also sells on the web, so the comparison is rough.

### 9.6 What moves these numbers most

- **Sign-ups.** Everything scales with them, and nothing in the research measures them. A site with a free plan turns about 9% of visitors into sign-ups ([ChartMogul](https://chartmogul.com/reports/saas-conversion-report/)). At that rate the three cases need about 11,100, 33,300 and 111,100 visitors in the year (1,000 ÷ 0.09, and so on), or about 930, 2,800 and 9,300 a month.
- **Churn.** If monthly payers leave at the rate of phone apps (40% left after six months), the active share falls from 80% to about 65% (0.40^(5/6) = 0.47 remain after five months; 0.35 + 0.65 × 0.47 = 0.65) and revenue is about a fifth lower.
- **Regional conversion.** If it is zero, the base case loses only $79 of its $551. If regional users paid at the rest-of-world rate of 3%, regional revenue would triple to $237 and the base case would be about $709. Either way, revenue depends mainly on the 40% of sign-ups outside South Asia and Africa.
- **Team accounts.** They are counted at the global $39. Two regional Team accounts at $15 would bring $30 instead of $78.
- **RevenueCat's fee.** If tracked revenue passes $2,500 a month (possible only in the optimistic case), RevenueCat charges 1% of all of it, web sales included. At $3,081 a month that is about $31.

## 10. Go or no-go

**Decision: go, as a low-cost staged bet** (decision 3 chose the idea; this section sets the conditions for continuing).

### 10.1 Reasons against

1. **Year-one revenue is small.** The planning case is about $100 a month at month 12 and about $835 collected in the year. Even the base case is about $550 a month (section 9).
2. **The marketplaces are shrinking.** Upwork's active clients are down 10% and Fiverr's buyers down 26% in a year (section 3.1).
3. **Both halves have free substitutes.** A chatbot and Upwork's own tools draft proposals for free. Free invoice makers send the bill (section 5.3).
4. **Customers leave quickly at this price.** About 7% of monthly payers leave each month, and phone-app data is worse (section 8.5).
5. **Demand in Pakistan is untested.** No source measures it. Paid conversion in the region is about a quarter of North America's in the nearest data we have (section 8.6).
6. **Payment-provider approval is not certain.** The only direct evidence on Paddle is one rejection. Apple enrolment and payout from Pakistan are not confirmed (section 7.7).
7. **The regional plan is thin.** Fees take 13% of $6, and a heavy user can cost more in AI than they pay. AI used in free trials is a further cost (sections 8.3 and 8.4). The AI cost itself is not measured and could be about two to five times our estimate (section 8.1).
8. **The closest rival is new, cheaper and moving.** Workup launched on 2026-12-08 at $9 (section 5.2).

### 10.2 Reasons for

1. **The fixed cost is tiny.** About $435 in year one, covered by three or four global Pro accounts (sections 8.7 and 8.8). The downside in money is a few hundred dollars.
2. **The pain is real and repeated.** Finding clients is the top problem in the largest survey we read. A third of US freelancers name clients who stop replying. Each Upwork proposal costs about $1.80 and most get no answer (sections 3.1 and 3.6). None of this evidence is from Pakistan.
3. **No product we found covers the whole path** from a lead in any source to a paid invoice, on a phone, at this price. For marketplace clients the last steps are limited by marketplace rules (section 6).
4. **The founder can reach users in Urdu.** They are nearby and can be met in person (`docs/01_IDEAS.md` section 7). Reported freelance earnings in Pakistan grew 78% in a year, and the IT part grew 49% (section 3.5). The size of this reach is not measured.
5. **A narrower product remains if the full one fails.** The pipeline, follow-up and invoice side does not depend on any marketplace, and it uses little AI.
6. **Each stage can end the project cheaply.** The stages below cost time, not money.

### 10.3 Stages and the numbers that narrow or stop the project

The first threshold comes from `docs/01_IDEAS.md`. The others are **(proposal, not tested)**.

| Stage | What we measure | Continue | Narrow | Stop |
|---|---|---|---|---|
| 1. Design partners. 30 freelancers use the product for four weeks, before public launch | How many still use the pipeline every week after four weeks | 10 or more of 30 | Fewer than 10 of 30 (the rule in `docs/01_IDEAS.md`) | Fewer than 3 of 30. Stop building and ask the 30 why |
| 2. Payment approval. Apply to Paddle as soon as the site shows the product, prices, terms, privacy and refund pages | Whether Paddle approves a seller from Pakistan | Approved | Rejected: use Polar after it confirms in writing that the product is allowed (decision 12). If both refuse: sell through the app stores only and offer the regional plan yearly only | No route can pay out to the owner's bank. Do not launch paid plans until one can |
| 3. First 500 sign-ups. Count 60 days after the 500th sign-up | Workspaces that have paid at least once | 9 or more (1.8%, the base-case rate) | 5 to 8: continue at low cost and test price and limits on the next 500. Fewer than 5 (under 1%): narrow | 0 or 1 payers |
| 4. Paying customers kept. For each monthly payer, look three months after the first payment | Share still paying | 70% or more | 50% to 70%: fix this before looking for more sign-ups. Under 50%: narrow | Still under 50% three months after narrowing |

How the stage 3 and 4 numbers were set:

- **Stage 3.** With 500 sign-ups, the scenario inputs give 500 × (40% × 2% + 60% × 0.7%) = 6.1 payers in the conservative case, 500 × (40% × 3% + 60% × 1.0%) = 9 in the base case and 500 × (40% × 5% + 60% × 1.9%) = 15.7 in the optimistic case. About two thirds of them should be at the global price.
- **Stage 4.** At 7% monthly churn, 0.93³ = 80% of monthly payers remain after three months. Business phone apps keep 61% after the first renewal and 40% after six months (section 8.5). 70% sits between the two.
- **These samples are small.** The difference between 5 and 9 payers can be luck. Treat each number as a signal, and look at why people did or did not pay.

A standing rule on AI cost (proposal, not tested): if AI spending on accounts that do not pay is more than the money collected in a month, lower the trial and Free AI limits or switch drafts to a cheaper model. Decision 19 allows both from server settings.

One more trigger from `docs/01_IDEAS.md`: we also narrow if Upwork's general Terms of Service turn out to forbid users from pasting job text they can see into their own tools. Those terms have not been read.

### 10.4 What "narrow" means

The product becomes a pipeline, follow-up and invoice tool for clients the freelancer deals with directly.

- **Kept:** the client pipeline, follow-up reminders and sequences, invoices and payment reminders.
- **No further work:** capturing marketplace leads, lead scoring and AI proposal drafting. Marketing stops mentioning marketplaces.
- **Effect on cost:** most of the AI cost in section 8 disappears, which also removes the regional-plan problem.
- **Effect on the market:** the target becomes freelancers who find work outside marketplaces. That group was not sized (section 4.1, segment g).

### 10.5 What "stop" means

No new features. The app keeps running for existing users at about $34 a month, or closes with notice. In both cases the billing promises hold: access until the paid period ends, and data export always available (decision 11).

## 11. Open questions

For the owner:

1. **Will Paddle approve a seller from Pakistan?** Apply early (stage 2). Ask Polar in writing whether its ban on "lead generation" covers Tapish. Polar would pay in rupees, so also ask the bank and a tax adviser how such a credit is treated.
2. **Does Apple enrolment work from Pakistan, and will Apple pay a Pakistani bank?** Not confirmed. Start enrolment before setting iOS dates.
3. **Do cards issued in Pakistan work for Supabase, Anthropic, the domain, Apple, Google and the email service?** Not confirmed. Test each with a small real payment.
4. **Should the regional monthly plan stay at $6?** The options are a cheaper drafting model, lower limits, a higher price, or yearly only (section 8.3). This needs the AI measurement in question 8.
5. **Should the trial ask for a card, or have lower AI limits?** No card gives about a third as many payers per visitor and costs AI money (sections 7.2 and 8.4).
6. **Who are the 30 design partners, and how will they be found?** The decision test depends on them.

For a later phase:

7. **Will freelancers in Pakistan pay, and how much?** Not researched. The design partners and the first 500 sign-ups are the test. Ask every design partner what they pay for tools today and what they would pay for this one.
8. **What does one draft really cost?** Measure 20 to 50 real job posts on Haiku 5.5, Sonnet 5.6 and Opus 5.6 before fixing limits and prices.
9. **How do regional users pay?** Cards, wallets and phone credit are not researched. Failed payments cause 31% of Google Play cancellations across all regions; no figure exists for South Asia (section 7.7).
10. **Is $15 right when lead tools with scoring cost $8 to $9, and is $39 right when Workup sells five seats for $19?** Test on the first 500 sign-ups (decision 9).
11. **How many sign-ups can the founder really bring in?** No benchmark exists for turning community members into sign-ups. Track visitors and sign-ups by source from the first day.
12. **Do Upwork's general Terms of Service allow a user to paste a job post into their own tool? What do Fiverr's rules say?** Neither was read.
13. **How many target users get leads from more than one source, and is Fiverr the main marketplace in Pakistan?** Not confirmed. If most users are Fiverr sellers, the lead inbox matters less.
14. **Do the business suites already allow bank or Payoneer details on an invoice?** Not researched. It decides how strong "works where card processors do not" really is.
15. **How will regional prices be protected from misuse, and what will refunds and chargebacks cost?** Not researched.
16. **What are Workup and Agiled doing?** Re-check their sites each month. Workup's phone app and any invoice feature would close part of the gap.
17. **Which competitors were missed?** HubSpot's free CRM, Pipedrive, Invoice Ninja, accounting tools, proposal tools and tools popular in South Asia were not researched. Zoho Solo may be a closer rival than the Zoho apps in our table (section 5.5).
18. **Why did non-IT freelance earnings in Pakistan rise 188%?** Until that is explained, the 400,000 active earners in section 4.1 stay a rough estimate.
19. **What tax applies to the owner's income from Paddle and the stores?** The 0.25% and 1% rates in section 7.7 are in the tax authority's rate card. Whether these payouts count as IT export proceeds, and when the tax is final, is not confirmed. Ask a tax adviser.
