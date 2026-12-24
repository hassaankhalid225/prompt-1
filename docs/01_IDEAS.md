# Product ideas: what we compared and what we will build

Date: 2026-12-24

## 1. Summary of the decision

- We will build idea 1: a client system for freelancers and small agencies. It takes a lead from any source through to a paid invoice.
- It scored 3.75 out of 5 on six weighted criteria. The next two ideas tied at 3.20. The bar for replacing idea 1 was "clearly better", and nothing reached it.
- The research changed the pitch. The product is a source-agnostic "lead to paid" pipeline, not an Upwork tool. It never connects to Upwork's API or MCP server, never ships a browser extension and never fetches marketplace pages from our servers.
- We accept real weak points: lead capture by paste and forward is slow, both halves of the product have free or cheap substitutes, cheap subscriptions lose customers fast, and we have no direct evidence yet from Pakistani freelancers.
- The test: if fewer than 10 of the first 30 design partners still use the pipeline every week after four weeks, we narrow the product to pipeline, follow-ups and invoices for direct clients.

## 2. How this research was done and its limits

All research was done on 2026-12-24 by web search and by opening pages. Nobody was interviewed. The raw output is in `docs/research/raw/`.

- **Five research passes.** One re-checked the facts in the owner's brief. One studied the leading idea. One studied the AI receptionist idea. Two scouting passes each proposed two new ideas: one looked at small-business tools, one at tools for individuals.
- **Five fact-checks.** A separate fact-checker re-opened the cited pages for each pass, gave each claim a verdict and listed risks the researcher had missed. Where a verdict was "wrong" or carried a correction, this document uses the corrected version.
- **What the fact-checkers found.** Most numbers matched their sources. For the owner's brief: 24 items, 15 verified, 8 partly verified, 1 wrong. For the receptionist: 53 checks, 37 verified, 12 partly verified, 2 wrong, 2 not verifiable. The bigger problems were conclusions, not numbers. Three claims from the scouting passes that no rival offers the product were false (ideas 2 and 5, and the interview coach).
- **Sources used.** Official pricing pages, company filings with the US SEC, official help and policy pages, Apple App Store listings and review feeds, published surveys, revenue listings verified by a payment provider (TrustMRR), news articles and vendor blogs.
- **What could not be opened.** Reddit showed a login wall and the search tool cannot query it, so no Reddit thread was read. G2 returned 403. Upwork's help-centre pages and upwork.com/legal returned 403; two Upwork help articles were read through Upwork's public help-centre API instead. Fiverr's help centre, Payoneer's country guide, the US SBA page, the UK ICO page, Gartner, Udemy and some Twilio help articles were also blocked. Upwork's general Terms of Service and Apple's App Store rules were not read at all.
- **What this means.** Forum evidence is thin and second-hand. Most evidence of user pain comes from App Store reviews and surveys. No source measures demand among Pakistani freelancers.

How to read the labels:

- **(vendor claim)**: the number comes from the company itself, or from a company that sells a related product. Nobody independent has checked it.
- **(search-snippet only)**: the page could not be opened. The claim rests on the short text a search engine showed for that page.
- **not confirmed**: we looked and found no reliable source, or the sources disagree. Do not rely on it.
- **(modelled estimate)**: a third party's estimate of another company's revenue. It is not a reported figure.
- **(researcher's estimate)** and **(proposal, not tested)**: our own arithmetic, build-time guesses and suggested prices. They are judgement, not sourced facts.
- **Prices** are as read on 2026-12-24. Several pages showed holiday promotions. Many pages were read through an automated reader that summarises long pages, so re-open a pricing page before quoting it in public.

## 3. Head-start facts re-checked

The owner's brief came with ten facts. Each was re-checked against its primary source.

| # | Fact in the brief | Status | Corrected statement | Source |
|---|---|---|---|---|
| 1 | RevenueCat 2026: 17% of new apps reach $1,000 a month within two years; 4.6% reach $10,000 | Confirmed | 17.3% of new apps reach $1K monthly revenue in their first two years (19% the year before). 4.6% reach $10K (5.3% before). The Business category is lower: 14.7% reach $1K and 1.6% reach $10K. Median time to $1K is 113 days for Business and 58 days for all categories. The data is from RevenueCat's own customers (over 115,000 apps). | [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/) |
| 2 | RevenueCat 2026: Business apps have the highest top-quartile revenue one year after launch, $4,554 a month against $429 for all categories | **Contradicted** | This claim is wrong. Do not use it. One year after launch, Business apps earn about $90 a month at the median, about $452 at the top quartile and about $1,606 at the top 10%. All categories: about $72, $429 and $2,574. The $4,554 figure is the top 10% for Gaming. The highest top quartile is Photo & Video (about $614). The base rates for Business apps are also low: 14.7% reach $1K a month within two years and 1.6% reach $10K. The error comes from a news article that misread RevenueCat's chart. | [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/), [article with the error](https://ppc.land/the-app-middle-class-is-dying-and-revenuecats-data-shows-exactly-how-fast/) |
| 3 | RevenueCat 2026: AI apps earn about 41% more per payer in year one but keep fewer subscribers (21.1% against 30.7% on annual plans) | Confirmed | Median value per payer after one year is $30.16 for AI apps and $21.37 for other apps. Subscribers kept after 12 months on annual plans: 21.1% and 30.7%. On monthly plans: 6.1% and 9.5%. | [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/) |
| 4 | RevenueCat 2026: trials of 17+ days convert at 42.5% against 25.5% for short trials | Confirmed | Median trial-to-paid conversion is 42.5% for trials of 17 to 32 days and 25.5% for trials of 4 days or less. For 5 to 9 days it is 37.4%; for 10 to 16 days, 35.4%. This counts only users who started a trial. It is a correlation in vendor data. | [RevenueCat report](https://www.revenuecat.com/state-of-subscription-apps-2026/) |
| 5 | freelancermap 2026: finding clients is the top freelancer challenge (62%), then uncertain income (43%) | Confirmed | The numbers are right. The limits matter: 5,412 is the total across four surveys, so the sample for this question is not stated. 94% of respondents live in Germany, Austria or Switzerland, on an IT-heavy marketplace. It says nothing about Pakistan or Upwork users. | [freelancermap blog](https://www.freelancermap.com/blog/major-challenges-survey/), [study PDF in German](https://freelancermap.de/files/survey/freelancer-kompass-2026.pdf) |
| 6 | UpHunt: freelancers spent about $53M on Upwork Connects for 2025 jobs, over half on jobs that never hired; clients with an 80%+ hire rate hired on 63.8% of jobs against 14.2% for clients under 20% | Partly | The post says this: about $53.3M in total, of which $28.1M (52.7%) went to jobs that closed without a hire. But it is a vendor's model, not measured spend. See the notes below the table. | [UpHunt post](https://uphunt.io/blog/upwork-connects-spend-2025-data) (vendor claim) |
| 7 | Lemon Squeezy closed to new sellers in November 2026 | Confirmed | It stopped new sign-ups on 2026-11-16. It stops processing all payments, renewals included, on 2027-03-31. The suggested replacement, Stripe Managed Payments, lists 37 business locations by the fact-checker's count. Pakistan is not one of them. | [Lemon Squeezy migration page](https://docs.lemonsqueezy.com/migration), [Stripe eligibility list](https://docs.stripe.com/payments/managed-payments/eligibility) |
| 8 | Stripe does not support businesses based in Pakistan | Confirmed | Pakistan is not on Stripe's list of countries where a business can open an account. | [Stripe availability](https://stripe.com/global) |
| 9 | Upwork API: personal and internal use only, commercial use not supported, needs $25,000 lifetime earnings or spend and a 90% Job Success Score | Partly | The help article (updated 2026-10-28) says all of this. The nuance: a second Upwork article says commercial use is open to select partners with prior written permission. So commercial use is closed to self-serve keys, not impossible. How UpHunt, GigRadar and GetMany are authorised is not confirmed. | [API key article](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork), [commercial use article](https://support.upwork.com/hc/en-us/articles/17995890765459--Commercial-API-use) |
| 10 | Upwork's automation policy treats background polling, scraping and page-reading extensions as bots | Confirmed | The article (updated 2026-11-02) counts any script, program, browser extension or third-party service that automatically sends requests, collects data or acts faster than a human as a bot. It names job watchers, auto-refresh tools, page monitors and tools that send requests from an idle tab. It grants no exceptions for productivity tools. The penalty is a temporary restriction or a permanent block. | [Automation article](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly) |

Notes on facts 6 and 9:

- **UpHunt's method** (from the same [UpHunt post](https://uphunt.io/blog/upwork-connects-spend-2025-data)). Paid proposals x 14 Connects x $0.15. The 14-Connect figure comes from only 108 proposals sent by UpHunt users in one week of December 2026. At 10 Connects per proposal, UpHunt's own total falls to $38.1M, with $20.0M on no-hire jobs.
- **UpHunt's limits.** Free and refunded Connects are not subtracted. No independent source confirms the estimate. UpHunt sells a tool that scores clients, so it gains from this framing. Cite it only as a vendor estimate.
- **Upwork's MCP server.** Upwork launched an official MCP server on 2026-08-10. It lets a user's own AI agent work with their Upwork account at no extra cost. [Upwork MCP help article](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP), [press release mirror](https://finviz.com/news/380027/upwork-talent-is-now-everywhere-ai-works)
- **Upwork's binding terms.** The fact-checker read Upwork's API & MCP Terms of Use, which the first research pass had not. They are stricter than the help articles. Idea 1 covers them under "Legal and platform risk". [Terms PDF](https://upwork.pactsafe.io/versions/6a7de807acdc47dbc84c4892.pdf)

Competitor prices found, as read on 2026-12-24:

| Product | Price | Notes |
|---|---|---|
| [Moxie](https://www.withmoxie.com/pricing) | Starter $12, Pro $25, Teams $40 a month ($10, $20, $32 billed annually) | Flat price per workspace. Offers location-based and need-based discounts. |
| [HoneyBook](https://www.honeybook.com/pricing) | Starter $36, Essentials $59, Premium $129 a month | The page shows two sets of annual prices: $29, $49, $109 (the regular prices, per HoneyBook's blog) and $30, $38, $83 (a promotion; which promotion was live is not confirmed). Only for businesses in the US, Canada, UK and Australia. Its country form lists Pakistan as unsupported. |
| [Upwex](https://upwex.io/pricing/) | Flex $7.99 a month or $89.99 a year | One plan with 50 AI credits per seat. It is a browser extension with auto-bidding. |
| [UpHunt](https://uphunt.io/) | Pro $27 a month | There is no pricing page. Its [comparison page](https://uphunt.io/compare) also shows an $89 a month option with 50 credits. |
| [Bonsai](https://www.hellobonsai.com/pricing) | $15, $25, $39, $59 per user a month ($9, $19, $29, $49 billed annually) | Owned by Zoom since December 2025. The top tier needs 3 users. A reported cut from $79 to $49 could not be confirmed and is dropped. |
| [Dubsado](https://www.dubsado.com/pricing) | Starter $35 a month or $335 a year; Premier $55 or $525 | New prices apply to new subscriptions from 2025-12-01. The older prices are not confirmed. |
| [Plutio](https://www.plutio.com/pricing) | Core $19, Pro $49, Max $199 a month ($190, $490, $1,990 a year) | Core is limited to 9 active clients. |
| [Bloom](https://bloom.io/pricing) | Starter $24, Standard $50, Plus $88 a month ($240, $480, $912 a year) | Adds its own processing fee on top of Stripe's. A 50% promotion was showing; the monthly promotion prices are not confirmed. |
| [Paymo](https://www.paymoapp.com/pricing/) | Free; Solo $9.9; Plus $15.9 and Pro $23.9 per user a month ($5.9, $10.9, $16.9 billed annually) | The free plan covers 1 user, 1 client and 2 projects. |
| [GigRadar](https://gigradar.io/pricing) | Start $129 a month or $1,188 a year; Unlimited $499 a month; Agency Lifetime $2,497 once | Pricing changed within the last month, according to a [competitor's blog](https://uphunt.io/blog/gigradar-pricing-2026-lifetime-deal). Treat it as unstable. |
| [Vollna](https://www.vollna.com/pricing) | Essential $39, Professional $79 a month; auto-bidding tiers $59 to $640 a month | A Christmas promotion (50% off the first month) was showing. |
| [GetMany](https://getmany.com/pricing) | Easy Start $149 a month; Growth $349, Scale $499, Maximum $1,200 a month on 6-month terms | On annual terms the three larger plans are $279, $399 and $960 a month. Built for agencies. |
| [Indy](https://weareindy.com/pricing) | Free; Pro $25 a month ($18.75 billed yearly, $12.50 billed every two years) | The free plan allows 3 proposals, contracts, invoices and clients a month. |
| [PouncerAI](https://pouncer.ai/pouncerai-pricing) | Not confirmed | The site redirects to a domain-sale page. Treat the product as gone and its old prices as unknown. |

## 4. The five ideas

The ideas are in score order. Section 6 has the score table.

### Idea 1: Client system for freelancers and small agencies (3.75)

One mobile and web workspace. Leads from any source go in. The user scores them on their own criteria, drafts a proposal from their real profile, tracks follow-ups, then sends an invoice and payment reminders. No scraping and no auto-bidding.

#### Target user

- First segment: established freelancers and 2 to 10 person agencies with a mixed lead flow (marketplaces, LinkedIn, referrals, inbound enquiries). Start in Pakistan and South Asia, where reach is cheap for this founder. (Changed on 2026-12-24: the first segment is now international. See "Update after the owner's instruction of 2026-12-24" at the end.)
- Next: freelancers in countries the large suites do not serve. HoneyBook serves only the US, Canada, UK and Australia ([HoneyBook pricing](https://www.honeybook.com/pricing)).
- Not beginners with no wins yet. They are likely to leave fastest and pay least (researcher's estimate).

#### Painful problem

Four separate pains show up in the evidence. We found no evidence that freelancers want all four solved in one app; the evidence is for each pain on its own.

- **Finding clients.** It is the top challenge (62%) in the freelancermap study, whose sample is mostly German IT contractors ([Freelancing.eu](https://freelancing.eu/news/freelancer-study-2026-report/)).
- **Paying to bid without seeing the return.** Upwork Connects cost $0.15 each ([UpHunt](https://uphunt.io/blog/upwork-connects-pricing-2026-how-many-you-need), vendor claim). Upwork's Connects revenue grew while its client count fell ([Upwork Q3 2025 release](https://www.sec.gov/Archives/edgar/data/1627475/000162747525000055/upwork3q25-pressrelease.htm)).
- **Scattered leads and weak follow-up.** Freelancers find work through several channels and a third report being ghosted ([iHire](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)). No single tool holds the pipeline.
- **Late payment.** Most freelancers have invoices paid late at least sometimes ([Remote](https://remote.com/blog/contractor-management/reversing-late-payment-culture), vendor claim).

#### Evidence of demand

- Client acquisition is the top challenge for 62% of freelancers in the freelancermap study. 43% name unpredictable income. 20% spend more than 20% of their time on non-billable work, mostly acquisition and bookkeeping. The sample is mostly German IT contractors averaging EUR 103 an hour. [Freelancing.eu summary](https://freelancing.eu/news/freelancer-study-2026-report/)
- In a survey of 2,250 US workers (January 2026), the challenges in finding freelance work included clients that meet pay requirements (34.5%) and being ghosted by prospects (33.1%). Channels used: LinkedIn-type sites 51.5%, word of mouth 49.7%, job boards 47.4%, marketplaces 21.5%. [iHire survey](https://www.ihire.com/resourcecenter/employer/pages/the-freelance-revolution-insights-into-the-2026-us-workforce)
- In Q3 2025 Upwork's Connects revenue grew 18% year over year and Freelancer Plus revenue grew 24%, while active clients fell 7% to 794,000. Upwork does not publish freelancer counts, so the idea that more freelancers are chasing fewer clients is an inference. [Upwork Q3 2025 release](https://www.sec.gov/Archives/edgar/data/1627475/000162747525000055/upwork3q25-pressrelease.htm)
- By Q3 2026 Upwork's active clients were down another 10% to 717,000 and revenue was $185.6M against $201.7M a year before. Freelancer Plus subscription revenue was still up 25% ([earnings call transcript](https://www.fool.com/earnings/call-transcripts/2026/11/02/upwork-upwk-q3-2026-earnings-call-transcript/)). Q4 2026 revenue is guided to $169M to $177M. [Upwork Q3 2026 release](https://www.sec.gov/Archives/edgar/data/0001627475/000162747526000053/upwork3q26-pressrelease_3q.htm)
- Fiverr's Q3 2026 revenue fell 15.8% to $90.9M and annual active buyers fell 25.8% to 2.4 million. The researcher reads this as a reason for sellers to look for other lead sources. [Staffing Industry Analysts](https://www.staffingindustry.com/news/global-daily-news/fiverr-q3-revenue-falls-158-amid-downturn-in-marketplace-segment)
- Pakistani freelancers earned a record $1.76 billion in FY26 per State Bank of Pakistan data, up 78% from $984M. The figure of "nearly three million" freelancers is an industry estimate, not a State Bank number. [The News](https://www.thenews.pk/print/1427151-freelancers-earn-record-1-76bn-in-fy26)
- Freelancer registrations with the Pakistan Software Export Board (PSEB) reached 35,300 in October 2026, up from 19,699 a year earlier. This is the only hard count of Pakistani freelancers we found. [TechJuice](https://www.techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion/)
- Agencies pay for lead flow. GigRadar sells plans at $129 and $499 a month ([GigRadar pricing](https://gigradar.io/pricing)). Getmany says 300+ agencies trust it, at $149 to $1,200 a month ([Getmany pricing](https://getmany.com/pricing)). Vollna says 4,500+ freelancers and agencies trust it, on plans from $39 to $640 a month. "Trusted by" is not the same as paying. [Vollna pricing](https://www.vollna.com/pricing) (vendor claim)
- HoneyBook told TechCrunch it reached $140M in annualised recurring revenue. Business suites for independents are a large paid market in the four countries HoneyBook serves. [TechCrunch](https://techcrunch.com/2025/03/27/why-honeybooks-140m-in-arr-may-finally-justify-its-2-4b-zirp-era-valuation) (vendor claim)
- 85% of freelancers have invoices paid late at least some of the time. The sample size is not stated. [Remote](https://remote.com/blog/contractor-management/reversing-late-payment-culture) (vendor claim)
- Counter-evidence: products priced under $25 a month have a 6.0% median monthly customer churn and keep 53.4% of customers after 12 months. This covers 980 software companies, not freelancer tools. [ChartMogul benchmarks](https://chartmogul.com/benchmarks/)
- Counter-evidence: Upwork's free MCP server lets a freelancer's own AI agent flag jobs and draft proposals. [Upwork press release](https://www.stocktitan.net/news/UPWK/upwork-talent-is-now-everywhere-ai-jiuq2rt3x07b.html)
- Counter-evidence: tools in this category close. Fiverr's own freelancer suite, Fiverr Workspace, was set to stop operating on 2026-03-01. Fiverr's help page could not be opened, so the date rests on its search snippet and on a post by Plutio, a rival suite. [Plutio migration post](https://www.plutio.com/blog/and-co-shutting-down-migration-guide) (search-snippet only; vendor claim)

#### Who already pays and how much

Two groups already pay. The research found no product that sells both halves together, but the search was shallow, so absence is not proof. Prices are as read on 2026-12-24; section 3 has the details.

- **Upwork lead and proposal tools.** Agencies pay $129 to $1,200 a month ([GigRadar](https://gigradar.io/pricing), [Getmany](https://getmany.com/pricing)). Solo freelancers pay about $8 to $39 a month for an entry plan ([Upwex](https://upwex.io/pricing/) $7.99, [Workup](https://useworkup.com/pricing) $9, [SnipeWork](https://snipework.com/pricing) $15, [UpHunt](https://uphunt.io/) $27, [Vollna](https://www.vollna.com/pricing) $39; Vollna's next plan is $79).
- **Freelancer business suites.** A solo plan costs about $12 to $36 a month ([Moxie](https://www.withmoxie.com/pricing) $12, [Bonsai](https://www.hellobonsai.com/pricing) $15, [Plutio](https://www.plutio.com/pricing) $19, [Indy](https://weareindy.com/pricing) $25, [Dubsado](https://www.dubsado.com/pricing) $35, [HoneyBook](https://www.honeybook.com/pricing) $36).
- **Others.** Upwork's own Freelancer Plus is $19.99 a month with 100 Connects ([Upwork article](https://www.upwork.com/resources/how-to-get-more-connects), search-snippet only). [LeadLoq](https://leadloq.com/), a follow-up tool, charges EUR 9 a month.
- **Reading.** A Pakistan-first product has to sit at the bottom of this range. Upwex at $7.99 and Workup at $9 are the anchors. The ceiling for individuals is probably $5 to $9 a month (researcher's estimate). All evidence of paying comes from vendors and from agency tools. None comes from Pakistani freelancers.

#### Main competitors

| Name | Price (as read on 2026-12-24) | Strength | Weakness |
|---|---|---|---|
| Upwork itself ([Freelancer Plus](https://www.upwork.com/work/freelancerplus), Uma, MCP server) | Freelancer Plus $19.99 a month (search-snippet only); MCP server free | Has the jobs and the users. Offers job alerts, the Uma proposal writer and a free MCP server for the user's own AI agent. | Upwork only. No pipeline for other lead sources. No invoices for direct clients. |
| [Workup](https://useworkup.com/pricing) | Free; Pro $9 a month; Unlimited $19 a month with 5 seats | Closest match to our lead side: one inbox across sources, weighted scoring, proposals drafted only from the user's profile, pipeline with win rates by source. Lists Upwork through the official API and a Chrome extension. | Live only since 2026-12-08. Mobile app and automations are marked "Soon". No invoices, contracts or client portal. |
| [GigRadar](https://gigradar.io/pricing) | $129 or $499 a month; $2,497 lifetime | Deepest Upwork stack: AI filtering, proposals, master inbox. Its CRM is free for its users. | Upwork only. Agency prices. Automated bidding. No contracts or invoices. |
| [Vollna](https://www.vollna.com/pricing) | $39 or $79 a month; auto-bidding $59 to $640 | Real-time Upwork filters and alerts, AI cover letters, integrations. | Upwork only. CRM lives in other tools. No invoicing. |
| [Getmany](https://getmany.com/pricing) | $149 to $1,200 a month | Agency-grade Upwork automation with CRM and analytics. | Expensive. Six to twelve month commitments. Upwork only. |
| [Upwex](https://upwex.io/pricing/) | $7.99 a month | Cheapest full Upwork assistant: fit scoring, cover letters, auto-bidding, Pipedrive sync. | A browser extension with auto-bidding, the kind of tool Upwork's bot policy warns about. Upwork only. No invoicing. |
| [UpHunt](https://uphunt.io/) | Pro $27 a month on the homepage; its [comparison page](https://uphunt.io/compare) shows an $89 a month option with 50 credits | Scored job feed and auto-apply. Publishes a lot of search content aimed at Pakistan, India and Bangladesh. | Upwork only. Auto-apply model. No CRM for other sources. |
| [SnipeWork](https://snipework.com/pricing) | Free with a 60-minute delay; $15, $29, $59 a month | Says it uses the official Upwork API. Free tier, fit score, alerts. | Upwork only. No CRM beyond proposal history. No invoicing. |
| [LeadLoq](https://leadloq.com/) | Free up to 25 active leads; EUR 9 a month | Simple lead pipeline with automatic follow-up reminders and conversion by source. | No job-lead intake, scoring, proposals or invoices. Web only. |
| [Lead To Client](https://leadtoclient.app/) | $149 one-time deal, closed 2026-12-16 | Scores public hiring requests from job boards and drafts replies the user sends by hand. | Only 2 sources were live at its last check. The page still showed 10 of 10 deals left. |
| [SolidGigs](https://solidgigs.com/) | From $29 a month, billed annually | Hand-picked leads every weekday. | A curated list, not the user's own flow. No pipeline or invoices. |
| [HoneyBook](https://www.honeybook.com/pricing) | $36, $59, $129 a month | Category leader: proposals, contracts, invoices, payments, mobile app. | Four countries only. No job-lead intake or scoring. |
| [Dubsado](https://www.dubsado.com/pricing) | $35 or $55 a month | Mature CRM with forms, proposals, contracts, invoicing and workflows. | No lead sourcing or scoring. Steep setup. |
| [Bonsai](https://www.hellobonsai.com/pricing) | $15 to $59 per user a month | All-in-one with iOS and Android apps. Owned by Zoom. | Invoices and proposals start at the second tier. No lead intake or scoring. |
| [Moxie](https://www.withmoxie.com/pricing) | $12, $25, $40 a month | Freelancer suite with pipeline, invoices, contracts and mobile apps. Low entry price. | No marketplace or job-board lead capture or scoring. |
| [Plutio](https://www.plutio.com/pricing) | $19, $49, $199 a month | Very broad suite with apps on four platforms. | Entry plan limited to 9 active clients. Complex. |
| [Indy](https://weareindy.com/pricing) | Free; Pro $25 a month | Free plan covers proposals, contracts and invoices. | No lead intake or scoring. |
| Free invoice tools: [Payoneer invoice builder](https://www.payoneer.com/resources/invoice-payment/), [Zoho Invoice](https://www.zoho.com/invoice/features/) | Free (search-snippet only) | Payoneer lets the client pay from the invoice. Zoho's free plan lists estimates, a client portal, reminders and a mobile app. | Invoicing only. No lead pipeline. |

#### How it earns

- Freemium subscription. The paid step is tied to volume and AI use, not to basic record keeping.
- Suggested tiers (proposal, not tested): Free with monthly caps on leads, AI drafts and invoices. Solo at about $6 to $9 a month. Agency at about $19 to $29 a month with 3 to 5 seats.
- Invoices carry the user's own payment details or payment link. The product never holds or moves client money. So there is no payment-processing revenue.
- Unit economics (researcher's estimate, arithmetic checked): at $8 a month and the 6.0% monthly churn from [ChartMogul](https://chartmogul.com/benchmarks/), a customer stays about 17 months and pays about $133 before fees. 1,000 paying users is about $8,000 a month and needs about 60 new payers every month just to stand still.
- Billing from Pakistan: Google Play supports Pakistan for developer and merchant registration ([Google Play help](https://support.google.com/googleplay/android-developer/answer/9306917)). Pakistan appears to stay on Play's older fee model, 15% on subscriptions, until 2027-09-30 ([Google Play fee changes](https://support.google.com/googleplay/android-developer/answer/16954621)).
- For web sales, Pakistan is not on [Paddle's unsupported list](https://www.paddle.com/help/start/intro-to-paddle/which-countries-are-supported-by-paddle) and [Polar lists Pakistan](https://polar.sh/docs/merchant-of-record/supported-countries) as a payout country. Neither guarantees approval. Apple payouts to Pakistan are not confirmed.

#### First 100 users

1. Start with 30 design partners: established freelancers and small agencies in Lahore, Karachi and Islamabad, found through LinkedIn and personal contacts. They get the product free in return for weekly feedback. The researcher suggested 10 to 15 agencies; we set 30 so the same group can serve as the decision test in section 7.
2. Co-working centres and associations. There are 135 public co-working centres in 71 cities ([TechJuice](https://www.techjuice.pk/pakistans-freelancer-export-remittances-rise-49-4-to-1-16-billion/)). Run short free sessions on tracking win rate and follow-ups, and onboard people in the room. Ask PSEB and the industry body PAFLA for a newsletter or webinar slot.
3. Urdu YouTube. Offer 5 to 10 mid-size freelancing creators a free account, an affiliate code and a demo script. The largest channel cited has about 1.14M subscribers but showed zero growth in the last 30 days ([vidIQ](https://vidiq.com/youtube-stats/channel/UCw3jwyEmeiRdkS22sOjMsSA), search-snippet only).
4. Training communities. DigiSkills says it has delivered 5.5 million+ trainings since 2018; these are enrolments, not people ([DigiSkills](https://www.digiskills.pk/), vendor claim). Share useful templates in alumni groups. Ask the admins first.
5. Free web tools for search traffic (an invoice generator, follow-up scripts, a proposal checker, a win-rate calculator in rupees) and LinkedIn posts by the founder with real numbers from design partners.
6. Do not promote in r/Upwork. Its rules ban promotion of outside tools ([subreddit tracker](https://willitstay.com/r/upwork)).
7. Expectation (researcher's estimate): 100 sign-ups in 4 to 8 weeks. 100 paying users will take several months.

#### Legal and platform risk

- **Upwork's API & MCP Terms.** These bind anyone who connects to Upwork's API or MCP server. As the fact-checkers read them ([Terms PDF](https://upwork.pactsafe.io/versions/6a7de807acdc47dbc84c4892.pdf)):
  - s.14.2: no charging for, bundling or reselling an app or feature that materially depends on Upwork's tools or content, without written consent.
  - s.4.1: search is for a specific task the user directs. Continuous monitoring is not allowed, which rules out a job-alert feed.
  - s.5.9: an agent may not rank or score job posts using criteria it chooses itself.
  - s.5.2 and s.5.3: no using content taken by scraping, browser plug-ins, OCR or screen capture, and no using Upwork content to train or retrieval-augment AI models without a licence.
  - s.5.12: no building a substitute for Upwork, no using Upwork data to contact or do business with Upwork users outside Upwork, and no tool that helps users avoid Upwork fees.
  - s.8.3: a 24-hour limit on caching.
- **Our response.** We never connect to Upwork's API or MCP server, never ship a browser extension and never fetch marketplace URLs from our servers. Leads enter only when the user pastes, shares or forwards them, or from sources whose terms allow it.
- **Open question.** The copy of the terms that was read was generated on 2026-08-13. A third party (a GitHub pull request, for which no link was recorded) says a newer version took effect on 2026-11-06. Upwork's general Terms of Service were not read, so whether a user may paste job text they can see into their own tool is not confirmed. The founder must read the current text before launch.
- **Account bans.** Upwork's bot policy makes no exception for productivity tools ([automation article](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly)). An extension or background poller would put our users' accounts at risk. This is why we build neither.
- **Circumvention.** A summary of Upwork's September 2025 terms update says sharing contact details or moving off-platform before a contract starts can lead to permanent suspension ([Eurofound record](https://apps.eurofound.europa.eu/platformeconomydb/upwork-rolls-out-ai-agent-and-updates-its-global-tos-110274)). Marketplace-sourced leads must be tagged and carry a reminder to keep communication and payment on the marketplace.
- **AI-written proposals.** The same summary says generative AI is not banned, but passing AI text off as original work where the client prohibited AI is. The user edits and sends every proposal. Drafts use only facts from the user's profile.
- **Job-board feeds.** RemoteOK and Remotive require attribution with a link back, per a [third-party article](https://dev.to/scrapemint/four-remote-job-boards-have-free-public-apis-here-is-one-schema-for-all-of-them-j1f). Read each board's own terms before shipping a feed.
- **Other.** Do not use Upwork or Fiverr in the app name or icon. The app stores client names, emails and invoice data, so it needs a privacy policy, export and deletion. Contract templates need a "not legal advice" position.

#### Difficulty to build

- **Easy** with Flutter and Supabase: accounts, workspaces, lead records, pipeline board, notes, reminders, push notifications, paste and Android share intake, a website lead form, invoice and proposal PDFs, basic proposal drafting from the user's profile.
- **Medium:** iOS share extension (needs native Swift code), inbound email and parsers for alert emails that change without notice, scoring that users trust, follow-up sequences, offline sync, seats and roles, multi-currency invoices, checking AI drafts against profile data, one subscription record across Google Play, Apple and a web seller.
- **Hard:** scope. This is three products in one (lead inbox, proposal AI, business suite), each with funded or very cheap specialists. Keeping AI cost under control at a $6 to $9 price is also hard.
- **Size (researcher's estimate):** a narrow first version takes about 3 to 4 months for 1 to 2 experienced developers. The full system takes 9 to 12 months or more for 2 to 3 people.

#### Honest weak points

- The compliant capture route is slower than rivals' feeds. Users must paste, share or forward each lead. Many will not do that for long.
- Upwork gives proposal drafting away. Its MCP server is free for every user ([Upwork press release](https://www.stocktitan.net/news/UPWK/upwork-talent-is-now-everywhere-ai-jiuq2rt3x07b.html)), and free accounts get a limited weekly allowance of Uma, its own proposal writer (search-snippet only). Any value that is only "score this Upwork job and draft a proposal" is becoming free.
- Workup launched on 2026-12-08 at $9 with a multi-source inbox and grounded proposals ([Workup](https://useworkup.com/)). Its mobile app is still marked "Soon", so native mobile is a real but short-lived gap.
- Free invoice tools exist: Payoneer's invoice builder and Zoho Invoice's free plan (both search-snippet only). Our invoice has no pay button and will be compared with these.
- Products under $25 a month see about 6.0% median monthly churn ([ChartMogul](https://chartmogul.com/benchmarks/)). Freelancers who land a long contract are likely to stop hunting and cancel (researcher's estimate).
- The marketplaces are shrinking. Upwork announced a staff cut of about 24% in May 2026. A filing of 2026-11-12 widened it to about 37% of its workforce ([SEC filing](https://www.sec.gov/Archives/edgar/data/1627475/000162747526000058/0001627475-26-000058.txt)). Fewer clients is likely to mean fewer wins per user, and users who blame the tool (researcher's estimate).
- There is no direct evidence from Pakistani freelancers, and no evidence that people want the bundle in one app. The two surveys cover German IT contractors and US workers. Blogs say Fiverr is the most used marketplace in Pakistan (not confirmed). Fiverr is not a bidding marketplace, so a lead inbox is worth less to Fiverr-first sellers.
- Base rates are poor: 14.7% of Business apps reach $1K a month within two years and the median Business app earns about $90 a month after a year ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026/)).
- Paying on Google Play in Pakistan has needed a bank card since carrier billing was suspended in 2022; the 2026 status is not confirmed ([The News](https://thenews.com.pk/print/1014814-dcb-crisis-google-changes-payment-mechanism-to-purchase-apps)). That adds friction to a $5 to $9 subscription.

#### Score

- Willingness to pay 4: agencies pay $129 to $1,200 a month for lead tools and solo freelancers pay about $8 to $40 for a lead tool or a suite; not 5 because none of that evidence comes from Pakistan.
- Pain 4: finding clients is the top challenge (62%, German sample), bidding costs money and invoices are paid late; each pain is documented, the bundle is not.
- Cheap reach from Pakistan 5: this is the founder's home market, with $1.76B in freelancer earnings, 35,300 registered freelancers, public co-working centres and Urdu channels.
- Competitor gap 3: the research found nobody selling both halves at an emerging-market price, but Workup ships the lead half at $9 and free tools cover invoicing.
- Retention 3: lead work brings users back and client records keep them, but the price band churns at 6.0% a month.
- Legal and platform safety 3: safe only while we stay off Upwork's API, MCP server and pages; the rule on pasted job text is unread.

### Idea 2: Estimate-to-invoice app for solo trades, "TradeQuote" (3.20)

A phone-first app for estimate, signature and invoice. One flat low price, unlimited documents, and permanent read access to your own records.

#### Target user

- Solo and 1 to 5 person trades businesses (handymen, painters, remodelers, landscapers, cleaners, electricians, plumbers) in the US, Canada, UK and Australia. They write estimates on site from a phone.
- US scale: 2,875,590 construction businesses with no employees in 2022 ([US Census](https://www.census.gov/library/stories/2025/05/smallest-businesses.html)).

#### Painful problem

- Joist, the default app, went from free to paid and then raised prices several times. Its entry plan is capped at 5 documents a month ([Joist pricing](https://www.joist.com/pricing/)).
- Users who cancel lose access to the app and their past invoices. Joist's own help page confirms this ([Joist help](https://support.joistapp.com/en/articles/9682737-what-happens-if-i-cancel-joist-basics)).
- Reviewers also report crashes and lost work with no autosave ([App Store review feed](https://itunes.apple.com/us/rss/customerreviews/page=1/id=592163563/sortby=mostrecent/json)). Complaints about offline use are not supported: only about 2 of 62 low-star reviews mention it.
- The fact-checker rejected the claim that unlimited invoicing costs $15 to $45 a month. Free products already offer it (see the competitor table).

#### Evidence of demand

- Joist's iOS app is estimated at about $500K a month in in-app revenue for October 2026. The same page shows download counts that look too low, which weakens trust in the figure. [Adapty](https://adapty.io/paywall-library/joist-app-for-contractors/) (modelled estimate)
- Invoice2go's iOS app is estimated at about $1M a month for September 2026. [Adapty](https://adapty.io/paywall-library/invoice2go/) (modelled estimate)
- A generic invoice and estimate app by GetPaid Inc. is estimated at $500K to $800K a month; the page gives both figures. [Adapty](https://adapty.io/paywall-library/invoice-maker-estimate-app-2/) (modelled estimate)
- A pricing tracker recorded Joist raising Basics from $8 to $10 and Pro from $15 to $16 in March 2026, then Pro to $17 in July 2026. [PricingSaaS](https://pricingsaas.com/companies/joist/diffs/2026W14)
- Of the 150 most recent written US App Store reviews of Joist, 62 gave 1 to 3 stars. Between 31 and 50 of those mention price, depending on the word list. But 78 of the 150 are 5-star, so recent reviews are mostly positive. [App Store review feed](https://itunes.apple.com/us/rss/customerreviews/page=1/id=592163563/sortby=mostrecent/json)
- Invoice Simple holds 4.87 stars from 122,877 ratings, which shows the size of the installed base. [App Store listing](https://apps.apple.com/us/app/id694831622)
- Business apps turn 2.6% of downloads into payers and earn about $35.48 per payer in the first year. Only 14.7% reach $1K a month within two years. [RevenueCat Business report](https://www.revenuecat.com/state-of-subscription-apps-2026-business)

#### Who already pays and how much

- Invoice apps, as read on 2026-12-24: [Joist](https://www.joist.com/pricing/) Basics $10 a month (5 documents), Pro $17, Elite $32, Run $70 introductory ($100 regular); a possible 25% promotion on the page is not confirmed. [Invoice Simple](https://www.invoicesimple.com/pricing) $6.99 a month (3 invoices), $14.99 (10 invoices), $21.99 unlimited. [Invoice2go](https://invoice.2go.com/pricing/) $7.99, $11.99 and $44.99 a month; only the top plan is unlimited.
- Field-service suites: [Jobber](https://www.getjobber.com/pricing/) Core is $22 a month for the first 12 months, then $29 billed annually. [Housecall Pro](https://www.housecallpro.com/pricing/) starts at $79 a month ($59 billed annually). [Tradify](https://www.tradifyhq.com/pricing) is $47 to $61 per user a month.
- AI estimating: [Handoff](https://handoff.ai/pricing) starts at $149 a month.

#### Main competitors

| Name | Price (as read on 2026-12-24) | Strength | Weakness |
|---|---|---|---|
| [Joist](https://www.joist.com/pricing/) | $10, $17, $32 a month; Run $70 introductory | The default for US contractors, 4.75 stars from 14,790 ratings. Client payments, financing, QuickBooks sync. Already has AI estimate drafting from a typed or spoken prompt. | Repeated price rises. 5-document cap on the entry plan. One login per account. Access lost after cancelling. |
| [Invoice Simple](https://www.invoicesimple.com/pricing) | $6.99, $14.99, $21.99 a month | Large installed base (122,877 App Store ratings). Very simple. | Monthly invoice caps on cheaper plans. Not built for trades. |
| [Invoice2go](https://invoice.2go.com/pricing/) | $7.99, $11.99, $44.99 a month | Well-known brand with card payments built in. | Unlimited invoicing only on the top plan. The trial needs a card. |
| [Invoice Maker, Estimate App](https://adapty.io/paywall-library/invoice-maker-estimate-app-2/) (GetPaid Inc.) | Weekly $4.99 to $9.99; monthly $9.99 and $17.99 | About 30K downloads a month and 4.8 stars from about 37K ratings. | Weekly billing is expensive over a year. Generic, not a trades workflow. |
| [Jobber](https://www.getjobber.com/pricing/) | Core $22 a month in year one, then $29 | Full field-service suite: scheduling, dispatch, payments. | Built for crews. More than a one-person business needs. |
| [Housecall Pro](https://www.housecallpro.com/pricing/) | $79 a month ($59 annual) for 1 user | Deep home-service features and online booking. | Entry price is several times an invoice app. |
| Free tools: [Wave](https://www.waveapps.com/pricing), [Square](https://squareup.com/us/en/invoices/pricing), [Zoho Invoice](https://www.zoho.com/us/invoice/pricing/) | $0 | Wave and Square include unlimited invoices. Zoho Invoice is free up to 500 invoices a year. | Not assessed in the research. |
| [Invoice Fly](https://www.invoicefly.com/pricing/) | $98.99 a year | Unlimited invoices and estimates. | Not assessed in the research. |

#### How it earns

- Suggested (proposal, not tested): a 14-day full trial, then a free tier of 3 documents a month with permanent read and export access.
- Solo at about $7.99 a month or $59.99 a year for unlimited documents. Crew at about $14.99 a month for up to 3 logins.
- Sold through the app stores and a web checkout. The app does not process customer payments; contractors attach their own payment link or bank details.
- A price-led position caps revenue at roughly $60 to $120 per user a year, so it needs volume (researcher's estimate).

#### First 100 users

1. Store listings built around long-tail terms by trade, such as "painter estimate" or "handyman invoice".
2. Comparison and switching pages on the website, with a real import of Joist client and item exports.
3. Free web tools: one estimate template generator per trade that outputs a PDF.
4. Short phone-recorded demos on YouTube Shorts, TikTok and Instagram Reels, and helpful answers in contractor communities. Offer free lifetime Solo to the first 100 in return for feedback.
5. A Spanish interface from day one for Spanish-speaking US contractors.

#### Legal and platform risk

- Low if the app never holds or moves client money. Invoice and tax formats differ by country, so start with the US, Canada, UK and Australia.
- Client names, addresses and job photos are personal data, so a privacy policy, deletion and export are needed. Drawn or typed signatures are a simple e-signature; do not market them as a legal guarantee.
- Store billing rules are in flux in the US after the Epic v. Apple case ([AppleInsider](https://appleinsider.com/articles/26/12/23/apple-insists-epic-is-asking-for-files-irrelevant-to-the-companies-lawsuit)). Check current guidelines before building billing.
- New personal Google Play accounts must run a closed test with 12 testers for 14 days before release ([Google Play help](https://support.google.com/googleplay/android-developer/answer/14151465)).

#### Difficulty to build

- **Easy:** clients, price-book items, estimates, invoices, deposits, PDFs, signature capture, photos, sharing, store subscriptions.
- **Medium:** offline-first storage with reliable sync and autosave, a client web link to approve and sign, tax and currency settings, import from Joist exports.
- **Hard:** voice or photo to estimate that is accurate against the contractor's own price book, and store ranking against apps with 15K to 123K ratings.
- **Size (researcher's estimate):** 8 to 12 weeks to a solid first version for a team of two; 4 to 5 months with AI drafting, web approval and import.

#### Honest weak points

- Two main rivals have one owner. Joist and Invoice Simple both belong to EverCommerce, a listed company ([Joist](https://www.joist.com/llm-info/)). A press release says the two brands serve over 350,000 small businesses ([Fundbox release](https://fundbox.com/newsroom/press/fundbox-evercommerce-embedded-lending-saas/), vendor claim). That owner also earns from card fees and lending ([OneCrew](https://www.getonecrew.com/post/joist-pricing), a competitor's article that quotes Joist's help centre), so it can cut subscription prices if a cheap rival gains ground.
- The headline feature already exists. Joist has AI estimate drafting and lists AI tools on its $10 plan ([Joist help](https://support.joistapp.com/en/articles/16760523)).
- Price is a weak wedge. Unlimited invoices are free at [Wave](https://www.waveapps.com/pricing) and [Square](https://squareup.com/us/en/invoices/pricing). A $59.99 plan would be undercutting free products.
- The researcher says contractors increasingly expect built-in card payments and financing, and gives no source for it. A Pakistan-based company cannot easily offer these. US evening support hours fall overnight in Pakistan.
- Trust was not researched. We assume a US tradesperson will be slow to hand their records to an unknown overseas app (our judgement, not a sourced finding).
- Churn is harsher than first presented. The six-month figure for monthly plans is probably about 26%, not 40%. 60% of annual Business subscribers do not renew the first time. Developers based in India and South-East Asia turn 1.4% of downloads into payers, against 2.6% for North America ([RevenueCat](https://www.revenuecat.com/state-of-subscription-apps-2026-business)).
- All revenue figures come from one modelled source that contradicts itself. Apple payouts to Pakistan are not confirmed.

#### Score

- Willingness to pay 4: contractors already pay $7 to $32 a month for this job, and three apps are estimated at $500K to $1M a month each.
- Pain 3: price rises and record lock-out are real, but most recent Joist reviews are 5-star.
- Cheap reach from Pakistan 2: buyers are US tradespeople who expect card payments and, in our judgement, local trust; store search is held by apps with 15K to 123K ratings.
- Competitor gap 2: unlimited invoicing is already free elsewhere and Joist already ships AI estimates; only record access after cancelling is a clear gap.
- Retention 4: client and job history builds up over years, and Business has the best first annual renewal of any category (about 40%).
- Legal and platform safety 4: low risk if the app never touches money; store billing rules are unsettled.

### Idea 3: Photo-and-barcode inventory for micro-businesses, "ShelfCount" (3.20)

A visual inventory app with photos, locations, barcode and QR labels and low-stock alerts. It is priced between "free for 100 items" and what the category leader charges, with a written price lock and free export.

#### Target user

- Owner-run and small-team businesses that hold stock or equipment but do not run it through a point-of-sale system.
- Examples from Sortly's own reviews: home stagers, salons, event and rental companies, contractors tracking tools, craft sellers, small stockrooms, schools and churches. Typical size: 1 to 5 people and 100 to 5,000 items.

#### Painful problem

- Sortly's free plan stops at 100 items and one user. The next step lists at $49 a month ($24 in the first year) ([Sortly pricing](https://www.sortly.com/pricing/)).
- The first-year discount drops from 50% to 20% after year one. Long-time customers report renewal notices of two to four times their old bill ([App Store review feed](https://itunes.apple.com/us/rss/customerreviews/page=1/id=529353551/sortby=mostrecent/json)).
- The evidence is old. In the fact-checker's re-count of the same review feed, 82 of the 111 low-star reviews date from 2020 to 2023. Only 6 written US reviews of any kind appeared in the last 12 months. Many who complain are home users.

#### Evidence of demand

- Sortly's plans cost $288, $888 and $1,788 for the first year, for 500, 2,000 and 5,000 items. [Sortly pricing](https://www.sortly.com/pricing/)
- A competitor worked out Sortly's year-two bills from its published terms: $288 becomes $470.40 and $888 becomes $1,430.40. This matches renewals that reviewers report. [Shelf.nu blog](https://www.shelf.nu/blog/sortly-pricing)
- Sortly says over 20,000 businesses trust it and holds 4.73 stars from 9,628 ratings. [App Store listing](https://apps.apple.com/us/app/sortly-inventory-simplified/id529353551) (vendor claim)
- One estimate puts Sortly's revenue at $3.1M for October 2024 ([GetLatka](https://getlatka.com/companies/sortly), modelled estimate). A company profile says Sortly passed $10M in annual recurring revenue in 2023; it is a summary page with no primary link. [Built In](https://builtin.com/company/sortly/faq/stability-growth) (vendor claim)
- BoxHero, a cheaper rival, says over 300,000 users trust it. [BoxHero pricing](https://www.boxhero.io/pricing) (vendor claim)
- In a survey of 400 US operations staff, 85% use spreadsheets to track inventory and 52.5% use only spreadsheets. But 92% say they are satisfied with their current method. [inFlow survey](https://inflowinventory.com/blog/state-of-inventory-management-2026) (vendor claim)
- About 34% of small and midsize businesses rely on manual methods and 24% on spreadsheets. The sample is 649 businesses that contacted Capterra while shopping for software. [Capterra](https://www.capterra.com/resources/inventory-management-excel/)
- Counter-evidence: Sortly's iOS in-app revenue is estimated at only $5K to $50K a month; the page gives both figures. Buyers seem to pay on the web, not in the app. [Adapty](https://adapty.io/paywall-library/sortly/) (modelled estimate)

#### Who already pays and how much

- Visual inventory apps, as read on 2026-12-24: [Sortly](https://www.sortly.com/pricing/) Advanced $49 a month list ($288 for the first year), Ultra $149 ($888), Premium $299 ($1,788). [BoxHero](https://www.boxhero.io/pricing) $24 per team a month on annual billing ($288 a year) for 3 members and 1,000 items. [Inventory Now](https://apps.apple.com/us/app/id313140115) $13.99 a month or $119.99 a year.
- Asset and order tools: [Shelf.nu](https://www.shelf.nu/pricing) has a free personal plan, Plus at $34 a month or $190 a year, and Team at $67 a month or $370 a year. [Zoho Inventory](https://www.zoho.com/us/inventory/pricing/) has a free plan, then $29 to $249 a month billed annually. [inFlow](https://www.inflowinventory.com/software-pricing) costs $69 to $699 a month.

#### Main competitors

| Name | Price (as read on 2026-12-24) | Strength | Weakness |
|---|---|---|---|
| [Sortly](https://www.sortly.com/pricing/) | Free for 100 items; $288 to $1,788 for the first year | Best-known visual inventory app. Polished photo-first design and labels. | Steep steps by item count. Discount falls after year one. Nothing between free and about $288 a year. |
| [BoxHero](https://www.boxhero.io/pricing) | Free for 100 items; $288 a year for a team | Clean product with clear add-on prices and a 30-day trial without a card. | No cheap single-user paid plan. Item add-ons raise the bill. |
| [Shelf.nu](https://www.shelf.nu/pricing) | Free personal plan; $190 or $370 a year | Free plan has unlimited assets. Open source. | Built for equipment custody, not stock quantities. |
| [Zoho Inventory](https://www.zoho.com/us/inventory/pricing/) | Free plan; from $29 a month | Real free plan with order management. | Built around sales orders, not simple photo-and-location stock. |
| [inFlow](https://www.inflowinventory.com/software-pricing) | From $69 a month | Full purchasing, sales orders and barcode workflows. | Too expensive and heavy for a micro-business. |
| [Inventory Now](https://apps.apple.com/us/app/id313140115) | $13.99 a month | Simple app for small resellers. | Small: 698 ratings, and under $1K a month in estimated revenue ([Adapty](https://adapty.io/paywall-library/inventory-now/), modelled estimate). |
| [Stock & Inventory Simple](https://play.google.com/store/apps/details?id=com.stockmanagment.next.app&hl=en_US&gl=US) | Not confirmed | 1M+ downloads and 4.6 stars from 23.1K reviews on Google Play. | Not assessed in the research. |

#### How it earns

- Suggested (proposal, not tested): free up to 100 items on one device. Solo at about $6.99 a month or $59 a year for one user and up to 2,000 items. Team at about $19 a month or $179 a year for 5 users.
- A written promise that a subscriber's price never rises by more than a small fixed percentage a year, and that export stays free.
- Sold on the web as well as in the app stores, because buyers in this category seem to pay on the web.

#### First 100 users

1. Search pages for people shopping for a replacement ("Sortly pricing", "Sortly alternative"), backed by a working importer for Sortly's export file.
2. Landing pages per use case named in the reviews: home staging, salon stock, tool tracking, craft supplies, event rental.
3. Free Google Sheets inventory templates with a one-click import into the app.
4. Short how-to videos, helpful answers in small-business and maker communities, and a Product Hunt launch.
5. Usability tests with local shops in Pakistan to harden scanning and offline use, without expecting them to pay.

#### Legal and platform risk

- Low. No payments, health data, lending or regulated records. No scraping and no dependence on another company's platform.
- Ordinary privacy duties apply to business data and staff accounts. Customers rely on the app as their record, so backups and a clear data-loss policy are needed.
- The price-lock promise becomes a commitment that must be honoured.

#### Difficulty to build

- **Easy:** items with photos, folders, tags, custom fields, camera scanning, label sheets, CSV import and export, low-stock alerts.
- **Medium:** offline-first use with safe sync so two phones cannot overwrite each other's counts, image upload queue, roles and history, a fast web table.
- **Hard:** moving large Sortly exports with photos, supporting many scanners and label printers, keeping big catalogues fast. Photo storage is the main running cost.
- **Size (researcher's estimate):** 10 to 12 weeks to a first version for a team of two; about 4 months with import, roles and a web dashboard.

#### Honest weak points

- The market is horizontal. There is no single community to reach, so growth depends on search and will be slow. The search terms are contested: BoxHero and Shelf.nu already publish Sortly comparison and pricing pages.
- The "missing middle" is partly taken by Inventory Now, Shelf.nu's free plan, Zoho's free plan and Stock & Inventory Simple.
- The pain evidence is stale. The renewal shocks of 2024 and 2025 look like a one-off move of old plans, so many switchers may already have left. Sortly is moving upmarket, and the customers it sheds are the smallest and least willing to pay.
- In-app revenue in this category is tiny, so this is a website-and-search business against funded content teams.
- A sync bug that loses stock counts would destroy trust.

#### Score

- Willingness to pay 3: businesses pay $288 a year and up, but in-app revenue is small and the users Sortly sheds pay least.
- Pain 3: the renewal shocks are real, but most complaints are three or more years old, and 92% of surveyed staff are satisfied with their current method.
- Cheap reach from Pakistan 2: no community to work, and the search terms are held by funded rivals.
- Competitor gap 3: real against Sortly and BoxHero, partly filled by four other products.
- Retention 4: the app becomes the record of what a business owns; Sortly reviewers describe staying 3 to 6 years.
- Legal and platform safety 5: no payments, no regulated data, no third-party platform.

### Idea 4: AI phone receptionist for local service businesses (3.15)

An AI voice agent on a small business's phone line. It answers every call, books appointments and sends the owner a summary.

#### Target user

- Owner-operators and 1 to 10 person local service businesses with no front desk (plumbers, heating and cooling firms, electricians, salons, small law offices) in the US, UK, Canada and Australia.
- Not medical clinics at the start, because of US health-privacy (HIPAA) cost.

#### Painful problem

- Owners are on a job or closed when the phone rings. A missed call can be a lost job.
- Vendor data sets put unanswered calls at 44% to 47% ([Invoca](https://www.invoca.com/blog/fix-your-call-answer-rate), [Quo](https://www.quo.com/blog/business-call-answer-rate/), vendor claims). The fact-checker found lower figures. CallRail's platform data says 28% on average ([CMSWire](https://www.cmswire.com/the-wire/callrail-opens-voice-assist-to-every-business-now-with-contextual-ai-texting/), vendor claim), and its 2025 benchmark put home services at 14% ([Silicon UK](https://www.silicon.co.uk/press-release/callrail-releases-report-benchmarking-marketing-efforts-for-small-businesses), vendor claim).
- A human answering service costs $255 to $1,770 a month at [Ruby](https://www.ruby.com/plans-and-pricing/).

#### Evidence of demand

- Of the calls that rang through to a person in Quo's data (38.9 million small-business calls, August to October 2026), 47% went unanswered. [Quo](https://www.quo.com/blog/business-call-answer-rate/) (vendor claim)
- Of 16.7 million missed calls, only 31% got a callback and only 15% of callers left a voicemail. [Quo](https://www.quo.com/blog/small-business-callback-statistics/) (vendor claim)
- In a survey of 1,000 US consumers, 78% had abandoned a business after an unanswered call. [CallRail](https://www.callrail.com/blog/missed-calls-cost-businesses-more-than-ever) (vendor claim)
- RingCentral's AI Receptionist reached 16,400 customers in Q2 2026, up from 11,800 the quarter before. [No Jitter](https://www.nojitter.com/contact-centers/ringcentral-strong-2q-2026-powered-by-customer-growth-across-several-products)
- Beside raised $32M and reports 20,000+ paying customers and $4M in annual recurring revenue, about $200 per customer a year. Those figures were reached with an earlier product (search-snippet only). [Fortune](https://fortune.com/2025/11/11/beside-ai-voice-startup-raises-32-million-ai-receptionist-for-small-business/) (vendor claim)
- Avoca has raised more than $125M at about a $1B valuation and has 800+ customers. [Fortune](https://fortune.com/2026/04/27/avoca-ai-agents-missed-calls-hvac-plumbing-roofing-kleiner-perkins-chen-shrivastava-braswell/)
- Counter-evidence: in a survey of 6,000 adults, 31% would hang up on an AI agent and 55% are less likely to become a customer. The sponsor sells human receptionists. [CX Today](https://cxtoday.com/in-brief/55-of-consumers-say-a-bot-answering-the-phone-makes-them-less-likely-to-buy) (vendor claim)
- Counter-evidence: only 2.4% of solo operators use an AI receptionist, and only 14% of them miss four or more calls a week (262 owners). The same survey found 68 of 80 owners who tried one still use it. [Upfirst](https://upfirst.ai/blog/state-of-voice-ai-2026) (vendor claim)

#### Who already pays and how much

- AI only, as read on 2026-12-24: [Dialzara](https://dialzara.com/pricing) $29 to $349 a month; [Rosie](https://heyrosie.com/pricing) $49 for 250 minutes; [Goodcall](https://www.goodcall.com/pricing) $79 to $299; [My AI Front Desk](https://www.myaifrontdesk.com/pricing) $99 for 200 minutes; [Beside](https://www.beside.com/pricing) $99 and $249.99; [Smith.ai](https://smith.ai/pricing/ai-receptionist) $50 for 25 calls up to $800 for 500.
- Bundled by tools owners already use: [Quo](https://www.quo.com/pricing/) includes its AI agent in $19 to $47 plans, with 10 calls free and paid call bundles after that; [Jobber](https://www.getjobber.com/pricing/) sells it as a $99 add-on; [RingCentral](https://www.ringcentral.com/pricing/ai-receptionist) sells it alone at $49 with 100 minutes; [CallRail](https://www.callrail.com/pricing) from $95.
- The going rate for a tiny business is about $29 to $149 a month (researcher's estimate from the price pages above).

#### Main competitors

| Name | Price (as read on 2026-12-24) | Strength | Weakness |
|---|---|---|---|
| [Rosie](https://heyrosie.com/pricing) | $49, $149, $299 a month | Very low price per minute. Simple self-serve setup. Mobile app. | Overage rate not shown. Sets a price ceiling a newcomer must match. |
| [Dialzara](https://dialzara.com/pricing) | $29 to $349 a month | Cheapest entry price. | High per-minute cost as usage grows. |
| [Goodcall](https://www.goodcall.com/pricing) | $79, $129, $299 a month | Flat pricing by unique caller. | Starter plan limited to one external tool. |
| [My AI Front Desk](https://www.myaifrontdesk.com/pricing) | $99 a month for 200 minutes | Built-in CRM and a reseller programme. | 3.4 of 5 from 15 reviews on [Trustpilot](https://www.trustpilot.com/review/myaifrontdesk.com), with billing and refund complaints. |
| [Smith.ai](https://smith.ai/pricing/ai-receptionist) | $50 to $800 a month | Trusted by law firms. Can pass calls to human agents. | Expensive per call. |
| [Quo](https://www.quo.com/pricing/) | Phone plans $19 to $47 per user a month | AI agent is bundled into the phone system the owner already pays for. | Only for businesses on Quo. |
| [Jobber](https://www.getjobber.com/pricing/) | $99 a month add-on | Books straight into the owner's Jobber schedule. | Only for Jobber users. |
| [RingCentral](https://www.ringcentral.com/pricing/ai-receptionist) | $49 a month with 100 minutes | 16,400 customers. Sold alone or as an add-on. | $0.50 a minute overage. |
| [Yelp Receptionist](https://www.yelp-ir.com/news/press-releases/news-release-details/2025/Yelp-Expands-AI-Features-to-Make-Local-Discovery-More-Conversational-Visual-and-Seamless/default.aspx) | From $99 a month at launch; current price not confirmed | Reaches businesses already on Yelp. | Tied to a Yelp business account. |
| [Autocalls](https://autocalls.ai/pricing) (white label) | $419 a month with 3,500 minutes | Lets anyone launch a branded receptionist; minutes at $0.09. | Part of why the market is full of look-alike resellers. |
| Urdu and English players: [Awaaz](https://www.designrush.com/agency/profile/oma-tech-studio), [CallSphere](https://callsphere.ai/blog/smb-pakistan-state-of-ai-voice-2026), [Retell](https://www.retellai.com/languages-ai/urdu-ai) | Not confirmed | Already serve the bilingual niche the researcher proposed as a wedge. | Not assessed in the research. |

#### How it earns

- Monthly subscription with included minutes or calls, plus overage and an optional setup fee.
- Realistic prices: $49 to $99 a month for 100 to 250 minutes (researcher's estimate).
- A rented voice stack costs about $0.11 to $0.14 a minute ([Retell pricing](https://www.retellai.com/pricing)). A $49 plan with 250 minutes fully used leaves roughly $11 to $18 before support (researcher's estimate).
- White-label rivals buy cheaper: $0.09 a minute at [Autocalls](https://autocalls.ai/pricing) and from about $0.07 for [My AI Front Desk](https://www.myaifrontdesk.com/pricing) partners.

#### First 100 users

1. Pick one niche and one booking integration, not all local businesses.
2. Personalised cold email with a demo agent built from the prospect's public website, sent after an after-hours missed-call audit of 50 local businesses. In the UK, marketing email to sole traders needs consent or an existing customer relationship ([ICO](https://ico.org.uk/for-organisations/direct-marketing-and-privacy-and-electronic-communications/business-to-business-marketing/), search-snippet only).
3. Sell setup as a service on freelance marketplaces. The fact-checker's search results showed many Pakistan-based sellers already doing this.
4. Partner with small web-design and local-search agencies that already have local-business clients.
5. Never cold-call US businesses with the AI voice. Outbound AI-voice calls need prior consent ([Orrick](https://www.orrick.com/en/Insights/2024/02/Did-the-FCC-Really-Ban-AI-Generated-Voice-Calls-No-But-Restrictions-Apply)).

#### Legal and platform risk

- **US phone and disclosure rules.** A 2024 FCC ruling treats AI voices as artificial under the phone-consumer law (TCPA), so outbound AI calls need prior consent; the article frames this around calls to mobile and home lines ([Orrick](https://www.orrick.com/en/Insights/2024/02/Did-the-FCC-Really-Ban-AI-Generated-Voice-Calls-No-But-Restrictions-Apply)). Several US states also require telling callers they are talking to an AI ([Retell summary](https://www.retellai.com/blog/state-ai-disclosure-laws-voice-agents), vendor claim).
- **Wiretap lawsuits.** Two California privacy class actions against AI call vendors survived motions to dismiss in 2025 ([Duane Morris](https://www.duanemorris.com/alerts/northern_district_california_allows_cipa_claims_against_ai_pizza_ordering_assistant_0825.html), search-snippet only). A law firm says early rulings have largely favoured plaintiffs ([Holland & Knight](https://www.hklaw.com/en/insights/publications/2026/08/the-wave-continues-to-build)). The vendor can be the defendant.
- **Texting.** US business texting needs a separate registration for each customer ([Twilio](https://www.twilio.com/docs/messaging/compliance/a2p-10dlc/onboarding-isv)).
- **Health data.** US clinics need signed agreements from every vendor that touches call content. One voice platform charges $2,000 a month for this ([Vapi pricing](https://vapi.ai/pricing)).
- **Getting paid.** Paddle lists "Phone services" as prohibited ([Paddle](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle)). Polar prohibits telecommunication services and restricts AI voice tools ([Polar](https://polar.sh/docs/merchant-of-record/acceptable-use)). Both web payment routes open to Pakistan may refuse this product.
- **Phone numbers.** UK local numbers need a UK address on Twilio ([Twilio UK rules](https://www.twilio.com/en-us/guidelines/gb/regulatory)).
- **Dependency.** A competing service, Breezy AI, shut down on 2026-07-25 and numbers not moved in time went dead ([Moneypenny](https://moneypenny.com/us/resources/blog/breezy-ai-shutting-down-what-to-do/), a competitor's blog).

#### Difficulty to build

- **Easy** (about 4 to 6 weeks): sign-up, business profile and FAQ editor, call log with transcripts and summaries, notifications, dashboard.
- **Medium:** wiring a rented voice platform into the backend, a number per customer, usage metering, calendar booking, call-transfer rules.
- **Hard, and not app work:** call quality (delay, interruptions, accents, wrong bookings), integrations with field-service systems that need partner approval, texting registration, 24-hour reliability with US hours falling in the Pakistan night.
- **Size (researcher's estimate):** a working first version in 8 to 12 weeks solo; something a business can trust with its main line in 4 to 6 months.

#### Honest weak points

- Crowded and commoditised. White-label platforms let anyone launch a clone in days, and the tools owners already use bundle it: Quo, Jobber, Yelp, RingCentral, CallRail.
- Outgunned on money: Avoca $125M+, Beside $32M, and Newo with $32M in total funding ([SiliconANGLE](https://siliconangle.com/2026/02/10/newo-lands-25m-bring-production-ready-ai-receptionists-small-businesses/)).
- Thin margin. Retail prices are being pushed towards the cost of a rented voice stack.
- The problem may be about half the size vendors claim, and smallest for solo operators.
- The proposed Urdu and English wedge is not empty, and we found no demand data for diaspora-run businesses.
- Trust and support. A US plumber must hand their main phone line to an unknown one-person vendor overseas.
- Payments may be a hard blocker, not just a risk. No reliable churn data exists, and call forwarding can be switched in minutes.

#### Score

- Willingness to pay 5: businesses pay $29 to $299 a month across many vendors, and incumbents report customers in the thousands.
- Pain 4: a missed call can be a lost job, but the problem is likely nearer 28% of calls than 47%.
- Cheap reach from Pakistan 2: it needs US small-business trust and card payments, and both web payment routes list the category as prohibited or restricted.
- Competitor gap 1: covered from $29 a month, bundled by incumbents, and even the Urdu niche has players.
- Retention 3: a moved number and calendar link raise switching cost, but forwarding can be changed in minutes and no solid churn data exists.
- Legal and platform safety 2: wiretap suits, disclosure laws, outbound-call rules, texting registration and health-privacy rules all land on the vendor.

### Idea 5: Licensing-exam prep for migrating nurses, Gulf exams first (2.90)

A mobile question bank with timed mock exams and an AI tutor, for the licensing exams health workers must pass to work abroad. It would start with the Gulf licensing exams (DHA for Dubai, plus DOH, MOHAP, SCFHS and QCHP).

#### Target user

- Nurses, pharmacists, lab technicians and physiotherapists trained in the Philippines, India, Pakistan, Nepal, Nigeria, Kenya or Egypt. They are preparing to work in the Gulf, or to move on to the US or Canada.
- They study on a phone around hospital shifts. Many are repeat test-takers.

#### Painful problem

- The exam is a paid gate to a much better-paid job. Failing means paying again and losing months. The Dubai exam costs USD 240 per attempt for nurses, paid in full again after a fail ([Leap Scholar](https://leapscholar.com/blog/?p=84963)).
- For the US exam (NCLEX-RN), fewer than half of first-time internationally educated candidates pass ([NCSBN statistics](https://ncsbn.org/public-files/2025_NCLEXExamStats_Final.pdf)).
- The researcher believed Gulf prep was sold mostly as static PDFs. The fact-checker found this wrong: web and mobile question banks already exist (see the competitor table).

#### Evidence of demand

- In 2025, 52,827 first-time internationally educated candidates sat NCLEX-RN and 47.3% passed. Another 40,187 repeat attempts passed at 30.5%. Pakistan had 692 first-time candidates. [NCSBN 2025 statistics](https://ncsbn.org/public-files/2025_NCLEXExamStats_Final.pdf)
- That volume is shrinking: first-time international candidates numbered 58,995 in 2024. [NCSBN 2024 statistics](https://ncsbn.org/public-files/2024_NCLEXExamStats_Final.pdf)
- Gulf prep already sells. Egy Prometric charges $51 one-time for six months of access to 3,050 nursing questions and 31 timed mocks. [Egy Prometric](https://egyprometric.com/en/question-banks/nursing/)
- A free, ad-supported Android app for the nurse exam has 100K+ downloads and 4.1 stars from 2.27K reviews. [Google Play listing](https://play.google.com/store/apps/details?id=com.msaya.prometric.test)
- Archer Review says it has 130,000+ NCLEX students in 2026, with plans from $89. [Archer Review](https://archerreview.com/nclex-rn) (vendor claim)
- Prep for one niche exam can earn real money. Tree Nerd Academy (arborist exam) shows $39,083 in revenue in the last 30 days, verified by Stripe. But it is led by a master arborist and sells to richer buyers at $60 to $229. [TrustMRR](https://trustmrr.com/startup/tree-nerd-academy)
- The closest match, a Flutter app for a French test used for Canadian immigration, shows $19,111 in the last 30 days and 969 active subscriptions. Its buyers appear to be Chinese-speaking immigrants paying Canadian prices, not workers in low-income countries. [TrustMRR](https://trustmrr.com/startup/freetcf)
- Education apps earn a median $22.82 per payer in the first year. [RevenueCat Education report](https://www.revenuecat.com/state-of-subscription-apps-2026-education)
- Counter-evidence: OpenPTE, an AI prep site for an English test built by a solo founder in Nepal, shows $21 in all-time revenue. [TrustMRR](https://trustmrr.com/startup/openpte)

#### Who already pays and how much

- Gulf exams, as read on 2026-12-24: about $49 to $51 one-time ([Egy Prometric](https://egyprometric.com/en/question-banks/nursing/), [PrometricMCQ](https://www.prometricmcq.com/nursing-mcqs/)); PDF banks at AED 199 to 379, where AED 199 is about US$54 ([Neelim](https://neelim.com/pricing)); small iOS apps at [$9.99](https://apps.apple.com/us/app/id6446863934) or with [in-app purchases of $6.99 to $69.99](https://apps.apple.com/app/id6781195402).
- US exam: [UWorld](https://nursing.uworld.com/nclex-rn/) $149 for 30 days; [Archer Review](https://archerreview.com/nclex-rn) $189 to $449 for 3 months.

#### Main competitors

| Name | Price (as read on 2026-12-24) | Strength | Weakness |
|---|---|---|---|
| [Egy Prometric](https://egyprometric.com/en/question-banks/nursing/) | $51 one-time, 6 months | 3,050 nursing questions with rationales, 31 timed mocks, web and mobile, 7-day refund. | Not assessed in the research. |
| [PrometricMCQ](https://www.prometricmcq.com/nursing-mcqs/) | $49 (list $69), 1 year | 2,500+ nursing questions and a timed practice app. | Markets "recall-based" questions. Candidates sign non-disclosure terms that exam owners enforce. |
| [Study Prometric](https://studyprometric.com/) | Not checked | 33,800+ questions across professions, spaced repetition, exam simulator, free 3-month extension. | Sells monthly "recall packs". |
| [Free Prometric nurse app](https://play.google.com/store/apps/details?id=com.msaya.prometric.test) | Free with ads | 100K+ downloads. | Not assessed in the research. |
| [Neelim](https://neelim.com/pricing) | AED 199 to 379 per bank | Covers many professions; every question has a rationale and reference. | Static PDFs with no mock engine or progress tracking. |
| [Archer Review](https://archerreview.com/nclex-rn) | $189 to $449 for 3 months | 3,100+ questions, live classes, AI tutor, pass guarantee, section for international nurses. | US-level prices. No Gulf exams. |
| [UWorld](https://nursing.uworld.com/nclex-rn/) | $149 for 30 days | The reference standard for rationales. | Most expensive. No Gulf exams. |

#### How it earns

- Suggested (proposal, not tested): free diagnostic and 10 questions a day; paid at about $14.99 a month or $34.99 for 3 months, with lower regional prices.
- The fact-checker's warning: the going price for Gulf prep is about $49 to $51 for 6 to 12 months, or free. A $14.99 monthly price sits against that.
- Later: a second exam pack per user, and seat sales to review centres and recruitment agencies. Both are unproven.

#### First 100 users

1. Facebook, WhatsApp and Telegram groups where nurses discuss Gulf exams: post a free scored 100-question mock. Group sizes are not confirmed.
2. Daily short videos: one exam-style question with its rationale, with Urdu, Hindi and Tagalog captions.
3. Free practice-test web pages per exam and specialty.
4. Referral codes for 5 to 10 nursing colleges, review centres and recruitment agencies in Karachi, Lahore and Islamabad.
5. Recruit recently passed nurses as paid question reviewers and ambassadors.

#### Legal and platform risk

- This is education, not medical advice, so the regulatory load is low. Intellectual property is the main risk. Never use leaked or "recalled" real exam questions. Write original questions from public blueprints. Exam names may be used only to describe, with a "not affiliated" notice.
- Wrong rationales damage trust fast. AI explanations must stay grounded in reviewer-approved text.
- Policy risk: Saudi quotas from 2025-10-17 require 65% to 80% Saudi staff in four allied-health professions in private facilities ([Argaam](https://www.argaam.com/en/article/articledetail/id/1850607)). Foreign nurse numbers still rose in 2024 ([GLMM](https://gulfmigration.grc.net/saudi-arabia-number-of-nurses-by-nationality-saudi-non-saudi-and-sector-of-employment-2017-2024/)).

#### Difficulty to build

- **Easy:** quiz engine, timed mocks, spaced repetition, offline caching, progress charts. About 6 to 8 weeks for two developers (researcher's estimate).
- **Hard:** content, not code. Each exam needs roughly 2,000 to 3,000 original, referenced, reviewed questions, plus an update process. That means 2 to 3 clinician reviewers for 8 to 10 weeks for the first exam (researcher's estimate).
- **Size (researcher's estimate):** about 3 to 4 months to a credible paid version for a team of 2 to 3 plus part-time reviewers.

#### Honest weak points

- Subscriptions end at the pass. The product loses every customer at the moment it succeeds.
- The claimed gap does not exist. The fact-checker found four other products and one free app that already do this. Some openly sell "recall" questions, so an honest product competes with what candidates are told is closer to the real exam.
- Buyers earn little before they migrate, and about $50 looks like the ceiling for one exam. Gulf candidate numbers are not confirmed; no official counts were found.
- The US exam, which has the best data, is a shrinking segment already served by Archer and UWorld.
- The two success stories sell to richer buyers. Neither shows nurses in Pakistan, India or the Philippines paying a subscription.
- Getting paid is not settled. Apple payouts to Pakistan are not confirmed. Google Play carrier billing in Pakistan was suspended in late 2022, so local buyers may need a bank card; the current status is not confirmed ([Dawn](https://www.dawn.com/news/1724137)).

#### Score

- Willingness to pay 3: people pay for exam prep, but Gulf prep sells at about $50 one-time or free.
- Pain 4: a fail costs USD 240 again plus months of delay, and most international candidates fail the US exam the first time.
- Cheap reach from Pakistan 4: nurse communities are reachable in English at low cost, and Pakistan's clinicians keep content cost down.
- Competitor gap 2: the fact-checker found the claimed gap wrong.
- Retention 1: customers leave when they pass.
- Legal and platform safety 3: low regulation, but rivals use recalled questions we must refuse, and clinical errors carry weight.

## 5. Also considered

A voice-first AI mock-interview coach for tech and data roles was researched but not scored in the main table.

- **What it is.** Candidates answer out loud to an AI interviewer, then get scores, a transcript and drills. Practice only, with no hidden live-answer feature.
- **Pain.** The median time from starting a job search to a first offer was 102 days in Q3 2026, in one vendor's user data ([Huntr](https://huntr.co/research/job-search-trends-q3-2026), vendor claim).
- **Who pays.** Dataford shows $38,752 in revenue in the last 30 days from 1,835 subscriptions at $29 a month or $89 a year ([TrustMRR](https://trustmrr.com/startup/dataford-inc)). But it was founded in April 2023 and is a question-bank product, not a voice coach.
- **Prices.** [Final Round AI](https://www.finalroundai.com/blog/final-round-ai-pricing) $90 a month; [Big Interview](https://www.biginterview.com/pricing) $39 for 30 days; [Hello Interview](https://www.hellointerview.com/premium) $47 for one month; [Yoodli](https://yoodli.ai/pricing) $8 a month billed annually.
- **The claimed gap was wrong.** Cheap voice mock-interview apps already exist: [Rehearsy](https://apps.apple.com/app/id6760511525) is $9.99 a month with one free interview a week. Hello Interview sells AI mock interviews at $12.50 each ([Hello Interview](https://www.hellointerview.com/live)). LinkedIn has a spoken AI interviewer ([LinkedIn help](https://www.linkedin.com/help/linkedin/answer/a8336402)).
- **Generic versions earn almost nothing.** One voice mock-interview site shows $52 in all-time revenue ([TrustMRR](https://trustmrr.com/startup/getmockinterview)).
- **Retention.** Users stop paying when they get an offer. AI apps keep 6.1% of monthly subscribers after 12 months against 9.5% for other apps ([TechCrunch](https://techcrunch.com/2026/03/10/ai-powered-apps-struggle-with-long-term-retention-new-report-shows/)).
- **Durability.** Two of the cited small successes are up for sale: Road to Offer ([TrustMRR](https://trustmrr.com/startup/road-to-offer)) and Whis AI ([TrustMRR](https://trustmrr.com/startup/whis-ai)).
- **Score.** Pay 3, pain 3, reach 4, gap 2, retention 1, legal 4. Weighted total 2.80.

## 6. Score table

Scale: 1 (worst) to 5 (best). The project lead set the scores from the evidence above.

Weights: willingness to pay 25%, pain 20%, cheap reach from Pakistan 15%, competitor gap 15%, retention 15%, legal and platform safety 10%.

| Idea | Pay | Pain | Reach | Gap | Retention | Legal | Weighted |
|---|---|---|---|---|---|---|---|
| 1. Client system for freelancers and small agencies | 4 | 4 | 5 | 3 | 3 | 3 | **3.75** |
| 2. Estimate-to-invoice app for solo trades (TradeQuote) | 4 | 3 | 2 | 2 | 4 | 4 | 3.20 |
| 3. Photo-and-barcode inventory for micro-businesses (ShelfCount) | 3 | 3 | 2 | 3 | 4 | 5 | 3.20 |
| 4. AI phone receptionist for local service businesses | 5 | 4 | 2 | 1 | 3 | 2 | 3.15 |
| 5. Licensing-exam prep for migrating nurses (Gulf exams first) | 3 | 4 | 4 | 2 | 1 | 3 | 2.90 |

Also considered, not in the main table: voice-first AI mock-interview coach (3, 3, 4, 2, 1, 4 = 2.80).

The arithmetic, shown once for idea 1:

(4 x 0.25) + (4 x 0.20) + (5 x 0.15) + (3 x 0.15) + (3 x 0.15) + (3 x 0.10) = 1.00 + 0.80 + 0.75 + 0.45 + 0.45 + 0.30 = 3.75

## 7. Decision

**We will build idea 1: the client system for freelancers and small agencies.**

### Why

- It has the highest score, 3.75. The bar for replacing it was "clearly better". Nothing reached it.
- The runner-ups are tied at 3.20, more than half a point behind.
- It is the idea where the founder's location helps most. The users are nearby, speak the founder's language and can be met in person.
- Each alternative has a problem a founder in Pakistan cannot fix cheaply:
  - TradeQuote and the receptionist need the trust of US small businesses and built-in card payments.
  - ShelfCount has no community to reach.
  - Exam prep and interview prep lose every customer at the moment of success.

### Positioning changes forced by the research

1. **It is a source-agnostic "lead to paid" pipeline, not an Upwork tool.** Upwork's API & MCP Terms (s.14.2, s.4.1, s.5.9, s.5.2, s.5.3, s.5.12 and s.8.3, as the fact-checkers read them) forbid monetising Upwork-dependent features, continuous monitoring, scoring criteria chosen by an agent, content taken by plug-in or OCR, AI training on Upwork content without a licence, and off-platform contact with Upwork users. They also limit caching to 24 hours. We will never connect to Upwork's API or MCP server, never ship a browser extension and never fetch marketplace URLs from our servers. Leads enter only when the user pastes, shares or forwards them, or from sources whose terms allow it.
2. **The user sets the scoring.** Scoring criteria and weights are set and adjustable by the user. Every score comes with plain reasons.
3. **Marketplace leads stay on the marketplace.** Marketplace-sourced leads are tagged. They carry a visible reminder to keep communication and payment on the marketplace. A summary of Upwork's terms says moving off-platform before a contract starts can lead to permanent suspension; Fiverr's rules were not read. The product must never nudge users to take marketplace clients off-platform.
4. **Best first segment.** Established freelancers and 2 to 10 person agencies with a mixed lead flow: marketplaces, LinkedIn, referrals and inbound enquiries. Start in Pakistan and South Asia, where reach is cheap. Then freelancers worldwide in countries the large suites do not serve. (Changed on 2026-12-24: see the update at the end.)
5. **We never touch client money.** Invoices carry the user's own payment details or payment link. The product never holds or moves client money.

### Weak points we accept

- The compliant capture route is slower than rivals' feeds.
- Upwork gives proposal drafting away through its free MCP server and a limited free allowance of Uma (the Uma limit is search-snippet only).
- Workup launched on 2026-12-08 at $9 with a multi-source inbox and grounded proposals. Its mobile app is still marked "Soon".
- Free invoice tools exist: Payoneer's invoice builder and Zoho Invoice's free plan (both search-snippet only).
- Products under $25 a month see about 6.0% median monthly churn (ChartMogul).
- The marketplaces are shrinking.
- There is no direct evidence from Pakistani freelancers, and no evidence that people want the bundle in one app.

These stay in this document on purpose. The defensible part of the product is the cross-source pipeline, the follow-ups and the money side. It is not Upwork job discovery.

### What would change the decision

We narrow the product to the pipeline, follow-up and invoice side for direct clients if either of these happens:

- Fewer than 10 of the first 30 design-partner freelancers still use the pipeline weekly after four weeks.
- Upwork's general Terms of Service turn out to forbid users from pasting job text they can see into their own tools.

### Update after the owner's instruction of 2026-12-24

After this document was written, the owner gave a new instruction: build nothing in Urdu, target international customers, and build a fully automated system. It is recorded word for word at the end of `docs/00_BRIEF.md` and as decisions 36 to 44 in `docs/DECISIONS.md`. The idea stays the same. Three things in this document change.

1. **The reach score for idea 1 falls, and the idea still wins.** The score of 5 for "cheap reach from Pakistan" rested on the home market: nearby users, Urdu channels and in-person meetings. With an international target those advantages no longer apply. Freelancers worldwide can still be reached at low cost in public English-language communities, so we now score reach at 3. This is our judgement, not a measured figure. The weighted total becomes (4 x 0.25) + (4 x 0.20) + (3 x 0.15) + (3 x 0.15) + (3 x 0.15) + (3 x 0.10) = 3.45. The next ideas remain at 3.20, and their reach scores were already based on buyers outside Pakistan.
2. **The first segment is international.** Point 4 under "Positioning changes forced by the research" said to start in Pakistan and South Asia. The first segment is now established freelancers and agencies of 2 to 10 people anywhere who work in English and have a mixed lead flow, with extra attention to countries the large suites do not serve. The product, website and support are in English only. The plan for the first 100 users in section 4 was written for Pakistan; the international plan will be written in `docs/LAUNCH_PLAN.md`.
3. **Automation becomes a headline feature, inside the same limits.** The app does the routine work by itself (capture, reading, scoring, sorting, drafting, follow-ups, reminders). It still never scrapes, never logs in to another site, never submits a bid, and never sends bulk messages to strangers. The compliant capture route therefore remains slower than rivals' feeds, as listed under "Weak points we accept".

The weak points grow by one: without a home market there is no group of nearby users to meet in person, so early feedback has to come from online interviews.

