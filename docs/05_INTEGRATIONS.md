# Integrations: every outside service and data source

Date: 2026-12-24. Product: Tapish (working name, decision 6). Decisions cited by number are in `docs/DECISIONS.md`.

This document lists every outside service and data source the product touches, and every one it deliberately avoids. It says what each one's terms allow, what it costs, and what we decided. It follows the owner's instruction of 2026-12-24 (decisions 36 to 44): the product is English only, the customers are international, there is one price everywhere, and the app is a fully automated system inside fixed limits.

Two facts frame everything below:

- **The customers are international.** Tapish is for freelancers and small agencies in any country who work in English (decisions 36 and 37). The price is the same everywhere (decision 38).
- **The company is run from Pakistan.** So every part about how we get paid, open accounts, pass verifications and pay tax is written for a Pakistan-based seller.

## Summary of the conclusions

Each line gives its main source. The full evidence, with every source, is in the section named in brackets.

- **The app does the routine work by itself, inside three fixed limits.** Each workspace has a level. At the default level, Assisted, the app prepares each next step and the step waits for one tap. At the Autopilot level, on the Pro and Team plans, rules send messages and documents built from templates the user approved, without a tap (decision 39). At any level, a sequence, a set of reminders or a recurring invoice that the user switched on for one record runs as the user set it up. The three limits hold at every level. Nothing is ever submitted, sent or fetched on a marketplace. Text written by AI is never sent until the user has approved that exact text. No message goes to a person who did not contact the user first and was not added as a client (decision 40). Every automatic action is mapped to the rule that allows or limits it in the section "What may run by itself". No platform, payment provider or lawyer has been asked about automatic sending; the mapping is our reading of public pages.
- **Anti-spam law differs by country, so the product follows the strictest rule found.** The United States requires a postal address and a working opt-out ([FTC](https://www.ftc.gov/business-guidance/resources/can-spam-act-compliance-guide-business)). Canada, Australia and several EU countries require consent first; the Canada, UK and Australia rules were read only as search snippets. One list of product rules covers all of them. (Section 10.1)
- **For client data our user is the controller and we are the processor.** The recommended database region is Frankfurt (decision 42). How personal data from the EU may lawfully reach a company in Pakistan was not researched and needs a lawyer. (Section 10.3)
- **A simple electronic signature is offered for ordinary business contracts only.** The law was read for the United States, the EU, the UK and Pakistan. No other country and no other kind of document was researched. (Section 10.2)
- **Invoices carry the tax the user chooses.** The app supports tax lines, tax IDs for both sides and a reverse-charge note (decision 44). It does not decide which tax applies; that is the user's responsibility. No tax rule of any country was researched. (Section 10.4)
- **The research was done for a plan that began in Pakistan.** For an international product it has gaps: tax on invoices, e-signature law outside four jurisdictions, privacy law outside the EU and California, and store prices by country were not researched. Each gap is named in section 2 and where it matters.
- **No large marketplace that was researched lets a paid third-party product pull its jobs.** Freelancer.com is a partial exception: it reviews and approves apps. Guru, Toptal, Workana and Malt were not researched. Upwork says its API is for personal and internal use only ([Upwork](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork)). Tapish connects to no marketplace. The user shares, pastes or forwards a job post. Pasting is not expressly permitted by Upwork's terms ([Upwork Legal Center](https://upwork.pactsafe.io/)), so the app tells the user that the remaining risk sits on their own marketplace account. (Section 4)
- **Three job boards are connected at launch: [Jobicy](https://jobicy.com/jobs-rss-feed), [Himalayas](https://himalayas.app/terms) and [Remote OK](https://remoteok.com/legal).** Jobicy and Himalayas say in their published terms that commercial use is allowed. No restriction was found in Remote OK's. This is our reading; nobody asked the boards. Each is shown with a visible credit and a link back. Hacker News and We Work Remotely wait for written approval. (Section 4, decision 32)
- **Our own channels need nobody's approval:** web lead form, booking page, CSV import, webhooks and a public API. They carry data-protection and anti-spam duties, listed with the feature that meets each one. (Section 5)
- **Email goes out on our own sending domain** with a private reply address per conversation. We never ask to read a user's Gmail. Sending through Gmail or Outlook is a later option that needs a verification. (Section 6, decision 17)
- **Web billing through Paddle is a bet, not a certainty.** Paddle's approval is discretionary and the only on-point report from a Pakistani founder is a rejection ([his blog post](https://alwaisy.dev/blog/paddle-to-polar/)). Apply to Paddle before any billing code is written. The fallbacks (Polar, Creem) most likely pay out in rupees, not dollars ([Polar](https://polar.sh/docs/features/finance/accounts)). (Section 7, decision 12)
- **Apple is the largest unverified item.** Nobody could confirm that Apple pays out to a Pakistani bank; Apple publishes no list ([Apple](https://developer.apple.com/help/app-store-connect/reference/banking-information/)). Enrol and try to add the bank in week 1; do no iOS billing work until the bank is accepted. (Section 7)
- **AI is Anthropic's Claude API, called only from our server.** The research's cost figure of $3.69 per active user per month is a floor that the fact-checker could not reproduce. Our own arithmetic for a Pro workspace that uses every allowance gives $4.47 a month before the model's thinking is counted, and about $15 if thinking is as heavy as in Anthropic's own example (researcher's estimate). Nobody has measured it. Anthropic's "Start" tier caps total spend at $500 a month ([rate limits](https://platform.claude.com/docs/en/api/rate-limits)). (Section 8, decision 19)
- **Fixed running cost at launch is small** (researcher's estimate): about $0.93 a month for the domain at a web-only launch. The stores add $25 once for Google Play and $99 a year for Apple. Production on Supabase Pro adds $25 a month. AI usage, payment fees and payout charges come on top and grow with use. The hosting prices were not fact-checked. (Section 9)
- **The owner has a list of accounts and approvals to start, in order**, in section 11. The slow or uncertain ones are Paddle, Apple and the Google Play closed test.

## What may run by itself

**The short answer.** The app may do, without a tap, work that stays inside the user's own workspace. Which work runs depends on the workspace's level (below). It may send a message without a tap only when four things are all true:

1. the user allowed it in advance: the workspace is at the Autopilot level, or the user switched the sending on for that one record (a sequence they started, reminders on one invoice, a recurring invoice);
2. the message is built from a template the user approved;
3. the person wrote to the user first, or the user added them as a client;
4. the lead did not come from a marketplace.

The app never does anything on a marketplace. For a client who came from a marketplace, no rule sends anything. The user can start a send for that one client only after the confirmation that decision 34 requires.

This section maps every automatic action in `docs/04_PRD.md` section 6 to the rule that allows or limits it. The PRD says what the app does. This section says why it may.

**The three levels** (decision 39). Each workspace has one.

- **Manual.** The app captures, reads and scores. It prepares nothing and sends nothing unless the user asks.
- **Assisted** (the default). The app also prepares the next step for every lead. Each prepared step waits in a list called Approvals for one tap.
- **Autopilot** (Pro and Team plans). As Assisted. In addition, messages and documents built from approved templates are sent by rules without a tap.

**How sure this is.** The research was done before Autopilot was decided. No marketplace, job board, mailbox provider, payment provider or lawyer was asked about automatic sending. Each "term or law" cell below is our reading of a rule that was written for sending or for data use in general. Each "what we do" cell is a design (proposal, not tested). The links are pages the research read, or tried to read, on 2026-12-24.

| Automatic action | Platform term or law that applies | What we do | What we never do |
|---|---|---|---|
| **Capture from the private forwarding address.** This includes mail that arrives through an auto-forward rule the user creates in their own mailbox. Every level. | Upwork: the word "forward" is not in the User Agreement v8.2 or the Terms of Use v4.12 ([Upwork Legal Center](https://upwork.pactsafe.io/)). That is not permission. Terms of Use s.3.5 and User Agreement s.3.3 are broad enough to be read against it. Upwork's [bots article](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly) counts as a bot a third-party service that sends requests to Upwork or collects data. Other marketplaces: nobody checked whether their terms mention forwarded emails. Gmail: forwarding starts only after the user confirms a message sent to the new address ([Gmail help](https://support.google.com/mail/answer/10957), not fact-checked). | The user creates the forwarding rule in their own mailbox; we cannot create it. We receive only what that mailbox sends us. The app shows Gmail's confirmation message so the user can finish. The set-up screen says that Upwork's terms do not expressly permit forwarding and that the risk is on the user's marketplace account. Each email becomes a lead in that user's workspace only, with its source label. | Read or sign in to a user's mailbox (decision 17). Send any request to a marketplace. Open a marketplace link found in a forwarded email (decision 5). Show the lead to another user or use it for training (decision 16). Follow an instruction written in the email. |
| **Capture from our own channels:** web form, booking page, inbound webhook, public API, CSV import. Every level. | No platform's terms apply. Data-protection law does: GDPR [Article 6](https://gdpr-info.eu/art-6-gdpr/) (a lawful reason to hold the data), [Article 14](https://gdpr-info.eu/art-14-gdpr/) (tell a person whose data came from someone else) and [Article 28](https://gdpr-info.eu/art-28-gdpr/) (a contract between controller and processor). Section 5.2. | A privacy notice at the form. Marketing consent is a separate box that starts unticked. Spam protection on public pages. Webhooks are signed and safe to receive twice. On import the user confirms the contacts are their own and that they have a lawful reason to hold them. The source of every lead is recorded. | Start a send from an import, a webhook or an API call. Accept bought or scraped lists. Treat submitted text as an instruction. |
| **Job-board searches on a schedule.** Jobicy, Himalayas and Remote OK only (decision 32). Every level. | [Jobicy's fair-use rules](https://jobicy.com/jobs-rss-feed): commercial use and storage are allowed with a clear credit; automated sync no more than once an hour and not at minute 00. [Himalayas terms](https://himalayas.app/terms) clause 113 and [API page](https://himalayas.app/api): commercial use without approval; the apply link unchanged; a visible link back; expired jobs removed; no passing on; calls only from a server. [Remote OK's API notice](https://remoteok.com/api) and [terms](https://remoteok.com/legal): a followed link and a source credit; no logo; refresh limits are not stated. Section 4.8. | One server job per board, once an hour, at a minute other than 00. Each listing shows "via" and the board's name, with a normal link to the listing. Apply opens the board's own link, unchanged. A closed listing is marked or removed at the next sync. The rule engine scores listings with no AI call. The user can switch any feed off. | Search any other board before it gives written permission (Hacker News and We Work Remotely wait, decision 32). Search or fetch a marketplace. Pass listings on to another site. Use a board's logo. Send Himalayas or Remote OK listings to the AI automatically. |
| **Reading a lead into fields, finding duplicates, scoring, red flags.** Every level. | Apple [guideline 5.1.2(i)](https://developer.apple.com/app-store/review/guidelines/): explicit permission before personal data is shared with a third-party AI. Anthropic's [Commercial Terms](https://www.anthropic.com/legal/commercial-terms) and [Usage Policy](https://www.anthropic.com/legal/aup) (not fact-checked). Upwork User Agreement s.3.3 makes information exchanged before a contract confidential; nobody checked whether sending a job text to an AI provider fits that clause (section 8.6). Jobicy expressly allows AI analysis; the Himalayas and Remote OK terms that were read do not mention it. | Nothing goes to the AI until the user has agreed to a notice that names Anthropic and says that reading then runs for each new lead. Reading runs on our server and has no tools; it can only return fields. The 0 to 100 score is a rule engine in the app and uses no AI (decision 20). A lead that contains instructions aimed at an AI gets a red flag. | Send text to the AI before the user agreed. Follow instructions found in a lead. Train any model on users' content. Read Himalayas or Remote OK listings automatically. |
| **Sorting and record-keeping inside the workspace.** Every level: matching a reply to its lead, status changes that are facts (Overdue, Expired, Viewed), the Today list, notifications, the weekly summary. Assisted and Autopilot only: dismissing a lead below the user's lower line, and assigning a new lead in a team. | Nothing leaves the workspace, so no sending rule applies. Notifications to the user fall under Apple [guideline 4.5.4](https://developer.apple.com/app-store/review/guidelines/): the app must work without push, a push must not carry sensitive personal information, and marketing by push needs opt-in. Section 6.7. | Each action is listed in "Done for you" with the rule that did it, and Undo is offered wherever it is possible. Dismissal by score is off until the user sets a lower line. A push says what happened, with no client name or amount unless the user turns that on. | Use push, Slack, Telegram or Discord to message a lead or a client (section 6.6). Send marketing by push. |
| **Preparing the next step for approval** (Assisted and Autopilot): a proposal draft for a strong lead, a reply draft, a personal follow-up note, a contract filled from the proposal, a project and its invoices, a request for a testimonial. | Decision 40: text written by AI is never sent until the user has approved that exact text. Anthropic's [Usage Policy](https://www.anthropic.com/legal/aup): no misrepresented credentials, and the operator answers for what an agent does (not fact-checked). Upwork Terms of Use s.3.2 and Fiverr's [AI guidelines](https://help.fiverr.com/hc/en-us/articles/34998793899665-Using-AI-on-Fiverr-Guidelines-for-freelancers-and-clients): a client's no-AI request must be honoured (section 8.7). | Every prepared item waits in Approvals. The user sends it with one tap, or edits it first. A draft may use only skills, results and clients that are in the user's profile. A "client asked for no AI" switch turns drafting off for that lead. A daily cap limits automatic drafts. | Send an AI-written draft without the user's approval of that exact text, at any level. Claim a skill or experience the user does not have. |
| **Automatic acknowledgement of an enquiry** that arrived by the web form, the booking page or email (Autopilot). | The message answers the person's own request. GDPR [Article 6](https://gdpr-info.eu/art-6-gdpr/) names steps taken at a person's request as a lawful reason. The researcher's reading is that a reply to an enquiry is not marketing if no marketing is mixed in; a lawyer must confirm this for each country (section 10.1). The US rules on a truthful sender and subject apply to it ([FTC](https://www.ftc.gov/business-guidance/resources/can-spam-act-compliance-guide-business)), and so do the mailbox providers' sender rules ([Google](https://support.google.com/a/answer/81126)). | The text is a template the user approved. It fills in fields from the user's own records only and carries no marketing. It shows the user's real name or business and a way to stop further messages. The first acknowledgement is held for the user's review. Each later one waits in the cancel window. | Repeat anything the sender wrote. Send to any address other than the person who wrote in. Let AI write the acknowledgement. Acknowledge by email a lead tagged as from a marketplace. |
| **Follow-up sequences:** started by a rule when a proposal or contract is sent (Autopilot), or by the user for one record (any level). | Anti-spam law, by country, in section 10.1: United States ([FTC](https://www.ftc.gov/business-guidance/resources/can-spam-act-compliance-guide-business)); Canada ([CRTC](https://crtc.gc.ca/eng/com500/guide.htm), search-snippet only); EU ([ePrivacy Directive, Article 13](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:02002L0058-20091219), GDPR [Article 21](https://gdpr-info.eu/art-21-gdpr/)); UK ([ICO](https://ico.org.uk/for-organisations/direct-marketing-and-privacy-and-electronic-communications/business-to-business-marketing/), search-snippet only); Australia ([ACMA](https://www.acma.gov.au/sites/default/files/2024-05/Fact%20sheet%20-%20email%20and%20SMS%20unsubscribe%20rules.pdf), search-snippet only). Mailbox providers: spam rate below 0.3%, and Yahoo expects unsubscribes honoured within 2 days ([Yahoo](https://senders.yahooinc.com/best-practices/)). Payment providers bar bulk marketing and automated outreach ([Paddle](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle), [Polar](https://polar.sh/legal/acceptable-use-policy)). | A sequence goes to one person about one proposal or contract. That person contacted the user first or was added by the user as a client. Steps use approved templates; a step that is a personal note written by AI waits in Approvals. Every safeguard listed under this table applies. Every email carries an unsubscribe link and the one-click headers. The app warns the user before a sequence starts for a contact in a country that requires consent first. | Send to a list. Send to a stranger: there is no cold outreach. Let an import or a rule take an address off the suppression list. Start a sequence from a webhook, the API or a Zapier action. Mix marketing into a follow-up. Email a marketplace client by rule. |
| **Sending a contract built from an approved template** when a proposal is accepted (Autopilot). | E-signature law in section 10.2: the US [ESIGN Act](https://www.law.cornell.edu/uscode/text/15/7001), the EU's [eIDAS Regulation](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:02014R0910-20240520) Article 25, the UK's [Electronic Communications Act 2000 s.7](https://www.legislation.gov.uk/ukpga/2000/7/section/7) and Pakistan's [Electronic Transactions Ordinance 2002](https://www.sbp.org.pk/assets/documents/laws_regulations/ETC202.pdf). No other country was researched. Marketplace rules on contact and contracts outside the platform (Upwork User Agreement s.7.1 and s.7.2; section 4.5). | The contract is built from the approved contract template and the terms of the proposal the client accepted. The client sees a statement that they agree to sign electronically and can decline. The signature is tied to one exact version of the document. When the client has signed, the user countersigns with one tap. First-send review and the cancel window apply. | Apply the user's own signature by a rule. Offer signing for the document types the laws exclude (section 10.2). Call the signature "qualified" or "advanced". Send a contract by rule to a marketplace client. |
| **Creating the project and sending the first invoice** when a contract is fully signed (Autopilot). A recurring invoice that the user switched on for one client runs at any level. | Marketplace payment rules: Upwork requires payment through Upwork for 24 months (User Agreement s.7.1, [Upwork Legal Center](https://upwork.pactsafe.io/)); Freelancer.com [User Agreement](https://www.freelancer.com/about/terms) s.22; PeoplePerHour [terms](https://www.peopleperhour.com/static/terms) s.4 (section 4.5). Payment providers bar payment services ([Paddle](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle), [Polar](https://polar.sh/legal/acceptable-use-policy)). Tax law on invoices was not researched for any country (section 10.4). | The amounts come from the signed contract. The invoice shows the user's own payment details, and the tax lines, tax IDs and reverse-charge note that the user set (decision 44). First-send review and the cancel window apply. A lead tagged as from a marketplace is skipped: its invoice waits in Approvals with that marketplace's on-platform rule (decision 34). | Hold, move or collect client money (decision 13). Decide which tax applies. Invoice a marketplace client by rule. |
| **Payment reminders** on the workspace's schedule once an invoice is sent, and **a receipt and thank-you** when a payment is recorded in full (Autopilot). The user can also switch reminders on for one invoice at any level. | The researcher's reading is that an invoice, and a reminder to an existing client about that invoice, are not marketing if no marketing is mixed in. A lawyer must confirm this for each country (section 10.1). The product applies the sender-identity and opt-out rules of section 10.1 anyway. The mailbox providers' sender rules apply (section 6.1). | Reminders follow the schedule the user set and stop when the user records the payment in full. They use approved templates, show the user's real name or business and carry an unsubscribe link. Limits, quiet hours, stop conditions and the suppression list apply. "Paid" is a record the user makes. | Add marketing to a reminder or a receipt. Keep reminding after the payment is recorded. Send reminders from our server by WhatsApp or SMS (section 6.5). Send to a marketplace client by rule. |
| **Rules the user builds in the rule builder** (Autopilot). | The same terms and laws as the rows above, according to what the rule does. Decision 40 is the outer limit. Zapier's rule 1.5 and the payment providers' rules are the reason webhooks and the API cannot send email (sections 5.3, 6.8 and 7.10). | A rule acts on an event or on a field in the workspace. Its sends use approved templates and pass through every safeguard below. Only the Owner or an Admin builds rules and approves templates. Every run is written to "Done for you". | Let text inside a job post, an email or a form change a rule or choose a recipient. Offer a "send to this list" step. Offer a step that acts on a marketplace. |
| **Anything on a marketplace:** submitting a proposal or a bid, sending a message, fetching a job or a page. **Never automatic, at any level.** | Upwork's [bots article](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly): a third-party service that sends requests to Upwork, collects data or acts faster than a person is a bot, with no exception for productivity tools. Upwork API and MCP Terms v2.5: s.4.1 (no continuous monitoring), s.5.2, s.5.9 (no scoring by an agent), s.5.12 and s.14.2 (no paid product that depends on Upwork content). Upwork Terms of Use s.3.3 (no proposal spam) and s.3.5 ([Upwork Legal Center](https://upwork.pactsafe.io/)). Fiverr's [Community Standards](https://help.fiverr.com/hc/en-us/articles/32242973123985-Our-Community-Standards): no unauthorised access, scraping or automated mass messaging. Freelancer.com [User Agreement](https://www.freelancer.com/about/terms) s.33 and s.4; its developer site says automatic bidders are not approved. PeoplePerHour's [website terms](https://www.peopleperhour.com/static/terms-of-website-use). Apple [guideline 5.2.2](https://developer.apple.com/app-store/review/guidelines/). The owner's hard rules. | The app prepares the text. The user copies it and submits it on the marketplace by hand. A marketplace lead keeps its source label for life and shows a reminder to keep messages and payment on that marketplace. Before the app helps a user email, invoice or open a portal for a client who came from a marketplace, it shows that marketplace's on-platform rule and asks the user to confirm their terms allow it (decision 34). | Submit, send or fetch anything on a marketplace. Connect to a marketplace's API or AI connector, or point users to one (decisions 5 and 33). Ship a browser extension, sign in for the user, or bid automatically. Name a marketplace as an integration or show its logo (decision 33). |

**Safeguards on every automatic send** (decision 40; PRD section 6). The rule each one answers is in brackets.

- **First-send review.** The first message any rule would send is held in Approvals, so the user sees a real example before the rule runs by itself. (The owner's brief: "a user review before the first send".)
- **Cancel window.** Each automatic send waits 10 minutes in "Scheduled", where it can be stopped. The user can set 0 to 60 minutes. (Our own limit. No law or term that was read asks for it.)
- **Sending limits.** A daily limit per workspace and a limit per recipient. Reaching a limit pauses the rule and tells the user. (Mailbox providers' spam-rate ceiling of 0.3%; the payment providers' bans on bulk sending.)
- **Quiet hours.** Nothing is sent to a client at night or at the weekend, in the client's time zone when it is known and the workspace's otherwise. The message waits for the next allowed hour. (Our own limit. No law or term that was read asks for it.)
- **Stop on reply.** A reply, an unsubscribe, an objection, a bounce, a lead marked Lost or a client marked "do not contact" stops everything queued for that person. (GDPR Article 21; the brief's "stop on reply".)
- **Unsubscribe.** A visible link and the one-click headers in every automated email. It takes effect at once. (Every opt-out rule in section 10.1.)
- **Suppression list.** One list per workspace. An address on it cannot be emailed, and an import does not remove it. (The US 10-business-day rule; GDPR Article 21.)
- **Pause switch.** One switch pauses all automatic sending for the workspace. The app pauses it by itself if bounces or complaints pass a safe level, if the AI spending cap is reached, or if the plan ends, and says why. (Mailbox providers' rules; decision 19.)
- **Sender identity.** Every email shows the user's real name or business. (Every country in section 10.1.)
- **Record.** Every automatic action is written to "Done for you" with what was done, which rule did it and why. Undo is offered wherever it is possible. A sent email cannot be unsent, and the log says so.

**Outside this table: our own emails to our users.** The business side also runs without the owner (decision 41): sign-up, trial, checkout, renewals, failed-payment retries and lifecycle emails. These are emails from us to our own users, so we are the sender that section 10.1 speaks of. Messages about the account (sign-in codes, receipts, renewal notices) carry no marketing. Any email that promotes the product carries an unsubscribe and follows the product rules in section 10.1 (proposal, not tested). The research did not look at our own lifecycle emails separately.

**The remaining risk, stated plainly.**

1. **Forwarded marketplace emails are not expressly permitted by any terms that were read.** Upwork's terms do not mention forwarding, and two of their clauses are broad enough to be read against it. An auto-forward rule moves every matching email without the user choosing each one, so it is further from "one post at a time, by hand" than a paste is. The research proposed both a deliberate forward of one email and a mailbox rule the user creates. It tested neither with a marketplace. Our reading is that a forwarding rule does not send requests to the marketplace: the marketplace sends the email to the user, and the user's mailbox passes it on. Upwork's bots article also counts a third-party service that "collects data", and whether receiving forwarded emails falls under those words is not stated. Upwork has not been asked. There is no independent data on whether any marketplace acts against users who forward its emails. If a marketplace objects, the risk is on the user's marketplace account. The set-up screen says so before forwarding is turned on (sections 4.3 and 6.2).
2. **Not every freelancer has a marketplace email to forward.** Upwork's job digest goes only to Rising Talent and Top Rated freelancers, and instant alerts need its paid Freelancer Plus plan (section 4.3).
3. **Nobody knows how a payment provider will judge Autopilot.** Polar's policy names "automated outreach" and reviews "Marketing & outreach tools" more closely. Send Paddle and Polar the real feature list and keep the written answer (section 7.10).
4. **Which messages count as marketing is a lawyer's question, country by country.** Until a lawyer answers, every message a rule sends carries the sender's identity and an unsubscribe, whatever its kind.
5. **Nothing here has been built or run.** The limits are designs. They must be tested before the Autopilot level is switched on for real users.

## 1. Summary table

Four decisions are used. The label is about permission, not about the build schedule. The build order is in `docs/04_PRD.md`.

| Decision | Meaning |
|---|---|
| **Build now** | Works at launch. Needs nobody's approval. At most the owner opens a self-service account and pastes a key on the server. |
| **Build behind an interface, switch on later** | The interface exists at launch with its fake. The real service stays off until something outside our control arrives: an approval, a verification, written permission or a paid licence. Until then it is absent from the app. |
| **User does it by hand** | We connect to nothing. The user shares, pastes or forwards content into the app, or copies text out of it. |
| **Will not build** | Ruled out by the terms, by the owner's hard rules, or by cost. |

### Lead sources

Details and sources for every row: section 4.

| Integration | Decision | Reason in one line |
|---|---|---|
| Share, paste or type a lead (from any app) | Build now | Our own feature; it sends no request to any marketplace (decision 5). |
| Upwork | User does it by hand | API is personal and internal only; paid products that depend on Upwork content need written consent. Paste is not expressly permitted; risk stated in the app (decision 16). |
| Fiverr | User does it by hand | No public developer API found; main Terms of Service could not be opened. |
| Freelancer.com | User does it by hand | Official API exists but needs app review and written permission; an adapter can be added behind `JobFeed` after approval. |
| PeoplePerHour | User does it by hand | No API found; its website terms bar manual harvesting, so paste is an unaddressed risk. |
| Guru, Toptal, Workana, Malt | User does it by hand | Terms not researched; no claim about them is safe. |
| Contra | User does it by hand | Has its own AI connector; general terms unread. |
| LinkedIn | User does it by hand | No API for this use; even paste is not expressly authorised. |
| Reddit | User does it by hand | Commercial API use needs a separate agreement with no public price; paste is an unaddressed risk. |
| Dribbble, Behance job boards | User does it by hand | Dribbble's terms ban automated and manual scraping; Behance's API is reported closed. |
| Marketplace AI connectors (Upwork, Fiverr, Freelancer.com, Contra) | Will not build | We never connect to them and never point users at them (decisions 5 and 33). |
| Jobicy feed | Build now | Fair-use terms allow storage and AI matching scores with a clear credit. |
| Himalayas feed | Build now | Terms allow commercial use without approval if the apply link is unchanged and credited. |
| Remote OK feed | Build now | Free API with a followed link back and a source credit. |
| Hacker News hiring threads | Build behind an interface, switch on later | Official API, but Y Combinator's terms do not grant commercial reuse; ask in writing first (decision 32). |
| We Work Remotely | Build behind an interface, switch on later | Its API terms may bar a job-search feature built on any of its data; ask in writing first (decision 32). |
| Remotive | Build behind an interface, switch on later | Free terms forbid showing jobs to collect sign-ups; needs approval or the paid private API. |
| Arbeitnow | Build behind an interface, switch on later | Commercial use needs contact and a monthly fee. |
| Working Nomads | Build behind an interface, switch on later | Open endpoint but no terms were found; needs written permission. |
| Adzuna | Build behind an interface, switch on later | Display behind a login needs a commercial licence; price not confirmed. |
| Jooble, The Muse, Reed.co.uk, Authentic Jobs, USAJOBS | Will not build | No readable terms, a dead API page, or not freelance work. |
| Indeed | Will not build | Partner-only; integrations need written approval and can be refused for any reason. |
| Craigslist | Will not build | Terms forbid collecting content by bots or by any manual equivalent, with fixed damages. |
| X (Twitter) | Will not build | Paid per read, no free tier, developer agreement not read. |
| Google Places | Will not build | Only the place ID may be stored; prospect lists push cold outreach (decision 15). |
| Browser extension, scraping, login automation, auto-bidding | Will not build | Owner's hard rule; marketplaces treat all of these as bots. |

### Our own channels

Details and sources for every row: section 5.

| Integration | Decision | Reason in one line |
|---|---|---|
| Web lead form | Build now | Our own page; needs a privacy notice and spam protection. |
| Booking page | Build now | Our own page (decision 18). |
| CSV import | Build now | User's own file; user confirms a lawful basis for the contacts. |
| Inbound webhook | Build now | Our own endpoint; signed and safe to receive twice. |
| Outgoing webhooks | Build now | Our own feature; signed with a timestamp. |
| Public API with keys | Build now | Our own feature; scoped keys, Pro and Team plans. |

### Messaging and calendar

Details and sources for every row: section 6.

| Integration | Decision | Reason in one line |
|---|---|---|
| Outgoing email on our sending domain (Resend) | Build now | Self-service key and DNS records; no approval (decision 17). |
| Inbound email (forwarded mail and replies) | Build now | Free Cloudflare Email Routing on our own domain. |
| Sending through Gmail | Build behind an interface, switch on later | Needs Google's sensitive-scope verification; unverified apps are capped at 100 users. |
| Sending through Outlook | Build behind an interface, switch on later | Needs Microsoft publisher verification; eligibility from Pakistan not checked. |
| Reading a user's Gmail or Outlook mailbox | Will not build | Restricted scopes need a yearly security assessment; the reply address makes it unnecessary (decision 17). |
| `.ics` calendar invites | Build now | A file format; no service involved (decision 18). |
| Calendars by iCal address | Built (decisions 247 to 250) | Reads the private addresses of Google, Outlook and Apple calendars, and gives out one. Not yet tried against the real services. |
| Google Calendar sync | Build behind an interface, switch on later | Needs Google verification; scope class not confirmed. |
| WhatsApp click-to-chat links | Build now | A link the user taps; no Meta approval. The form of the link is from WhatsApp’s help page (read 2026-12-26). |
| WhatsApp Business Platform | Build behind an interface, switch on later | Needs Meta Business Verification and App Review as a Tech Provider (decision 18). |
| Slack alerts | Build now | Unlisted Slack app with the incoming-webhook scope; no review needed. |
| Telegram alerts | Build now | A free bot; the user starts the chat. |
| Discord alerts | Build now | The user pastes a channel webhook URL. |
| Push notifications (Firebase Cloud Messaging) | Build now | Free; iOS push also needs the paid Apple membership. |
| Zapier and Make through our webhooks and API | Build now | The user builds the link with the generic webhook step; no listing needed. |
| Listed Zapier or Make app | Build behind an interface, switch on later | Zapier reviews public apps and bans integrations usable for spam. |
| SMS | Will not build | Not in the PRD; SMS rules were not researched. |

### Payments and billing

Details and sources for every row: section 7.

| Integration | Decision | Reason in one line |
|---|---|---|
| Paddle Billing (web subscriptions) | Build behind an interface, switch on later | Needs Paddle's approval of the seller and the website (decision 12). |
| Polar (fallback) | Build behind an interface, switch on later | Lists Pakistan; pays out in local currency; no RevenueCat integration. |
| Creem (second fallback) | Build behind an interface, switch on later | Lists Pakistan with payout restrictions; no RevenueCat integration. |
| Google Play Billing through RevenueCat | Build behind an interface, switch on later | Needs the developer account and a 14-day closed test with 12 testers. |
| Apple in-app purchase through RevenueCat | Build behind an interface, switch on later | Needs enrolment and a bank Apple accepts; payout to Pakistan not confirmed. |
| Stripe, Stripe Managed Payments, Lemon Squeezy, Dodo Payments | Will not build | Pakistan not supported, or closed to new sellers. |
| Taking card payments from our users' clients | Will not build | The product never holds or processes client money (decision 13). |
| Payment details on an invoice | User does it by hand | The user types their own bank, Payoneer, Wise or payment-link details and records payments. |

### AI, sign-in and infrastructure

Details and sources for every row: sections 8 and 9.

| Integration | Decision | Reason in one line |
|---|---|---|
| Anthropic Claude API (server-side) | Build now | Self-service key with prepaid credits (decision 19). |
| Supabase (database, sign-in, storage, functions, queues) | Build now | Self-service; free plan to start. |
| Sign in with Google and with Apple | Build now | Through Supabase Auth; Apple sign-in needs the paid Apple membership. Google's consent-screen checks for sign-in were not researched. |
| Passkeys | Build behind an interface, switch on later | Supabase marks them experimental. |
| Cloudflare Workers (web app and landing page) | Build now | Static files are served free. |
| Sentry (crash reports) | Build now | Free developer plan. |
| PostHog, EU cloud (product analytics) | Build now | Free monthly allowance; off until the user agrees where consent is required. |
| Codemagic (iOS builds) | Build behind an interface, switch on later | Needs the Apple membership and its signing key. |
| GitHub Actions (tests and Android, web builds) | Build now | Included minutes on the free plan. |
| UptimeRobot and healthchecks.io (uptime) | Build now | Free plans. UptimeRobot's says commercial use is allowed. |

## 2. How to read this

**This is a reading of terms, not legal advice.** Terms change, and a platform can enforce a rule more strictly than its text suggests. Section 10 must be reviewed by a lawyer before launch.

**How the research was done.** All research was done on 2026-12-24 by web search and by opening pages. Nobody was interviewed and no platform was asked for a ruling. The raw output is in `docs/research/raw/` (decision 7). Five research passes feed this document: lead sources, messaging and law, payments, backend and AI, and hosting and operations. A few single points come from the fact-checks of other passes (the idea research, competitor tools, user voices, the Flutter stack); each is marked where it is used.

**What the research does not cover for an international product.** The research was done for a plan whose first customers were in Pakistan. The product is for freelancers and small agencies in any country who work in English (decision 37). Where the research has no data for that case, this document says so and does not stretch what was found. The main gaps:

| Topic | What was read | What was not |
|---|---|---|
| Anti-spam law | United States, Canada, the European Union (France in detail), United Kingdom, Australia, Pakistan. The Canada, UK and Australia rules were seen as search snippets only. | Every other country. Whether Canada's law reaches a sender outside Canada. |
| E-signature law | United States, European Union, United Kingdom, Pakistan. | Every other country, including Canada, Australia, India and the Gulf states. |
| Privacy law | The GDPR's basic duties, California's thresholds and the status of Pakistan's data-protection bill (search-snippet only). | UK privacy law, the privacy law of any other country, and how EU personal data may be transferred to a company in Pakistan. |
| Tax on invoices (VAT, GST, sales tax) | Nothing. | All of it. The app lets the user enter tax; it does not decide which tax applies (section 10.4). |
| Where customers can pay from | Paddle's list of buyer countries (section 7.2). | Buyer countries for Polar and Creem; store price tiers and local-currency prices on Google Play and the App Store. |
| WhatsApp message prices | How Meta charges (section 6.5). | The rate for any country, checked against Meta's own rate card. |
| Speed of the Frankfurt database region | Nothing was measured. | Response times from any country (section 9.1). |
| Automatic sending (Autopilot) | The rules for sending in general. | Any platform's, provider's or lawyer's view of sending by rule. |

Facts about Pakistan as the place the company is run from (payments, payouts, tax, verifications) apply in full and are kept exact.

**What the fact-checkers did.** A separate fact-checker re-opened the cited pages for four of the five passes.

| Research pass | Fact-check result |
|---|---|
| Lead sources | The fact-checker reports 54 claims: 41 verified, 10 partly verified, 3 could not be verified, none wrong. Its list holds 53 entries, 40 of them verified. |
| Messaging and law | About 50 claims checked (51 entries in the list): 40 verified, 8 partly verified, 1 could not be verified, 2 wrong. The two wrong ones were prices: the cost of Google's security assessment and one vendor's WhatsApp per-message rates. Section 6.3 uses the assessor's prices that the fact-checker read. No WhatsApp rate is used as a planning figure (section 6.5). The part on Google Play's AI policy and Anthropic's usage policy was cut off in the fact-checker's copy and was not checked. |
| Payments | 35 claims: 31 verified, 3 partly verified, 1 could not be verified, none wrong. The fact-checker's objections are to the recommendations, and they are repeated in section 7. |
| Backend and AI | 26 claims: 19 verified, 5 partly verified, 2 could not be verified, none wrong. The two that could not be verified are the monthly AI cost total and whether Supabase accepts a card issued in Pakistan. |
| Hosting and operations | **Not fact-checked.** Every price and limit in section 9 that comes from this pass is the researcher's reading only. |

**Labels.** They mean the same as in `docs/01_IDEAS.md` section 2.

- **(vendor claim)**: the statement comes from the company itself or from a company selling a related product.
- **(search-snippet only)**: the page could not be opened; the claim rests on the short text a search engine showed.
- **not confirmed**: we looked and found no reliable source, or sources disagree. Do not rely on it.
- **(researcher's estimate)** and **(proposal, not tested)**: our own arithmetic or design. Judgement, not sourced fact.
- **not researched**: nobody looked. The document says so instead of guessing.
- **Prices** are as read on 2026-12-24. Many pages were read through an automated reader that summarises long pages. Re-open a pricing page before quoting it in public.

**Terms that could not be opened.**

- **Fiverr's Terms of Service** returned 403 to every attempt. Only Fiverr's Community Standards and help articles were read.
- **upwork.com/legal** returned a bot challenge. Upwork's legal texts were read on the host behind it, the [Upwork Legal Center](https://upwork.pactsafe.io/). Upwork help pages returned 403 and were read through Upwork's public help-centre data endpoint.
- **Guru and Workana terms** returned 403. Toptal's and Malt's terms were not read.
- **Jooble's API page** returned 403 to the fact-checker. **The Muse's** API documentation was unreadable. **Authentic Jobs'** API page returned 404. No terms were found for **Working Nomads**.
- **Reddit** showed a login wall to other research passes; its policies were read through its help-centre data endpoint.
- **The UK ICO and Canada's CRTC** pages were blocked, so the UK and Canada rows in section 10 are (search-snippet only). Australia's row is too.
- **X's developer agreement, Freelancer.com's connector terms, Contra's general terms and Google's "Workspace AI Tools Addendum"** were not read.
- **Google Play's rule on third-party content** (the counterpart of Apple's rule 5.2.2) was not checked.

**Voices that are missing.**

- No marketplace has told us in writing what it allows. Every "allowed" below is our reading of a public page.
- There is no independent data on whether marketplaces close accounts for using paste-based tools.
- No Pakistani founder was found who reports being approved by Paddle, or being paid out by Apple to a Pakistani bank.
- No lawyer, bank or tax adviser has reviewed anything here.
- No marketplace, mailbox provider or payment provider has been asked about messages sent by rule (the Autopilot level).
- Nobody measured how many usable freelance leads each job board carries.

**Terms move.** Six of the cited terms pages changed in the 60 days before 2026-12-24. Each terms entry below carries the date read. Re-read the terms of every connected source every three months and before each store submission (proposal, not tested).

## 3. The rule for every integration

This is the owner's rule 3. Every integration sits behind an interface. Each interface has a working fake. The whole app runs in Demo Mode with realistic sample data, no keys and no network (decision 28). Adding a key on the server switches the real integration on with no code change and no new app release.

Terms used here:

- **Interface**: a fixed list of operations the app calls, for example "send this email". The app does not know which service is behind it.
- **Fake**: a small working version of the interface that uses sample data and calls nobody.
- **Demo Mode**: the app running on fakes only, with no account.

Two situations exist:

1. **Demo Mode.** Every interface uses its fake inside the app. Nothing leaves the device.
2. **A real account.** The server reports which integrations have a key configured. The app builds its screens from that report. **A connection with no key configured is absent from the app. It is never shown as a dead button, a greyed-out row or a "soon" label.**

| Interface | What the fake does | What the real one needs | When it turns on |
|---|---|---|---|
| `AiProvider` | Returns fixed, realistic field extractions and proposal drafts built from the sample profile. | `ANTHROPIC_API_KEY` and prepaid credit on the Anthropic account. | When the key is set on the server. Without it, a real account has no AI buttons; the rule-based score still works on fields the user types (decision 20). |
| `EmailSender` | Puts the message in an in-app outbox the user can open and read. | `RESEND_API_KEY` and a sending domain with its DNS records verified. | When the key is set and the domain is verified. Gmail and Outlook senders are later implementations of the same interface (decision 17). |
| `InboundEmail` | Loads sample forwarded emails and sample client replies. | Mail records for our inbound domain pointing at Cloudflare Email Routing, and `INBOUND_EMAIL_SECRET`. | When the secret is set. Without it, the forwarding address and reply addresses are not shown. |
| `BillingProvider` | Keeps a local plan record so every plan state can be seen in Demo Mode. No money moves. | Paddle approval and keys for the web; RevenueCat with approved store accounts for mobile. | Per platform, when that platform's keys are set. Without them, a real account stays on Free with the 21-day trial (decision 10) and shows no buy button on that platform. |
| `PushSender` | Adds the notification to the in-app list only. | A Firebase project and its service-account credential; an Apple push key for iOS; a web push key for browsers. | Per platform, when the credential is set. |
| `ChatNotifier` (Slack, Telegram, Discord) | Writes the alert to an in-app log. | Slack: `SLACK_CLIENT_ID` and `SLACK_CLIENT_SECRET`. Telegram: `TELEGRAM_BOT_TOKEN`. Discord: nothing on our side; the user pastes a channel webhook URL. | Each channel separately, when its key is set. Discord is on once server-side webhooks are deployed. |
| `CalendarSync` | The launch implementation is real, not fake: it writes `.ics` files. In Demo Mode it writes sample invites. | Google Calendar: `GOOGLE_OAUTH_CLIENT_ID`, its secret, and a passed Google verification. | The Google implementation turns on when verification has passed and the keys are set (decision 18). |
| `JobFeed` | Serves a fixed set of sample listings, marked as samples. | Jobicy, Himalayas, Remote OK: no key (Himalayas has an optional free key). Every other board: written approval first. | When the board is named in `JOB_FEEDS_ENABLED` on the server. |
| `ExchangeRates` | A fixed table of reference rates from one stated day, shown with its date. Used only to compare and sort amounts. | A daily reference-rate feed. None is chosen yet: its terms must be read and recorded here and in `docs/DECISIONS.md` first (module 6, section 4.10). | When a feed is configured on the server. Until then the fixed table is used. |
| `CrashReporter` | Does nothing. Errors stay in the local debug log. | `SENTRY_DSN`. | When the value is present in the build. |
| `ProductAnalytics` | Does nothing. | `POSTHOG_KEY`, and the user's consent where the law requires it. | When the value is present and the user has not opted out. |
| `FileStore` | Saves files on the device. | A Supabase project with private storage buckets. | When the app is signed in to a real account. |

This table is a design (proposal, not tested). No integration has been run end to end yet.

## 4. Lead sources

A **lead** is one possible piece of work: a job post, an enquiry, a referral. A **marketplace** is a site where clients and freelancers meet and the site takes a fee (Upwork, Fiverr). A **job board** only lists openings.

### 4.1 The short version

- No large marketplace lets a paid third-party product pull its jobs. The research found one partial exception, Freelancer.com, which reviews and approves apps.
- So Tapish makes no request to any marketplace. Our servers never fetch a marketplace URL (decision 5). The product is a pipeline for leads from any source, not a tool for one marketplace (decision 4). The user brings the text in: share from the phone, paste, type, or forward an email.
- Three job boards publish terms that, on our reading, let a product like ours show their listings: Jobicy, Himalayas and Remote OK (decision 14 as narrowed by decision 32).
- Marketplace rules reach past capture. They also control how the user may contact and bill a client found there. Section 4.5 covers this.

### 4.2 Marketplaces at a glance

| Marketplace | Official API? | What its terms allow | What they forbid | Cost | Our decision |
|---|---|---|---|---|---|
| Upwork | Yes, for personal and internal use only. Also Upwork's own AI connector. | The user working by hand on Upwork's own site. Paste and email forwarding are not mentioned. | Scraping, extensions, monitoring, paid products that depend on Upwork content, scoring by an agent, off-site contact and payment. Clauses in 4.3. | API and connector are free, but not open to us. | User does it by hand. |
| Fiverr | No public developer API found (a negative, could not be verified). Fiverr has its own AI connector. | Responsible AI use by sellers. | Scraping, unauthorised access, automated mass messaging. Main Terms of Service unread. | Not applicable. | User does it by hand. |
| Freelancer.com | Yes, with app review. | Charging for your own app; "work sourcer" apps are a listed type. | Automated access without written permission; auto-bidders; aggregating listings; off-site dealing. | API price not stated. | User does it by hand. Official API only after written approval. |
| PeoplePerHour | None found (not confirmed). | On-platform messaging and payment. | Manual or automated harvesting of content. | Not applicable. | User does it by hand; paste is an unaddressed risk. |
| Guru, Toptal, Workana, Malt | not researched | not researched | not researched | not researched | User does it by hand. |
| Contra | Its own AI connector (vendor claim). Public API claims conflict (not confirmed). | not researched | not researched | not researched | User does it by hand. |

### 4.3 Upwork

**API.** Upwork has an API. Its [API key article](https://support.upwork.com/hc/en-us/articles/115015857647-How-to-request-an-API-key-from-Upwork) (updated 2026-10-28) says the API is for personal and internal use only and commercial use is not supported. A key needs $25,000 in lifetime earnings or spend, a Job Success Score of 90% or more, identity verification and a verified payment method. The cap is 40,000 requests a day, the decision takes about a week, and there is no test environment. An older article says [commercial use](https://support.upwork.com/hc/en-us/articles/17995890765459--Commercial-API-use) is offered to select partners with prior written permission. That article was last edited on 2024-01-15 and may be out of date. Upwork [stopped its RSS feeds](https://support.upwork.com/hc/en-us/articles/52052528243731-RSS-deprecation) after 20 August 2024. API calls are limited to [10 a second per IP address, and responses may not be kept beyond 24 hours](https://support.upwork.com/hc/en-us/articles/115015933428-What-are-the-API-requests-limits).

**Legal texts.** These were read at the [Upwork Legal Center](https://upwork.pactsafe.io/) on 2026-12-24.

| Text | Clause | What it says (paraphrased) |
|---|---|---|
| API and MCP Terms of Use v2.5, effective 6 Nov 2026 | s.3.2 | No building a service that competes with the marketplace. |
| | s.4.1 | Search only for a specific task the user directs. No continuous monitoring of jobs. |
| | s.5.2 | No content obtained by scraping, headless browsing, browser plug-ins, or image, screen or interface-based extraction ("Non-Official Content"), and no mixing it with content from the API or connector. |
| | s.5.3 | No AI training or retrieval on Upwork content. This does not apply to the user's own written content. |
| | s.5.9 | An agent may not, on criteria it sets itself, select, rank, score or recommend among job posts. |
| | s.5.12(a), (e), (f) | No scoring product that substitutes for Upwork; no using content to contact or deal with Upwork users off-site; no tool whose purpose or substantial effect is to help users avoid Upwork fees. |
| | s.6.2, s.6.4(d)-(e) | No sharing credentials without Upwork's written approval. An app may not make users obtain or share their own Upwork credentials (no "bring your own Upwork key"). No capturing passwords or tokens. |
| | s.8.3, s.8.6 | Cached content kept at most 24 hours; connector outputs at most 30 days. The user's own notes and proposal text are not connector outputs. |
| | s.14.1, s.14.2 | Access is free. No charging for an app that materially depends on the tools or on Upwork content without written consent. |
| | s.17.3 | Upwork may suspend access without notice. |
| Terms of Use v4.12, effective 10 Sep 2025 | s.3.5 | No robot, spider or scraper without written permission. No copying, distributing or otherwise using information found on Upwork without consent. No access through technology other than Upwork's own interface. No building a similar service. |
| | s.3.2 | Generative AI may not be used to substantially strengthen a proposal where the client restricts it or it violates someone's rights. |
| | s.3.3 | No proposal spam. No contacting people you met on Upwork outside Upwork without their permission. |
| User Agreement v8.2, effective 20 Jul 2026 | s.1.7 | Never share your password. |
| | s.3.3 | Information exchanged before a contract is confidential. |
| | s.7.1 | Payment for any relationship made through Upwork must go through Upwork for 24 months. |
| | s.7.2 | Before a contract, communicate only through Upwork. Do not give or look up direct contact details. (Not applied to Enterprise clients.) |
| Integration Terms v1.2, effective 28 Aug 2026 | s.7.4 | Upwork "may also permit other third-party applications" to access its connector. The conditions are not published. |
| Mark Use Guidelines v2.1, effective 18 Aug 2021 | whole text | The word "Upwork" may be used in plain text to describe. No logo, no use in a business name, domain or user ID, nothing that implies endorsement. |

Three of the API and MCP clauses were not read in v2.5: s.5.12(f), s.6.2 and s.17.3. The fact-checker of the idea research read them in a [PDF copy](https://upwork.pactsafe.io/versions/6a7de807acdc47dbc84c4892.pdf) of these terms on the same host. That copy was generated on 13 August 2026 and shows no effective date, so it may be older than v2.5. The other clauses were read in v2.5 and confirmed by the fact-checker of the lead-sources research.

**Automation.** Upwork's [bots article](https://support.upwork.com/hc/en-us/articles/43342677368467-Use-bots-and-other-automation-properly) (updated 2026-11-02) treats any script, extension or third-party service that sends requests to Upwork, collects data or acts faster than a person as a bot. It makes no exception for productivity tools. Its [Chrome extension guidelines](https://support.upwork.com/hc/en-us/articles/17652357074451-Guidelines-for-using-Google-Chrome-extensions) put the responsibility on the user.

**Pasting.** The terms do not mention a user copying one job post into their own notes or tools. They do not permit it either. Terms of Use s.3.5 bars copying, distributing or otherwise using information found on Upwork without consent, and User Agreement s.3.3 makes pre-contract information confidential. Both are broad enough to be read against paste. So the honest description is: **pasting is not expressly permitted by Upwork's terms, and the remaining risk is on the user's Upwork account** (decision 16). There is no independent data on whether Upwork acts against users of paste-based tools. The product keeps the risk low by design: one post at a time, started by the user, stored only in that user's workspace, never shown to another user, never used for training, and no request ever sent to Upwork.

**Forwarded emails.** The word "forward" does not appear in the User Agreement or the Terms of Use. Absence of a rule is not permission; the two clauses above could be read to cover it. This holds for one email the user forwards by hand and for a forwarding rule the user creates in their own mailbox. A rule forwards every matching email without a choice each time, so it sits further from the one-at-a-time design than a paste does. The app says so where the user sets up forwarding. The full statement of the remaining risk is in "What may run by itself". Upwork's [job digest email](https://support.upwork.com/hc/en-us/articles/219801168-How-the-Upwork-job-digest-email-works) goes only to Rising Talent and Top Rated freelancers, and [instant job alerts](https://support.upwork.com/hc/en-us/articles/36001273797907-How-to-get-instant-job-alerts) need the paid Freelancer Plus plan. Its price is reported as $19.99 a month (search-snippet only). So a freelancer outside those groups has no Upwork job email to forward.

**Not checked by anyone:** whether sending a client's job text to an AI provider fits the confidentiality clause (User Agreement s.3.3). Section 8 lists what we do to limit this.

**Wording the app shows before the first paste from a marketplace** (proposal, not tested): "Upwork's terms do not say you may copy a job post into another tool, and they do not say you may not. We never connect to Upwork or read its pages. You paste one post at a time and only you can see it. If Upwork objects, the risk is on your Upwork account."

### 4.4 Marketplace AI connectors (decision 33)

A **connector** here means the marketplace's own link to an AI assistant such as Claude or ChatGPT, built on the Model Context Protocol (MCP).

- Upwork runs an official connector for [Claude](https://support.upwork.com/hc/en-us/articles/52050708559251-How-to-use-Claude-with-Upwork) and an [MCP server](https://support.upwork.com/hc/en-us/articles/55446516654611-How-to-use-Upwork-with-AI-agents-through-MCP) with [per-user limits](https://support.upwork.com/hc/en-us/articles/56577997707923-Rate-limits-for-Upwork-MCP).
- The API and MCP Terms define a "Developer" to include anyone who connects to the MCP server. So each user who links Upwork to an AI assistant personally accepts those terms, including s.5.2.
- A user who uses the connector and also pastes or screenshots Upwork jobs into our app may breach s.5.2. Whether plain manual copy and paste counts as "Non-Official Content" is not stated.

Therefore: Tapish does not connect to any marketplace connector, does not tell users to use one, and does not build screenshot or image import of job posts. Fiverr has a [connector](https://help.fiverr.com/hc/en-us/articles/52715474121361-Using-Fiverr-MCP-in-your-AI-agent) too, and so do [Freelancer.com](https://www.freelancer.com/) and [Contra](https://contra.com/features/mcp) (vendor claim); the terms of the last two were not read.

One route is worth a single email: Integration Terms s.7.4 says Upwork may permit third-party applications. Asking Upwork what the conditions are costs nothing and commits us to nothing.

### 4.5 Rules against taking clients off the platform (decisions 16 and 34)

Tapish has invoices, payment details, a client portal and contact fields. Used on a marketplace client, these could help a user break the marketplace's rules. The rules found:

| Marketplace | Rule | Source |
|---|---|---|
| Upwork | Payment through Upwork for 24 months (User Agreement s.7.1). No direct contact details before a contract (s.7.2). | [Upwork Legal Center](https://upwork.pactsafe.io/) |
| Upwork | Sharing contact details before a contract is "circumvention" and can close the account. | [Circumvention article](https://support.upwork.com/hc/en-us/articles/360052511133-Circumvention-and-why-it-s-against-the-rules) |
| Upwork | The relationship may leave Upwork inside the 24 months only by paying a conversion fee: 13.5% of the hourly rate times 2,080 hours. Upwork's example: $30 an hour gives $8,424. | [Conversion fee article](https://support.upwork.com/hc/en-us/articles/360043723533-What-is-the-Upwork-Conversion-Fee) |
| Upwork | Taking payment off the platform can lead to suspension or closure. | [Scams FAQ](https://support.upwork.com/hc/en-us/articles/34385274054547-Scams-Frequently-Asked-Questions) |
| Freelancer.com | User Agreement s.22 "Non-Circumvention and Off-Platform Engagement", with a USD $3,000 charge in s.22.4; s.24 allows up to US$3,000 for each breach. The rest of s.22 was not read. | [User Agreement](https://www.freelancer.com/about/terms), last modified 2025-06-05 |
| Freelancer.com | A penalty of 30% of the maximum project budget for moving work off the site. | [Fees and charges](https://www.freelancer.com/feesandcharges) |
| PeoplePerHour | Messages stay in its WorkStream (s.3.1-3.2); all payments go through the site (s.4); a zero-fee scheme exists for a freelancer's own existing clients (s.8.3). | [Terms](https://www.peopleperhour.com/static/terms), last modified 2026-12-14 |
| Fiverr | A help article tells sellers to keep talking and paying on Fiverr and never to share contact details to move off the platform. The rule in its Terms of Service is not confirmed because the terms could not be opened. | [Fiverr help article](https://help.fiverr.com/hc/en-us/articles/53902507852561-Using-Fiverr-MCP-as-a-freelancer) |

Arithmetic for the Upwork example: $30 x 2,080 hours = $62,400. 13.5% x $62,400 = $8,424.

Four of these rows were found by the fact-checkers of other research passes: the Upwork conversion fee, the circumvention article and the Freelancer.com 30% figure (competitor tools), and the Scams FAQ (user voices). They were read from the pages linked, but no second person re-checked them. Freelancer.com's s.22.4 and s.24 were verified in the fact-check of the messaging-and-law research.

How the product respects these rules:

1. Every lead keeps a source label. A lead that came from a marketplace is tagged for life (decision 16).
2. A marketplace lead shows a short reminder: keep messages and payment on that marketplace.
3. Before the app helps a user email, invoice or open a portal for a client who came from a marketplace, it shows that marketplace's on-platform rule and asks the user to confirm their terms allow it (decision 34).
4. For a marketplace lead, the app drafts the message and the user copies it into the marketplace's own message box. The app sends nothing to that client unless the user has confirmed under point 3.
5. No automatic rule emails, invoices or opens a portal for a marketplace lead, at any automation level. The step goes to Approvals with the on-platform warning, and the user decides (PRD section 6; decision 40).
6. Marketing and help pages never suggest moving a client off a marketplace.
7. The product has no tool whose purpose is to avoid marketplace fees.

### 4.6 The other marketplaces

**Fiverr.** No public developer API was found. That is a negative and could not be verified. Fiverr's own connector is mostly for buyers; it has [no seller-side feed of briefs](https://help.fiverr.com/hc/en-us/articles/53902507852561-Using-Fiverr-MCP-as-a-freelancer) (article dated 2026-12-09). Its [Community Standards](https://help.fiverr.com/hc/en-us/articles/32242973123985-Our-Community-Standards) (edited 2026-07-28) bar unauthorised access methods, scraping, automated mass messaging and direct messages that promote services. Its [AI guidelines](https://help.fiverr.com/hc/en-us/articles/34998793899665-Using-AI-on-Fiverr-Guidelines-for-freelancers-and-clients) (edited 2026-07-09) allow responsible AI use, require the seller to honour a buyer's explicit no-AI request, and say misrepresenting AI use can end in permanent suspension. **Fiverr's [Terms of Service](https://www.fiverr.com/legal-portal/legal-terms/terms-of-service) were not opened by anyone.** Nothing in this document, the app or the website may state what they allow. Decision: the user shares or pastes a brief; the same risk wording as for Upwork is shown.

**Freelancer.com.** It has a public API with sign-in by OAuth and a test environment ([developer site](https://developers.freelancer.com/), undated, apparently from about 2017). Apps are reviewed in about 5 business days. Requests for single-user apps are denied. Automatic bidders are not approved. Example limits are 50 calls per 60 seconds and 1,000 per hour. The [API terms](https://www.freelancer.com/about/apiterms) (last modified 2017-12-21) let a developer charge for their own app, but not resell API access or copy the service. Cached data must be refreshed at least every 24 hours, stored data encrypted, and everything deleted when access ends. The [User Agreement](https://www.freelancer.com/about/terms) bars automated access, including through the API, without express written permission (s.33), and bars bulk messages, aggregating listings and harvesting user information (s.4). Because the developer pages are old, current approval practice is not confirmed. Decision: the user pastes. A `JobFeed` adapter is written only after Freelancer.com approves the app in writing.

**PeoplePerHour.** No official API was found (not confirmed). Its [Terms of Website Use](https://www.peopleperhour.com/static/terms-of-website-use) bar the use of manual or automated processes to crawl pages or to harvest or scrape content. The word "manual" matters: **pasting a PeoplePerHour post into a paid product is an unaddressed risk, not an allowed act.** The app shows the risk wording.

**Guru, Toptal, Workana, Malt.** Not researched. The Guru ([terms URL](https://www.guru.com/terms-of-service/)) and Workana terms returned 403; Toptal and Malt were not checked. What was found about their APIs came only from directory and scraper-vendor pages. The app treats them like any other marketplace: paste only, risk wording shown, tagged as marketplace leads.

**Contra.** Contra advertises its own [AI connector](https://contra.com/features/mcp) with a prepare-then-confirm flow (vendor claim, undated page). Its general terms were not read. Paste only.

### 4.7 Social and classified sites

| Site | API | Terms (date read: 2026-12-24) | Cost | Decision |
|---|---|---|---|---|
| LinkedIn | None open to this use. | [User Agreement](https://www.linkedin.com/legal/user-agreement) (effective 2025-11-03) s.8.2: no scraping software, bots or plug-ins; no copying, using or distributing information without the owner's consent; no automation of contacts or messages; no earning from the service or its data without consent; no "LinkedIn" in a business name, email or URL. | Not applicable. | User does it by hand. Even paste is not expressly authorised. |
| Reddit | Yes, but commercial use needs a separate agreement. | [Data API Terms](https://redditinc.com/policies/data-api-terms) (revised 2026-07-20) s.3.1: commercial use needs a separate agreement, and Reddit may charge for it. s.3.2: no earning revenue from the API without written approval, and no AI training on user content without the rights holder's permission. [Responsible Builder Policy](https://support.reddithelp.com/hc/en-us/articles/42728983564564-Responsible-Builder-Policy) (edited 2026-12-16): bars collecting Reddit data without permission "by any means (whether automated or otherwise)" for commercial use. Free access is [100 queries a minute](https://support.reddithelp.com/hc/en-us/articles/16160319875092-Reddit-Data-API-Wiki), and deleted content must be deleted. | No public commercial price. | User does it by hand. **Paste is an unaddressed risk**, and the app says so. |
| X (Twitter) | Yes, paid per use. | Developer agreement not read. | [Pricing](https://docs.x.com/x-api/getting-started/pricing.md): $0.005 per post read, $0.010 per user read, no free tier. Reading 1,000 posts costs 1,000 x $0.005 = $5. | Will not build. |
| Indeed | Partner APIs only. | [API terms](https://docs.indeed.com/legal-terms/additional-api-terms-and-guidelines): integrations must be approved in writing in advance and may be refused for any reason. | Not applicable. | Will not build. |
| Craigslist | None. | [Terms of Use](https://www.craigslist.org/about/terms.of.use) (2019-08-16): no collecting content by bots or by any manual equivalent; no redistribution; fixed damages of $3,000 a day for copying or aggregation and $25 per unsolicited email; $1,000 per violation for distributing software that helps break the rules. | Not applicable. | Will not build: no capture, import or parser for Craigslist. |

Contacting a person found on Hacker News or Reddit is processing of personal data. Under GDPR [Article 14](https://gdpr-info.eu/art-14-gdpr/) the person must be told where the data came from. Section 10 covers this.

### 4.8 Job boards we connect at launch (decision 32)

**Attribution** means showing where a listing came from. All three boards require it.

| | Jobicy | Himalayas | Remote OK |
|---|---|---|---|
| Source of the rules | [API page, fair-use section](https://jobicy.com/jobs-rss-feed) (updated 2026-11-26) | [API page](https://himalayas.app/api) and [Terms](https://himalayas.app/terms) clause 113 (last updated December 2026) | [API legal notice](https://remoteok.com/api) and [Terms](https://remoteok.com/legal) (updated 2026-12-21) |
| Key needed | No | No. A free key raises limits. | No |
| Commercial use | Allowed without individual permission | Allowed without prior approval | No restriction found in the texts read |
| Credit we must show | "Jobicy" named clearly as the original source; never present a listing as our own | A visible link to the job on Himalayas, or to himalayas.app as the source | "Remote OK" named as the source, on the same screen as the data |
| Link rule | On the free API, the apply link must keep pointing to the Jobicy listing | Every apply action must use the supplied `applicationLink` unchanged | A normal, followed link (no "nofollow") to the job's Remote OK URL |
| Logo | not researched | not researched | No logo without written permission; the name is fine |
| Storage | May store with no fixed period if closed jobs are marked unavailable | May cache; must remove expired jobs | Not stated |
| AI scoring | Expressly allowed: AI may analyse jobs and produce matching scores | Not stated for products; clause 30A covers a personal AI assistant | Not stated |
| Refresh rule | Automated sync no more than once an hour; do not schedule at minute 00; limit 30 requests a second per IP | 60 requests a minute and 10,000 a day with a key; 20 jobs per request; call only from our server | Not stated |
| Delay | Listings appear 3 hours after posting; 7-day window | Not stated | Not stated |
| No onward sharing | No spam networks or misleading job databases | No passing jobs to other boards, aggregators, Google Jobs or LinkedIn Jobs; show only in apps we operate | Not stated |
| Cost | Free. A commercial key costs $0.010 once per job for the direct application link; status checks are free. | Free | Free |

Read again on 2026-12-26 while building. Built as said here, with these choices: Jobicy is asked for
its newest 1,000 listings each hour; Himalayas only for contract and temporary work, 200 an hour;
Remote OK for the one page that it gives. No listing is sent to the AI by itself.

How the product follows these rules (written before building):

- One scheduled server job per board, once an hour, at a minute other than 00. The app never calls a board directly.
- Each feed lead shows "via Jobicy", "via Himalayas" or "via Remote OK" in plain text, with a visible link to the listing on that board. The link is a normal link.
- The Apply button opens the board's own link, unchanged. We never swap in a direct employer link.
- A closed or expired listing is marked closed or removed at the next sync.
- Feed listings are never sent onward to any other site, feed or search engine.
- No board's logo is used anywhere.
- Feed listings arrive as structured data, so the rule engine scores them without any AI call (decision 20). Jobicy's terms expressly allow AI analysis. The Himalayas and Remote OK terms that were read do not mention it for a product like ours. For those two, a listing's text goes to the AI only when the user asks for it for that one listing. Automatic reading and automatic drafting (PRD section 6) skip listings from these two boards.
- The user can switch any feed off.

**Expect a thin feed.** When the fact-checker fetched it, Remote OK returned about 100 listings, mostly employment roles. The share of freelance and contract work on Jobicy and Himalayas is unknown. Nobody measured lead volume. Until someone does, plan on the feeds as a small extra.

### 4.9 Job boards that wait

| Board | What was found | What must happen first |
|---|---|---|
| Hacker News hiring threads | Official [API](https://raw.githubusercontent.com/HackerNews/API/master/README.md), no key, no rate limit at present. The code repository carries an [MIT licence](https://raw.githubusercontent.com/HackerNews/API/master/LICENSE), which covers the repository, not the comments. The [Y Combinator terms](https://www.ycombinator.com/legal/) bar commercial use unless authorised, scraping and data mining, and harvesting contact details for unsolicited messages. | Written permission from Hacker News (hn@ycombinator.com). |
| We Work Remotely | The [RSS page](https://weworkremotely.com/remote-job-rss-feed) lets anyone use the feed with links back. But the [API terms](https://weworkremotely.com/api-terms-and-guidelines) say not to use the API "or any We Work Remotely data" to build a job-search service or hiring tools, and bar copying, saving or storing. That wording can reach feed data in a lead inbox. | Written permission (hello@weworkremotely.com). |
| Remotive | Free [API](https://remotive.com/remote-jobs/api) with a link back and credit. Listings are delayed 24 hours. No onward submission. **Showing the jobs in order to collect sign-ups or email addresses is a breach.** At most about 4 fetches a day; more than 2 requests a minute is blocked ([README](https://raw.githubusercontent.com/remotive-com/remote-jobs-api/main/README.md)). | Written permission to show listings inside a signed-in app, or the paid private API. Its price is not published. |
| Arbeitnow | Free [API](https://www.arbeitnow.com/blog/job-board-api) (page updated 2026-12-10), no key. Commercial use needs contact and a monthly fee in euros. A one-person project. | A commercial agreement. Fee not confirmed. |
| Working Nomads | An open [data endpoint](https://www.workingnomads.com/api/exposed_jobs/) that returned 37 jobs. No terms or legal notice were found. | Written permission. |
| Adzuna | A free key is for evaluation. A [commercial licence](https://developer.adzuna.com/docs/terms_of_service) is needed to show listings behind a login or paywall, to show full descriptions, or for lead generation. Each listing must carry an Adzuna label of at least 116 by 23 pixels that links to Adzuna. Contacting advertisers is barred. | A commercial licence. Price not confirmed. |

Until the permission exists in writing, the board is not named in `JOB_FEEDS_ENABLED` and does not appear in the app.

### 4.10 Job boards we will not connect

| Board | Reason | Source |
|---|---|---|
| Jooble | Access by request form; no terms, limits or costs on the page; the fact-checker got 403. Remotive names Jooble among the sites its jobs may not be passed to. | [Jooble API page](https://jooble.org/api/about) |
| The Muse | API documentation could not be read. | [The Muse](https://www.themuse.com/developers/api/v2) |
| Reed.co.uk | Key by registration, results capped at 100, no terms on the page. | [Reed](https://www.reed.co.uk/developers/jobseeker) |
| Authentic Jobs | API page returned 404. | [Authentic Jobs](https://authenticjobs.com/api/) |
| USAJOBS | Open licence, but US federal employment, not freelance work. | [USAJOBS terms](https://developer.usajobs.gov/guides/terms-of-service) |
| Dribbble | Terms ban automated and non-automated scraping. The user may paste; the risk wording is shown. | [Dribbble terms](https://dribbble.com/terms) |
| Behance | API reported closed to new clients (search-snippet only). | [Forum thread](https://wordpress.org/support/topic/api-behance-not-available/) |

### 4.11 Google Places (decision 15)

Google Places could list local businesses as prospects. It is left out of version 1 for two reasons.

1. **Storage.** The [Maps Platform Terms](https://cloud.google.com/maps-platform/terms) (2026-08-26) s.3.2.3 bar saving business names, addresses and reviews, bar caching, bar using the content to train or test AI, and bar building a listings or directory product. The [service terms](https://cloud.google.com/maps-platform/terms/maps-service-terms) (2026-12-16) and the [Places policies](https://developers.google.com/maps/documentation/places/web-service/policies) allow only the place ID to be kept indefinitely. A saved prospect list is therefore not allowed.
2. **Purpose.** A list of businesses that never asked to hear from the user pushes toward cold outreach, which the product does not offer.

Cost, for the record ([pricing](https://developers.google.com/maps/billing-and-pricing/pricing)): Text Search Pro is $32 per 1,000 requests after 5,000 free a month; Place Details Enterprise is $20 per 1,000 after 1,000 free. Phone and website are [Enterprise fields](https://developers.google.com/maps/documentation/places/web-service/data-fields). An open-data alternative, [Overture Maps](https://docs.overturemaps.org/attribution/), was noted but not checked.

### 4.12 App store rule 5.2.2 and trademarks (decision 33)

- Apple's [App Review Guideline 5.2.2](https://developer.apple.com/app-store/review/guidelines/) says an app that uses, accesses, earns from access to, or displays content from a third-party service must be "specifically permitted to do so under the service's terms of use". A reviewer can ask for proof. A feature described as "Upwork capture" or "Fiverr capture" could be refused.
- Google Play's equivalent rule was not checked.
- Upwork's Mark Use Guidelines allow the plain word "Upwork" for description only. The brand rules of Fiverr and Freelancer.com were not checked. LinkedIn bars its name in business names and URLs.

So the apps and store listings:

- never name a marketplace as an integration,
- never show a marketplace logo,
- describe capture as "share or paste any job post or enquiry",
- use a marketplace's name only as a plain-text source label that the user picks for their own lead,
- do not use a marketplace's name in the product name, domain, store title or keywords.

For the three connected job boards, our reading is that their published terms permit the feature, and the links in 4.8 are what we would show a reviewer. Jobicy and Himalayas state that commercial use is allowed. Remote OK's API notice sets conditions (a followed link and a source credit) and the texts read say nothing against commercial use. Apple has not been asked, so whether a reviewer accepts this is not confirmed.

### 4.13 Sources nobody researched

Wellfound, FlexJobs, Remote.co, Twine, Bark, Thumbtack, Codeable, 99designs, freelancermap and Truelancer; national job boards in any country (the research named Rozee.pk, Mustakbil and Bayt and read none of them); job communities on Telegram, Discord and Slack; and the job APIs of hiring systems (Greenhouse, Lever, Ashby, Recruitee, SmartRecruiters, Workable). None has a feed in the product. A user can still paste a post from any of them, and the general risk wording applies.

How rival tools get Upwork jobs was not researched. One says it works through an account the agency authorises ([GigRadar blog](https://gigradar.io/blog/upwork-api), search-snippet only).

## 5. Our own channels

These are channels we build and run ourselves: the web lead form, the booking page, CSV import, the inbound webhook, outgoing webhooks and the public API. No platform's terms apply to them. Data-protection law and anti-spam law do.

Terms used here:

- **Personal data**: anything about a person who can be identified, such as a name or an email address.
- **Controller**: the party that decides why and how personal data is used. For lead and client data, that is our user (the freelancer or agency).
- **Processor**: the party that handles the data on the controller's instructions. For lead and client data, that is us.
- For our users' own account, billing and usage data, we are the controller.
- **Webhook**: a message one system sends to another over the web when something happens.

### 5.1 The channels

| Channel | What it is | Plan (from `docs/04_PRD.md`) |
|---|---|---|
| Web lead form | A form at our own address that the user links to or embeds on their site. A submission becomes a lead. | Free has 1 form; Pro and Team are unlimited. |
| Booking page | A public page where a client picks a time slot. A booking becomes a lead and a calendar invite. | Counted with forms: Free has 1; Pro and Team are unlimited. |
| CSV import | The user uploads a spreadsheet file of their own contacts or leads. | Not limited in the PRD's plan table. |
| Inbound webhook | Another system posts a lead to a private address of the workspace. | Pro and Team. |
| Outgoing webhooks | We post events (for example, a lead was created or an invoice was paid) to an address the user gives. | Pro and Team. |
| Public API with keys | A documented interface for the user's own scripts and tools. | Pro and Team. |

### 5.2 Duties and how each is met

The measures in the right-hand column are the researcher's engineering recommendations (proposal, not tested). The legal reading needs a lawyer (section 10). The GDPR links are to an unofficial consolidated copy; public documents should cite the official text on EUR-Lex.

| Duty | Where it comes from | Applies to | How the product meets it |
|---|---|---|---|
| A lawful reason to hold the data | GDPR [Article 6](https://gdpr-info.eu/art-6-gdpr/). For an enquiry, the natural reasons are steps taken at the person's request before a contract, or legitimate interests. Consent is the reason for optional marketing. | Form, booking page | The form collects an enquiry only. Marketing consent is a separate box that starts unticked. It is never bundled with the enquiry. |
| Tell the person who holds their data and why | GDPR Article 13 (from the researcher's general knowledge, not a page read on the day) | Form, booking page | A short notice sits at the form: who receives the data, why, and a link to the user's own privacy notice. |
| Tell people whose data came from someone else | GDPR [Article 14](https://gdpr-info.eu/art-14-gdpr/): the controller must tell the person who holds the data, why, on what legal basis, from what source, and their rights. | CSV import, webhook, API, referrals, leads from public posts | On import the user must confirm they have a lawful reason to hold the contacts. The app records the source of every lead. The first email to such a contact carries a line saying where the user got the address. |
| A written contract between controller and processor | GDPR [Article 28](https://gdpr-info.eu/art-28-gdpr/) | All channels | Our terms include a data processing agreement. A public page lists our sub-processors (section 10.3). |
| Collect only what is needed | Data-protection principle (researcher's recommendation) | Form, booking page | Default fields are name, email and message. The user adds more fields on purpose. |
| Keep a record of consent | Researcher's recommendation | Form | We store the consent text version, the time and the form it came from. |
| Let people get out | GDPR [Article 21](https://gdpr-info.eu/art-21-gdpr/): a person may object to direct marketing at any time. | All channels | A workspace suppression list. A contact on it cannot be emailed, and importing the contact again does not remove them from it. |
| Do not keep data for ever | Researcher's recommendation | All channels | A retention setting per workspace; export and delete tools on every plan. |
| No bought or scraped lists | Owner's hard rule; payment providers' rules (section 7.10) | CSV import, API | The import screen asks the user to confirm the contacts are their own. Our acceptable-use terms ban bought and scraped lists. Import never starts a send. |
| Keep spam out of the form | Good practice | Form, booking page | A hidden trap field, rate limits per address, validation on the server and a challenge test. The challenge provider is not chosen: its price and terms were not researched. |
| Prove a webhook is genuine | Owner's brief: signed, safe to receive twice | Inbound and outgoing webhooks | Each message carries a signature made with a shared secret and a timestamp. Old timestamps are refused. Each message has an ID, so a repeat is ignored. |
| Limit what a key can do | Good practice | Public API | Keys are created per workspace, limited to chosen actions, shown once, stored hashed, and can be replaced at any time. |
| Outside text must never act | Owner's hard rule | All channels | Text arriving by form, webhook, API, CSV or email is stored and shown. It is never treated as an instruction to the assistant or to an automation. |
| One workspace never sees another's data | Owner's hard rule | All channels | Row-level security on every table; every form, key and webhook address belongs to one workspace. |

### 5.3 Anti-spam duties on these channels

- A confirmation sent to a person who has just submitted a form or booked a slot answers their own request. It carries no marketing.
- Any later email to that person follows the rules in section 6.1 and section 10.1: real sender identity, a working unsubscribe, the suppression list, sending limits and a review before a first sequence goes out.
- Outgoing webhooks and the public API can create and update records. They cannot send email to a list. This keeps the API from becoming a bulk-mail tool and matters for Zapier's rules (section 6.8) and the payment providers' rules (section 7.10).

### 5.4 Data leaving the EU

The recommended database region is Frankfurt (decision 42), so client data would be stored in the EU. That does not settle the question of transfers.

- Our company is in Pakistan, and the service is run from there.
- Pakistan is not on the European Commission's [list of countries with an adequacy decision](https://commission.europa.eu/law/law-topic/data-protection/international-dimension-data-protection/adequacy-decisions_en) (search-snippet only).
- The researcher's general understanding is that EU personal data would then need standard contractual clauses. The mechanics were not researched.
- Whether keeping the database in Frankfurt changes what is needed was not researched.
- Where each sub-processor keeps and handles data was not researched, with one exception: PostHog's EU cloud keeps analytics data in the EU (section 9.4).

A lawyer must settle this before we sell to EU customers. Section 10.3 sets out what is established and what is not.

## 6. Messaging and calendar

### 6.1 Outgoing email on our own sending domain (decision 17)

**How it works** (proposal, not tested). Every email the product sends for a user leaves from an address on a domain we control. The "From" line shows the user's own name followed by "via Tapish". The "Reply-To" line is a private address made for that one conversation. When the client replies, the reply reaches our server, is shown in the app, is forwarded to the user's own mailbox, and stops any follow-up sequence for that client. This gives "stop on reply" without reading anybody's mailbox.

**Why not send as the user's own Gmail address from our servers.** Gmail applies a strict policy to mail that claims to be from gmail.com but was not sent by Google, so such mail is treated as suspect ([Google sender guidelines](https://support.google.com/a/answer/81126)).

**Terms.**

- **SPF**: a public record listing which servers may send mail for a domain.
- **DKIM**: a digital signature on each email that proves the domain sent it and that it was not changed.
- **DMARC**: a public record telling receivers what to do when SPF and DKIM do not match the visible sender, and where to send reports.
- **Alignment**: the domain in the visible "From" line matches the domain proved by SPF or DKIM.
- **One-click unsubscribe**: two email headers (`List-Unsubscribe` and `List-Unsubscribe-Post`) that let the mail program show an unsubscribe button that works with one click.

**The bulk-sender rules of the large mailbox providers.**

| Provider | For every sender | For senders of 5,000 or more a day | Source |
|---|---|---|---|
| Gmail | SPF or DKIM; valid forward and reverse DNS; encrypted delivery (TLS); spam rate below 0.3%, aiming below 0.1%; do not put gmail.com in "From". | SPF and DKIM and DMARC (a policy of "none" is accepted), with alignment; one-click unsubscribe headers and a visible unsubscribe link on marketing mail. | [Google](https://support.google.com/a/answer/81126) |
| Yahoo | The same pattern; spam rate below 0.3%. | The same, and unsubscribe requests honoured within 2 days. | [Yahoo](https://senders.yahooinc.com/best-practices/) |
| Outlook.com | Not stated in what was read. | SPF, DKIM and DMARC for domains sending more than 5,000 a day, from 5 May 2025. Mail that fails goes to Junk; rejection was announced for a later date. | [Microsoft](https://techcommunity.microsoft.com/blog/microsoftdefenderforoffice365blog/strengthening-email-ecosystem/4399730) |

At launch we will send far fewer than 5,000 emails a day. We meet the higher standard anyway, because all users share one sending domain and one bad sender can hurt everyone's delivery.

**What we set up and do** (proposal, not tested):

1. A sending subdomain used for nothing else, with SPF and DKIM records from the sending service and a DMARC record. The DMARC policy starts at "none" with reports on, and is tightened after the reports are clean.
2. Sign-in emails (codes and links) go through the same service on a separate subdomain, so a problem with user mail cannot block sign-in.
3. Every automated email (a sequence step, a reminder, an acknowledgement or any other message sent by a rule) carries a visible unsubscribe link and the two one-click headers. An unsubscribe takes effect at once.
4. Every email shows the user's real name or business name. A postal address is required before a user can run a sequence or switch on any rule that sends email, and it is shown in the footer of those emails (section 10.1).
5. A workspace suppression list blocks all later sends to an address.
6. A low daily sending limit per workspace, lower still for a new workspace. Sending pauses by itself when bounces or complaints rise.
7. The first send of every sequence and of every automatic rule is held until the user has reviewed and approved it (PRD section 6). This is the brief's "user review before the first send".
8. No list sends. An email goes to one client about one conversation, and only to a person who contacted the user first or whom the user added as a client (decision 40).
9. Automatic sends use only templates the user approved in advance. Text written by AI is never sent until the user has approved that exact text (decision 40). Each automatic send waits in a cancel window, 10 minutes by default, and respects quiet hours (PRD section 6).

**Service and cost.** Resend for sending; details and limits are in section 9.2.

### 6.2 Inbound email

Two kinds of mail come in:

- **Replies** to the per-conversation address described above.
- **Forwarded mail**: each workspace has a private import address. The user forwards a job-alert email or a client enquiry to it, one at a time or through a forwarding rule they create in their own mailbox. The app turns each email into a lead for the user to review.

Rules:

- Inbound mail is untrusted text. It can create a lead or add a message to a conversation. Nothing written in it can send, approve, change or pay anything, and neither the assistant nor an automation rule follows instructions found in it.
- The arrival of a message is an event, not an instruction. A reply stops that client's follow-ups. At the Autopilot level a new enquiry can trigger the acknowledgement the user approved in advance, which never repeats what the sender wrote (PRD section 6).
- When a user sets up automatic forwarding in Gmail, Gmail sends a confirmation message to the forwarding address ([Gmail help](https://support.google.com/mail/answer/10957); from the hosting research, not fact-checked). The app must show that message to the user so they can finish the setup.
- Forwarding a marketplace's emails is not expressly permitted by Upwork's terms (section 4.3). Nobody checked whether any other marketplace's terms mention it. The setup screen says so, and says that the risk is on the user's marketplace account ("What may run by itself").
- We never open a marketplace link found in a forwarded email (decision 5). The lead is made from the text of the email only.
- **Not researched:** how to detect a forged sender on inbound mail. Until that is designed and tested, a reply is matched to a conversation only by its private address, and nothing in a reply is trusted beyond that.

Service: Cloudflare Email Routing with an Email Worker (section 9.2).

### 6.3 Sending through Gmail or Outlook, later

A later option is to send mail from the user's own Gmail or Outlook mailbox. Both routes fit behind `EmailSender`. Neither is on at launch.

**Gmail.** Google sorts permissions ("scopes") into classes ([Gmail scopes](https://developers.google.com/workspace/gmail/api/auth/scopes)):

| Scope | Class | What it allows |
|---|---|---|
| `gmail.send` | Sensitive | Send mail as the user. Nothing else. |
| `gmail.readonly`, `gmail.modify`, `gmail.compose`, `gmail.metadata` and the full-mailbox scope | Restricted | Read or change the mailbox. |

- An app that has not passed verification shows a warning screen and can gain only 100 new users over the whole life of the Google project; the count cannot be reset ([Google](https://support.google.com/cloud/answer/15549945)).
- **Sensitive-scope verification** needs a homepage, a privacy policy on the same domain, proof of domain ownership, a written reason for each scope and an unlisted demo video. Google says it takes up to 10 days, which is not a guarantee. No fee is mentioned ([Google](https://developers.google.com/identity/protocols/oauth2/production-readiness/sensitive-scope-verification)).
- **Restricted-scope verification** adds a security assessment by an outside firm whenever the data is stored on or passes through a server. It is repeated at least every 12 months and takes several weeks ([Google](https://developers.google.com/identity/protocols/oauth2/production-readiness/restricted-scope-verification), [assessment page](https://support.google.com/cloud/answer/13465431)).

**The cost of the security assessment.** One Google page quotes $500 to $4,500 ([Google](https://developers.google.com/health/app-verification)). That is not a ceiling. One assessor's own price page, opened by the fact-checker on 2026-12-24, lists a one-time first-level (AL1) assessment at $675, a premium AL1 plan at $855, an enterprise AL1 plan at $4,500 and an enterprise second-level (AL2) plan at $5,400 ([TAC Security](https://tacsecurity.com/google-casa-cloud-application-security-assessment/), vendor list prices). Google's page says apps are assigned to AL1 or AL2 from user count, scopes and other signals, and that the level may rise later. It does not say who assigns it. Which level we would get is not confirmed. Budget only on a written quote.

**Why we do not ask for Gmail read access** (decision 17):

1. It needs the restricted class: a yearly outside assessment costing from several hundred to several thousand dollars, before any revenue.
2. We do not need it. The per-conversation reply address already tells us when a client has replied.
3. Reading a whole mailbox to find a few client emails is more access than the job needs.
4. Google's data policy limits what an app may do with mailbox data: no advertising, no selling, no AI training beyond the user's own personal model, tokens encrypted at rest ([policy](https://developers.google.com/workspace/workspace-api-user-data-developer-policy)).
5. Google's new rule for AI tools (below) makes mailbox data plus AI a moving target.

**Google's rule for AI tools from 1 February 2027.** A [Workspace Updates post](https://workspaceupdates.googleblog.com/2026/11/mcp-servers-cli-standardized-usage-tiers-now-available.html) of 24 November 2026 says AI agents and similar tools must reach Workspace data through Google's own MCP servers or command-line tool, with technical enforcement from 1 February 2027. The [pricing page](https://developers.google.com/workspace/guides/quota-pricing) says outside AI agents that call the ordinary APIs directly are held to the standard quota tier from that date. One [news article](https://ppc.land/google-forces-outside-ai-agents-onto-its-workspace-servers-from-february-1/) says a "Workspace AI Tools Addendum" covers any service that uses an AI model on user data. The addendum itself was not read. **Whether a product that sends Gmail or Calendar data to an AI model counts as such a tool is not confirmed.** Consequences for us:

- At launch we use no Google Workspace data at all, so the rule does not touch us.
- Before "Connect Gmail" or "Connect Google Calendar" is built, the addendum must be read.
- Until then, the design rule is: data fetched from a user's Google account is never sent to the AI model.

**Gmail API cost.** The standard tier is free. Charges from 1 April 2027 apply only to projects that enrol in the higher tier and exceed large daily allowances ([quota](https://developers.google.com/workspace/gmail/api/reference/quota)).

**No password route.** Asking users for a mail password is not an option. Google's app passwords need 2-Step Verification, are not recommended by Google and are unavailable on many accounts ([Google](https://support.google.com/accounts/answer/185833)). Microsoft 365 turns off password sign-in for sending mail by default at the end of January 2027 ([Microsoft](https://techcommunity.microsoft.com/blog/exchange/updated-exchange-online-smtp-auth-basic-authentication-deprecation-timeline/4489835)).

**Outlook.** Through Microsoft Graph, the permission to send as the signed-in user (`Mail.Send`) does not need an administrator's consent ([permissions](https://learn.microsoft.com/en-us/graph/permissions-reference)). In practice the app must be **publisher-verified**: where Microsoft's stepped-up consent is on, users cannot approve a new unverified app that asks for more than sign-in. Publisher verification needs a verified Microsoft AI Cloud Partner Program account, an app registered under a work or school account, our own domain and multi-factor sign-in. Microsoft does not charge for it ([publisher verification](https://learn.microsoft.com/en-us/entra/identity-platform/publisher-verification-overview), updated 2026-12-05). Mail and calendar calls are [not metered](https://learn.microsoft.com/en-us/graph/metered-api-list); the limit is [10,000 requests per 10 minutes per app and mailbox](https://learn.microsoft.com/en-us/graph/throttling-limits). **Not checked:** whether the Partner Program accepts a sole proprietor in Pakistan.

### 6.4 Calendar

**`.ics` files at launch (decision 18).** An `.ics` file is a standard calendar invite that Google Calendar, Outlook and Apple Calendar all open. The booking page and meeting reminders attach one. No account link and no approval are needed.

**Google Calendar sync, later.** Google's [scope page](https://developers.google.com/workspace/calendar/api/auth) lists the Calendar scopes without saying which class each is in. Two vendor pages say the main calendar scopes are "sensitive", which would mean verification but no yearly assessment ([Nylas](https://developer.nylas.com/docs/cookbook/use-cases/build/oauth-scopes-email-calendar/), [Activepieces](https://www.activepieces.com/blog/google-calendar-api-setup-quotas-and-pricing-2026)) (vendor claim). The class of the narrower scopes, such as free-or-busy only, is not confirmed. The answer is on the "Data Access" page of the Google Cloud Console and must be read there before design. The API is free on the standard tier; the higher tier charges $0.25 per 1,000 requests above 1,000,000 a day from 1 April 2027 ([quota](https://developers.google.com/workspace/calendar/api/guides/quota)). The AI-tools rule in 6.3 applies to Calendar data too.

Design rules for the booking page (researcher's recommendation): show only free and busy slots, never event titles; ask for the narrowest scope; check the slot is still free at booking time; keep the booking as our own record.

**Outlook calendar** sits with Outlook sending: the same Microsoft verification covers `Calendars.ReadWrite`.

### 6.5 WhatsApp

**At launch: click-to-chat links only (decision 18).** A click-to-chat link opens WhatsApp on the user's own phone with the client's number and a draft message filled in. The user presses send. The message goes from the user's own WhatsApp account, by the user's own hand, one at a time. We send nothing. The terms that govern these links were not researched.

**What the full platform would need.** To send WhatsApp messages from our server for our users, we would have to become what Meta calls a **Tech Provider**:

- Meta Business Verification of our company; App Review with two demo videos; advanced access to two WhatsApp permissions; and Meta's Embedded Signup flow ([Tech Provider steps](https://developers.facebook.com/docs/whatsapp/solution-providers/get-started-for-tech-providers), [Embedded Signup](https://developers.facebook.com/docs/whatsapp/embedded-signup), [overview](https://developers.facebook.com/documentation/business-messaging/whatsapp/solution-providers/overview)).
- Onboarding is capped at 10 new customers in any 7 days until further verification, then 200.
- Each customer brings their own number and their own payment method to Meta.
- A new business can message 250 different people in 24 hours, rising to 2,000 after verification ([limits](https://developers.facebook.com/docs/whatsapp/messaging-limits)).
- Message templates are reviewed by Meta, in up to 24 hours ([templates](https://developers.facebook.com/documentation/business-messaging/whatsapp/templates/overview)).
- Policy: the recipient must have opted in, per type of message; opt-outs must be honoured; outside a 24-hour window after the client's last message only approved templates may be sent ([policy](https://whatsappbusiness.com/policy/), updated 2026-01-01; [opt-in](https://developers.facebook.com/docs/whatsapp/overview/getting-opt-in)).
- Meta restricts general-purpose AI assistants on the platform ([AI providers](https://developers.facebook.com/documentation/business-messaging/whatsapp/pricing/ai-providers)).
- **Not confirmed:** whether a sole proprietor in Pakistan can pass Meta Business Verification. No official Meta list for Pakistan was found. One vendor's marketing page says company-registration or tax-number documents usually suffice ([ChatDaddy](https://chatdaddy.tech/blog/whatsapp-business-api-pakistan), vendor claim). The fact-checker found that third-party guides conflict on whether an unregistered sole proprietor qualifies.

**Pricing.** Meta has charged per message since 1 July 2025. Replies inside the 24-hour window ("service" messages) are free up to 1,000 delivered per number per month and charged from the 1,001st since 1 October 2026. New rate cards start on 1 January 2027 ([Meta pricing](https://developers.facebook.com/docs/whatsapp/pricing)).

Meta charges by message type (marketing, utility, authentication, service) and by the country code of the person who receives the message. So the cost of one reminder depends on where the user's client is.

**No per-message rate is given here, because none was confirmed.** The research looked up rates for Pakistani numbers only. The fact-checker found its figures three to four times too low, and the higher figures come from third-party pages ([useinvent](https://www.useinvent.com/whatsapp-pricing/pakistan), [TechJuice](https://techjuice.pk/meta-to-charge-pakistani-businesses-11-times-more-than-india-for-whatsapp-messages)) that were not checked against Meta's own rate card. Users and their clients can be in any country (decision 37), and all rates change on 1 January 2027. The rates must be read from Meta's own card before this feature is designed or priced.

Other points from the fact-check:

- Marketing templates are reported as not delivered to US (+1) numbers since 1 April 2025 ([Meta page](https://developers.facebook.com/documentation/business-messaging/whatsapp/templates/marketing-templates/per-user-limits/), search-snippet only). This matters for any user with clients in the US.
- A user can keep the WhatsApp Business app and also connect the same number to the platform ("coexistence"). The fact-checker found that the lists of excluded countries differ between providers, so which countries have it is not confirmed ([Meta](https://developers.facebook.com/documentation/business-messaging/whatsapp/embedded-signup/onboarding-business-app-users)).

Decision: `ChatNotifier` and `EmailSender` do not cover WhatsApp. A WhatsApp sender is built only after Meta approves us (decision 18), and it would never send marketing messages or bulk messages.

### 6.6 Slack, Telegram and Discord alerts

These carry alerts to the user and their own team, such as "new lead scored 82" or "invoice viewed". **They are never used to message leads or clients.**

| Channel | How it connects | Limits and rules | Cost | Source |
|---|---|---|---|---|
| Slack | The user approves our Slack app with the `incoming-webhook` scope and picks one channel. We receive one private address per workspace and channel. The address is a secret. | An app can be shared without being listed. Slack says commercial apps "should" be submitted to its Marketplace, which needs 10 or more active workspaces; the first review takes up to 10 business days and the functional review up to 10 weeks. | No fee stated. | [webhooks](https://docs.slack.dev/messaging/sending-messages-using-incoming-webhooks), [distribution](https://docs.slack.dev/distribution/), [review guide](https://docs.slack.dev/slack-marketplace/slack-marketplace-review-guide) |
| Telegram | We create one bot. The user opens it and presses Start; a bot cannot message a person first. | About 30 messages a second in total, 1 a second per chat, 20 a minute per group. The developer terms require a privacy policy, encryption at rest, deletion on request, no spam and no collecting data for AI datasets. | Free. | [bots](https://core.telegram.org/bots), [FAQ](https://core.telegram.org/bots/faq), [terms](https://telegram.org/tos/bot-developers) |
| Discord | The user creates a webhook in their own channel (this needs the "Manage Webhooks" permission) and pastes its address into the app. | 2,000 characters and 10 embeds per message. Rate limits are not stated. | Free. | [Discord docs](https://docs.discord.com/developers/resources/webhook) |

Every pasted or issued webhook address is stored encrypted on the server and is never sent back to the app in full.

### 6.7 Push notifications

**Push** is a notification delivered to a phone or browser when the app is closed. We use Firebase Cloud Messaging (FCM), Google's delivery service.

- It is [free](https://firebase.google.com/pricing). A message can carry up to [4,096 bytes](https://firebase.google.com/docs/cloud-messaging).
- iOS needs an Apple push key, which needs the paid Apple membership. Browsers need a web push key and a small service-worker file ([Flutter setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started)).
- On iPhone and iPad, web push works only for a web app the user has added to the Home Screen ([WebKit](https://webkit.org/blog/13878/web-push-for-web-apps-on-ios-and-ipados/)).
- Apple's [guideline 4.5.4](https://developer.apple.com/app-store/review/guidelines/): the app must work without push; push must not carry sensitive personal information; marketing by push needs the user's explicit opt-in and a way to opt out.
- Google acts as a processor of customer personal data for Firebase services under the [Firebase data terms](https://firebase.google.com/terms/data-processing-terms) (last modified 2024-08-21; the date was not re-checked). The page does not list FCM by name.

The points on the push keys and on iPhone web push come from the hosting research, which was not fact-checked.

How we follow this: the app works fully with push off. A push says what happened without private detail, for example "A client viewed your proposal", with no client name or amount on the lock screen unless the user turns that on. We send no marketing by push.

### 6.8 Zapier and Make

Zapier and Make are services that let a non-programmer connect apps: "when this happens in app A, do that in app B".

**At launch: through our own webhooks and API.** A user on Pro or Team can connect Tapish to either service using that service's generic webhook step and our outgoing webhooks, inbound webhook and API. We publish nothing and need no review. One limit to tell users: Zapier's own webhook trigger is [not available on Zapier's Free plan](https://help.zapier.com/hc/en-us/articles/8496288690317-Trigger-Zaps-from-webhooks).

**Later: a listed app.**

- A Zapier integration starts private and can be shared with 100 invited users or by a share link. Building and publishing are free. A public listing needs a fully launched product ([private and public](https://docs.zapier.com/platform/quickstart/private-vs-public-integrations)).
- Zapier's [publishing requirements](https://docs.zapier.com/platform/publish/integration-publishing-requirements) include three rules that shape what we may expose:
  - Rule 1.5 bans integrations "that can be used to spam, phish, or send unsolicited messages".
  - Rule 1.4 says integrations "must not facilitate any form of financial transaction, transfer of assets, or payment processing".
  - Rule 1.7 bans scraping of named third-party sites.
- Make has three levels: private, public by invite link (which cannot be undone) and approved after Make's review. Cost is not stated ([Make](https://developers.make.com/custom-apps-documentation/create-your-first-app/app-visibility)).

What follows for our design:

1. The Zapier and Make apps expose triggers (lead created, lead scored, proposal sent, contract signed, invoice paid) and record actions (create a lead, add a note, add a task).
2. They expose **no "send email" action and no "start a sequence" action.** This keeps us clear of rule 1.5 and of our own rule against bulk messages.
3. Our invoices do not move money (decision 13), so "invoice paid" is a record, not a payment. Even so, we ask Zapier in writing whether invoice triggers and actions are acceptable under rule 1.4 before submitting for a public listing.

## 7. Payments and billing

This section is about how **we** get paid by our users for subscriptions. It is not about our users' clients paying them. Tapish never holds or processes client money (decision 13; section 7.12).

Terms used here:

- **Merchant of record**: a company that sells our software to the customer in its own name, collects the money, handles sales tax and card disputes, and pays us the rest. We need one because Stripe does not serve Pakistan.
- **Entitlement**: the record that says what a workspace has paid for and until when.
- **Payout**: the transfer of our money from the provider to our bank.

### 7.1 The plan in one view (decision 12)

| Where the user pays | Provider | State on 2026-12-24 |
|---|---|---|
| Web | Paddle Billing first. Polar is the fallback. Creem is the second fallback. | No application made. Approval is not certain for any of them. |
| Android app | Google Play Billing, through RevenueCat | Account not yet opened. Pakistan is supported for registration and payout. |
| iPhone and iPad app | Apple in-app purchase, through RevenueCat | Not enrolled. Enrolment from Pakistan and payout to a Pakistani bank are **not confirmed**. |

Whatever the provider, the truth about who has paid lives in our own `entitlements` table, behind `BillingProvider`. A provider can be swapped without touching the app.

### 7.2 The three web providers compared

Prices as read on 2026-12-24.

| | Paddle | Polar | Creem |
|---|---|---|---|
| Sellers in Pakistan | Pakistan is not on the unsupported list, which is "subject to change" ([countries](https://www.paddle.com/help/start/intro-to-paddle/which-countries-are-supported-by-paddle)). Paddle has a [Pakistan page](https://www.paddle.com/billing/pakistan) (vendor claim). | Pakistan is in the payout list, through Stripe Connect Express ([countries](https://polar.sh/docs/merchant-of-record/supported-countries)). Whether Stripe accepts an individual in Pakistan is not confirmed. | Pakistan is listed with bank-payout restrictions, for example personal accounts only ([countries](https://docs.creem.io/merchant-of-record/supported-countries)). |
| Fee per sale | 5% + 50¢, no monthly fee. For products under $10 Paddle says to contact them ([pricing](https://www.paddle.com/pricing)). | Starter: 5% + 50¢. Pro plan: $20 a month, then 3.8% + 40¢. Cards issued outside the US add 1.5%. Fees are charged on the total including tax. A dispute costs $15 ([fees](https://polar.sh/docs/merchant-of-record/fees)). | 3.9% + 40¢, no monthly fee ([pricing](https://www.creem.io/pricing)). |
| Payout method | Monthly, by wire or Payoneer. Minimum $100. No withdrawal on demand ([get paid](https://www.paddle.com/help/manage/get-paid/when-and-how-do-i-get-paid)). | Manual, on request. Minimum $10. New sales are held 7 days ([payouts](https://polar.sh/docs/features/finance/payouts)). | On the 1st and 15th ([pricing](https://www.creem.io/pricing)). |
| Payout currency to Pakistan | US dollars by SWIFT wire, because the rupee is not a Paddle payout currency ([local currency](https://www.paddle.com/help/manage/get-paid/can-i-be-paid-in-my-local-currency)). | Rupees. The bank must be in the seller's country and use its local currency ([accounts](https://polar.sh/docs/features/finance/accounts)). | Most likely rupees through Wise. This is the fact-checker's inference from Creem's wording, not a stated fact. |
| Payout fee | $15 on every wire to a Pakistani bank ([payout fee](https://www.paddle.com/help/manage/get-paid/is-there-a-fee-taken-for-payouts)). Up to 1.5% more if the payout currency differs from the balance currency (the fact-checker's reading of Paddle's payout pages). | 0.25% + $0.25 per payout; a cross-border fee of 0% to 1.25% (the Pakistan figure is not published); $2 if there was no payout in the previous 30 days ([payouts](https://polar.sh/docs/features/finance/payouts)). | 7 EUR or USD, or 1%, whichever is higher ([countries](https://docs.creem.io/merchant-of-record/supported-countries)). |
| Approval | Website review; identity check; business verification "not required for individuals or sole traders" ([verification](https://www.paddle.com/help/start/account-verification/what-is-account-verification)). The site must be live with terms, privacy and refund pages, prices that match, and a contact ([checklist](https://developer.paddle.com/build/go-live-checklist/)). | Automated first review; one appeal per review; a chargeback ceiling of 0.4% ([reviews](https://polar.sh/docs/merchant-of-record/account-reviews)). | Review in 1 to 2 working days; needs a live product on our own domain ([pricing](https://www.creem.io/pricing)). |
| Works with RevenueCat | Yes, a built-in integration ([RevenueCat](https://www.revenuecat.com/docs/web/integrations/paddle)). | No integration listed ([RevenueCat](https://www.revenuecat.com/docs/web/external-stores/overview)). | No integration, according to the fact-checker. The research did not record what RevenueCat's page says about Creem. |

**Where customers can buy from.** Our customers can be in any country, so the checkout must work for buyers in many countries. Paddle's developer documentation lists more than 200 countries where customers can buy ([Paddle](https://developer.paddle.com/concepts/sell/supported-countries-locales/); read by the researcher, not re-checked by the fact-checker). The buyer countries of Polar and Creem were not researched. Each store's price tiers and local-currency prices were not researched either (section 7.9).

### 7.3 "Paddle first" is a bet (fact-checker's warning)

- Paddle's approval is at its discretion. The only on-point report found is from one Pakistani founder in April 2026: Paddle gave a final rejection with no reason, and Polar then approved him in about 30 minutes ([his blog post](https://alwaisy.dev/blog/paddle-to-polar/)). He does not say he received a payout.
- No source showed a Pakistani individual being approved by Paddle. The odds are unknown.

What this changes in the order of work:

1. Put the website live first: one clearly described product, prices, terms, privacy policy, refund policy and a contact address.
2. **Apply to Paddle before any billing code is written.** Ask Paddle support to pre-check a sole trader in Pakistan.
3. Do not connect RevenueCat to Paddle until Paddle's approval is in hand.
4. Keep our own `entitlements` table as the source of truth, so Polar or Creem can replace Paddle in days.
5. If Paddle refuses, apply to Polar, then Creem. Read 7.11 first: both most likely pay in rupees.

Publishing the website and applying in the owner's name are the owner's steps (working rule 2).

### 7.4 Fees on small prices (fact-checker's warning)

Web billing is not automatically cheaper than the app stores. The fixed 50¢ is heavy on a small price.

Paddle's fee on each of our prices. The prices are the same in every country (decision 38). Formula: 5% of the price + $0.50.

| Plan | Price | Arithmetic | Fee | Fee as a share |
|---|---|---|---|---|
| Pro, monthly | $15 | 0.05 x 15 = 0.75; + 0.50 | $1.25 | 1.25 / 15 = 8.3% |
| Pro, yearly | $144 | 0.05 x 144 = 7.20; + 0.50 | $7.70 | 7.70 / 144 = 5.3% |
| Team, monthly | $39 | 0.05 x 39 = 1.95; + 0.50 | $2.45 | 2.45 / 39 = 6.3% |
| Team, yearly | $372 | 0.05 x 372 = 18.60; + 0.50 | $19.10 | 19.10 / 372 = 5.1% |

For comparison, the stores take 15% under their small-business terms (7.7 and 7.8): on $15 that is $2.25; on $39 it is $5.85.

The fixed 50¢ weighs most on low prices. The fact-checker's example: on a $5 sale the fee is 0.25 + 0.50 = $0.75, which is 15%, the same as the stores. Paddle also asks sellers of products under $10 to contact it. All four of our prices are above $10.

The $15 wire fee is charged on every Paddle payout. On a $100 payout it is 15 / 100 = 15%. With the payout threshold raised to $500 it is 15 / 500 = 3%.

The fact-checker's comparison for 100 sales of $10 on cards issued outside the US, redone here:

| Provider | Arithmetic | Total cost | Share of $1,000 |
|---|---|---|---|
| Paddle | 100 x (0.50 + 0.50) = $100; + $15 wire | $115 | 11.5% |
| Polar Starter | 100 x (6.5% x 10 + 0.50) = 100 x 1.15 = $115; payout fee 0.25% x 885 + 0.25 = $2.46; cross-border 0% to 1.25% x 885 = $0 to $11.06 | $117.46 to $128.52 | about 12% to 13% |
| Creem | 100 x (0.39 + 0.40) = $79; payout fee 1% x 921 = $9.21 | $88.21 | 8.8% |
| An app store at 15% | 100 x 1.50 | $150 | 15% |

What follows:

- Keep every web price at $10 or more, or sell yearly plans (fact-checker's advice). Our prices already do. The yearly plans carry the lowest fee share (5.3% and 5.1%), so they are the efficient ones to put forward on the web. The prices themselves are assumptions to test (decision 9, as changed by decisions 38 and 47).
- Raise Paddle's payout threshold above the $100 minimum once sales allow.
- Creem is the cheapest on paper, but it has no RevenueCat integration and its payout route is the least certain.

### 7.5 Providers ruled out

| Provider | Reason | Source |
|---|---|---|
| Stripe | Pakistan is not in its list of supported countries. | [Stripe](https://stripe.com/global) |
| Stripe Managed Payments | Pakistan is not a supported business location. | [Stripe](https://docs.stripe.com/payments/managed-payments/eligibility) |
| Lemon Squeezy | No new sign-ups since 2026-11-16; it stops processing on 2027-03-31. | [Lemon Squeezy](https://docs.lemonsqueezy.com/migration) |
| Dodo Payments | Pakistan is not on its merchant list; eligibility follows the country of the owner's ID. | [Dodo](https://docs.dodopayments.com/miscellaneous/accepted-countries-and-territories) |
| Gumroad | Kept only as a last resort: 10% + $0.50 per sale, bank payout in rupees. | [Gumroad](https://gumroad.com/help/article/13-getting-paid) |

### 7.6 RevenueCat and the one entitlement record (decision 12)

RevenueCat is a service that talks to Apple's and Google's billing systems and tells our server who has an active subscription.

- **Cost.** Free until $2,500 of tracked revenue in a month, then 1% of all tracked revenue ([pricing](https://www.revenuecat.com/pricing/)). "All" includes web sales through Paddle, on top of Paddle's own fee. Example: $3,000 tracked in a month costs 1% x 3,000 = $30.
- **Web.** RevenueCat supports three web billing engines. Only the Paddle one works without a Stripe account ([overview](https://www.revenuecat.com/docs/web/web-billing/overview)).
- **Limit with Paddle.** One product per purchase. A subscription that bills more than one recurring price stops updating ([Paddle integration](https://www.revenuecat.com/docs/web/integrations/paddle)). Our Team plan is one flat price for up to 5 seats (decision 9), so it fits. A per-seat price would not.
- **Polar and Creem.** No Polar integration is listed on RevenueCat's page, and the fact-checker says Creem has none. RevenueCat's route for outside purchases is in beta ([external stores](https://www.revenuecat.com/docs/web/external-stores/overview)). With either fallback, their webhooks would write to our table directly.
- **Package.** `purchases_flutter` 12.6.1 was published on 2026-12-24. Pin the exact version (decision 31).

**How a web purchase and a store purchase meet** (proposal, not tested):

1. Every workspace has one ID. That same ID is given to RevenueCat on every platform and to the web checkout.
2. A purchase on any platform causes a signed webhook to our server: from RevenueCat for the stores, and from RevenueCat or the web provider for the web.
3. The server checks the signature, ignores a repeat of the same event, and writes one row per workspace in `entitlements`: plan, source, period end, state.
4. The app on every platform reads only that table. A user who pays on the web has Pro on the phone, and the other way round.
5. If a workspace is already subscribed on one platform, the other platforms show the plan as active and offer no second purchase.
6. The billing promises of decision 11 (reminder 7 days before a yearly renewal, access to the end of the period, export never locked) are applied from this table, not from any provider's settings.

### 7.7 Google Play from Pakistan

| Point | What was found | Source |
|---|---|---|
| Registration | Pakistan supports developer and merchant registration. Developers there are paid in US dollars or euros. | [locations](https://support.google.com/googleplay/android-developer/answer/9306917?hl=en) |
| Fee | $25, once. Prepaid cards are not accepted. | [fee](https://support.google.com/googleplay/android-developer/answer/6112435?hl=en) |
| Payout | By wire. Minimum US$100. The receiving bank may charge US$0 to US$50 or more. | [payouts](https://support.google.com/googleplay/android-developer/answer/2700656?hl=en) |
| Closed test | A personal account created after 13 November 2023 must run a closed test with at least 12 testers opted in continuously for 14 days before it can ask for production access. Review of that request usually takes 7 days or less. | [testing rule](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Organisation account | Needs a D-U-N-S business number, which is free and can take up to 30 days. The testing rule is written only for personal accounts, so the research reads an organisation account as exempt; Google's page does not say that in so many words. Whether a Pakistani sole proprietor can get a D-U-N-S number is not confirmed. | [account types](https://support.google.com/googleplay/android-developer/answer/13634885?hl=en) |
| Public address | If the account earns money, Google shows the developer's full legal address publicly. | [identity](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en) |
| Device | A real Android phone on Android 10 or later is needed to verify the account. | [device](https://support.google.com/googleplay/android-developer/answer/14316361?hl=en) |
| Service fee | Subscriptions: 10% plus a 5% billing fee in markets on the new fee structure; 15% elsewhere. The page does not say which markets are on the new structure. | [fees](https://support.google.com/googleplay/android-developer/answer/112622?hl=en) |

Practical points from the fact-check:

- The closed test cannot start on the first day. Google requires the app's store setup first.
- Recruit 20 or more testers, because 12 must stay opted in for 14 days without a break.
- The earliest path to production is 14 days of testing plus up to about 7 days of review, after the app is ready to test.
- Decide whether a home address on a public page is acceptable before registering.

### 7.8 Apple from Pakistan

| Point | What was found | Source |
|---|---|---|
| Fee | 99 USD a year for an individual. | [enrolment](https://developer.apple.com/help/account/membership/program-enrollment/) |
| Enrolment from Pakistan | Apple says "Enrollment may not be supported in certain regions" and gives no list. Forum reports of failed enrolments from Pakistan could not be opened. **Not confirmed either way.** | [enrolment](https://developer.apple.com/help/account/membership/program-enrollment/), [forum thread](https://developer.apple.com/forums/thread/804435) (search-snippet only) |
| Commission | 15% under the Small Business Program, which must be applied for. Apple's standard rate was not researched. | [program](https://developer.apple.com/app-store/small-business-program/) |
| Tax form | Every developer completes a US tax form. Outside the US a questionnaire picks the W-8BEN, W-8BEN-E or W-8ECI. The researcher notes that the W-8BEN is the form for an individual. | [tax](https://developer.apple.com/help/app-store-connect/manage-tax-information/provide-tax-information/) |
| Payout threshold | More than 40 USD for bank countries not in Apple's table. Pakistan is not in the table. | [threshold](https://developer.apple.com/help/app-store-connect/reference/minimum-payment-threshold/) |
| **Payout to a Pakistani bank** | **Not confirmed.** Apple publishes no list of supported bank countries. It says: "If you can't identify your bank in App Store Connect, it may be that Apple can't send payments to that bank." Two further searches by the fact-checker found nothing. | [banking](https://developer.apple.com/help/app-store-connect/reference/banking-information/) |
| Pakistan storefront | Exists, priced in rupees. This shows Apple sells in Pakistan. It does not show that Apple pays out there. | [regions](https://developer.apple.com/help/app-store-connect/reference/financial-report-regions-and-currencies/) |
| Public contact details | A trader selling in the EU as an individual must show an address, phone number and email on the product page. | [EU trader rules](https://developer.apple.com/help/app-store-connect/manage-compliance-information/manage-european-union-digital-services-act-trader-requirements/) |

**This is the largest unverified item in the whole plan.** The only way to settle it is to try: enrol in week 1, sign the paid-apps agreement, and try to add the bank account. No iOS billing work is scheduled until the bank is accepted. If enrolment or the bank fails, the product launches on the web and Android first, and the owner asks Apple Developer Support in writing.

### 7.9 No link to web payment inside the apps

**Rule for our builds: the Android and iOS apps contain no link, button or wording that leads to web payment or mentions web prices.** Web checkout is promoted on the website and by email only.

Why:

- **Google.** An app that sells digital features, "business productivity software" included, must use Play Billing, and outside special regional programs it "may not lead users to a payment method other than Google Play's billing system" ([payments policy](https://support.google.com/googleplay/android-developer/answer/9858738?hl=en)). Google does allow any app to be consumption-only, and to say "Go to our website to upgrade" with no link ([FAQ](https://support.google.com/googleplay/android-developer/answer/10281818?hl=en)). That is the fallback if Play Billing cannot be set up.
- **Apple.** [Guideline 3.1.1](https://developer.apple.com/app-store/review/guidelines/) requires in-app purchase to unlock features. Guideline 3.1.3(b) lets a user use a subscription bought on the web "provided those items are also available as in-app purchases within the app". Guideline 3.1.3(c) says "Consumer, single user, or family sales must use in-app purchase". Links to other payment methods are allowed only on the US storefront.
- **So on iOS every plan we sell on the web must also be on sale inside the app.** That covers Pro and Team, monthly and yearly, at the one price of decision 38. How each store's price tiers and local-currency prices map to those prices was not researched.
- **Do not plan on the US link-out.** Apple's commission on US link-out purchases is 0% at present, but Apple has asked for up to 15% and the US Supreme Court hears the case on 11 January ([9to5Mac](https://9to5mac.com/2026/12/14/in-scotus-reply-apple-argues-epic-injunction-never-barred-its-27-commission/); [MacRumors](https://www.macrumors.com/2026/08/13/app-store-fees-apple-link-outs/); [RevenueCat guide](https://www.revenuecat.com/blog/engineering/app-to-web-purchase-guidelines)).

The web app's checkout runs on a separate origin from the app itself (decision 26). That is a technical rule for the browser and has nothing to do with the store rule above.

### 7.10 Acceptable-use rules of Paddle and Polar

Both providers refuse some kinds of product, keep reviewing after approval, and can end an account. Polar can hold payouts.

| Provider | What is prohibited or restricted that touches us | Source |
|---|---|---|
| Paddle | Human services; marketplaces; "Mass Marketing Products, including but not limited to SMS marketing and Message App marketing"; automated social media marketing; payment services. | [Paddle](https://www.paddle.com/help/start/intro-to-paddle/what-am-i-not-allowed-to-sell-on-paddle) |
| Polar | "Advertising and unsolicited marketing services, including, but not limited to, lead generation, bulk SMS and automated outreach"; marketplaces; human services. "Marketing & outreach tools" are a restricted class that gets closer review. | [Polar](https://polar.sh/legal/acceptable-use-policy) (effective 2026-10-01) |

What this means for the product and the website:

1. **Describe the product accurately as business software**: a tool for a freelancer or small agency to track their own leads, write proposals, sign contracts and send invoices. That is what it is.
2. **Do not offer bulk outreach, and do not pretend.** The fact-checker rejected the idea of "relabelling" outreach features on the public site. A product described differently from what it does invites a later termination with money held. The features are limited in fact:
   - no bulk or cold automated email;
   - no bulk SMS or WhatsApp;
   - no prospect lists;
   - follow-ups and automatic messages go one client at a time, only to people who contacted the user first or whom the user added as a client, with limits, a cancel window and an unsubscribe (decision 40).
3. **Do not call the product "lead generation".** It does not generate leads. It organises the leads a user already has or finds.
4. **We are not a marketplace and not a payment service.** We do not match clients with freelancers and we do not move client money (decision 13).
5. **Ask for written clearance.** Send the provider the real feature list and keep the reply. The list must include follow-up sequences, automatic sending from approved templates at the Autopilot level (decision 39) and job-board feeds. Polar's policy names "automated outreach" and puts "Marketing & outreach tools" under closer review. How either provider will judge Autopilot is not known; nobody has asked.

### 7.11 Receiving the money in Pakistan (fact-checker's warning)

The research's plan was to receive US dollars by wire into an exporter's foreign-currency account. **That plan clearly works only for Paddle and Google Play.**

| Source of money | Arrives as | Status |
|---|---|---|
| Paddle | US dollar wire, $15 fee each time | Stated by Paddle. |
| Google Play | US dollar wire, minimum $100 | Stated by Google. |
| Apple | Unknown | Not confirmed (7.8). |
| Polar | Rupees, through Stripe | Stated by Polar's rule on local currency. Stripe lists Pakistan payouts in rupees, with dollars in private preview only ([Stripe](https://docs.stripe.com/global-payouts/recipient-countries)). |
| Creem | Most likely rupees, through Wise | Inference. Wise sends rupees to personal accounts in Pakistan only ([Wise](https://wise.com/help/articles/2932334/pkr-transfers)). |
| Gumroad | Rupees | Stated by Gumroad. |

Background facts:

- State Bank of Pakistan rules of April 2026 let a freelancer or IT exporter keep USD 5,000 a month or 50% of export proceeds, whichever is higher, in a special foreign-currency account, with receipts processed in one working day and no Form R ([State Bank annex](https://www.sbp.org.pk/assets/documents/circulars/EPD-2026-CL6-Annex-I.pdf)). These rules are about foreign-currency receipts. They say nothing about a rupee credit from a payout partner.
- The tax authority's rate card shows tax of 0.25% on export proceeds of IT exporters registered with the Pakistan Software Export Board and 1% otherwise, for tax years 2024 to 2029 ([FBR rate card](https://download1.fbr.gov.pk/Docs/202681113864992WithholdingTaxRatesCard2027.pdf)). **Whether a payout from an app store or a merchant of record counts as IT export proceeds is not confirmed from an official source.** One tax adviser's blog says store payouts do ([blog](https://kambohassociates.com/blogs/mobile-app-developer-income-tax-pakistan)).
- The registration fee with the Software Export Board is reported as Rs 1,000, and Rs 2,000 to renew ([PSTA](https://psta.com.pk/blog/pseb-registration-for-freelancers), search-snippet only).
- Wise cannot give US dollar account details to a person with a Pakistan address ([Wise](https://wise.com/help/articles/2810318/can-i-get-usd-account-details)).
- Payoneer's fees could not be read on its own page ([Payoneer](https://www.payoneer.com/about/fees/), search-snippet only).

**Before committing to Polar or Creem, the owner asks the bank and a tax adviser, in writing, how a rupee credit from Stripe or Wise is recorded** and whether it qualifies for the export treatment.

Fixed cost of the store accounts in year one: $25 + $99 = $124, plus a domain (section 9.3). The fact-checker adds that this leaves out per-payout costs that cannot be avoided: Paddle's $15 fee on every monthly wire, and the receiving bank's own wire charge, which Google puts at US$0 to US$50 or more.

### 7.12 The product never holds client money (decision 13)

- An invoice shows the user's own payment details: bank account, Payoneer, Wise or any payment link the user pastes.
- The client pays the user directly, outside Tapish.
- The user records the payment in the app. "Paid" is a record the user makes, not a transaction we process.
- There is no wallet, no balance, no payout to users and no card form for clients.

Reasons: card processors are closed to sellers in Pakistan; both Paddle and Polar prohibit payment services and marketplaces (7.10); Zapier's rule 1.4 bars integrations that facilitate payments (6.8); and for a marketplace client, payment must stay on the marketplace anyway (4.5).

## 8. AI

### 8.1 Where the AI runs (decision 19)

- The AI provider is Anthropic. Its service is the Claude API.
- Every AI call is made from our server, in a Supabase Edge Function (a small program that runs on Supabase's servers). The app never calls Anthropic. The API key lives only on the server and never reaches the app.
- All calls go through one interface, `AiProvider`, so another provider can be added later without changing the app.
- The model names are settings on the server. The owner can change a model without releasing a new app.

| Job | Model (decision 19) | Why |
|---|---|---|
| Read a pasted or forwarded lead and pull out fields (budget, skills, deadline) | `claude-haiku-5-5` | Cheapest model; the job is simple extraction. |
| Classify (for example, spot a job post that contains instructions aimed at an AI) | `claude-haiku-5-5` | Same reason. |
| Draft a proposal | `claude-opus-5-6` | Writing quality matters most here. |
| The assistant (answers questions about the user's own data, prepares actions) | `claude-opus-5-6` | Needs careful reasoning over the user's records. |
| The 0 to 100 lead score | No AI. A rule engine in the app. | Free, works offline, and the user sets the weights (decision 20). |

### 8.2 Models and prices

Prices in US dollars per million tokens, as read on 2026-12-24 ([models](https://platform.claude.com/docs/en/about-claude/models/overview), [pricing](https://platform.claude.com/docs/en/about-claude/pricing)). A **token** is a piece of a word; the provider counts and bills text in tokens. "Input" is the text we send. "Output" is the text the model writes.

| Model | API name | Input | Output | Notes |
|---|---|---|---|---|
| Claude Fable 5.2 | `claude-fable-5-2` | $8 | $40 | Not used. |
| Claude Opus 5.6 | `claude-opus-5-6` | $4 | $20 | Drafts and assistant. Launched 2026-12-21. |
| Claude Sonnet 5.6 | `claude-sonnet-5-6` | $2 | $10 | The cheaper option for drafts and assistant. |
| Claude Haiku 5.5 | `claude-haiku-5-5` | $0.10 | $0.50 | Extraction. Price for prompts up to 100,000 tokens; $0.50 and $2.50 above that. |

Launch dates are from the [release notes](https://platform.claude.com/docs/en/release-notes/overview). Other price facts:

- Repeated input can be cached. On Opus 5.6 a cache read costs $0.20 per million tokens and a 5-minute cache write $5 ([pricing](https://platform.claude.com/docs/en/about-claude/pricing)).
- Work that can wait can be sent as a batch at half price ([batch](https://platform.claude.com/docs/en/build-with-claude/batch-processing)).
- **Thinking is billed as output.** Opus 5.6 and Sonnet 5.6 think before they answer, and this cannot be switched off. It can only be reduced with an "effort" setting (low, medium, high and above; the default is medium). Haiku 5.5 can have thinking disabled ([thinking prices](https://platform.claude.com/docs/en/build-with-claude/thinking/pricing), [migration guide](https://platform.claude.com/docs/en/models/opus-5-6/migration-guide)). Because the model thinks first, the user sees a pause before any text appears. The fact-checker's advice is to start the response stream at once and show progress.
- The [pricing page](https://platform.claude.com/docs/en/about-claude/pricing) says the newer models count about 30% more tokens for the same text than older ones (as reported by the fact-checker).
- A request that is cut off by a timeout or a dropped connection is still charged ([payment article](https://support.claude.com/en/articles/8977456-how-do-i-pay-for-my-claude-api-usage)).
- Anthropic's [model guide](https://platform.claude.com/docs/en/about-claude/models/choosing-a-model) says most workloads should start on Opus 5.6. The fact-checker notes that the same documentation also describes a cheaper route: start on Haiku 5.5 and move up only where quality falls short.

### 8.3 What it will cost (researcher's estimate)

The researcher assumed a size for each kind of request. These sizes are guesses, not measurements. Thinking is left out. The research called the first row "score a job post". Under decision 20 the score uses no AI, so the same size is used here for reading a lead.

| Action | Model | Tokens assumed | Arithmetic | Cost per action |
|---|---|---|---|---|
| Read one lead | Haiku 5.5 | 1,500 in, 300 out | 1,500 x $0.10 / 1,000,000 = $0.00015; 300 x $0.50 / 1,000,000 = $0.00015 | $0.00030 |
| Draft one proposal | Opus 5.6 | 4,000 in, 1,200 out | 4,000 x $4 / 1,000,000 = $0.016; 1,200 x $20 / 1,000,000 = $0.024 | $0.040 |
| One assistant message | Opus 5.6 | 6,000 in, 500 out | 6,000 x $4 / 1,000,000 = $0.024; 500 x $20 / 1,000,000 = $0.010 | $0.034 |

**The research's monthly figure.** For one active user doing 150 readings, 40 drafts and 60 assistant messages: 150 x $0.00030 = $0.045; 40 x $0.040 = $1.60; 60 x $0.034 = $2.04. The total is $3.685, which the research gives as **$3.69**. The research itself said to budget 40% to 100% more for thinking.

**The fact-checker's verdict: could not verify.** The request sizes were not measured and thinking is excluded. Anthropic's own example, written for Opus 5.5, shows a 500-token answer preceded by 3,000 tokens of thinking, so the research's 40% to 100% may be too low. The newer models also count about 30% more tokens for the same text. Treat $3.69 as a floor.

**Our own arithmetic on the plan limits in `docs/04_PRD.md`.** This is the cost if a workspace uses its whole monthly allowance, at the same assumed sizes.

| Plan | Allowance (readings / drafts / assistant messages) | Arithmetic | Floor, no thinking |
|---|---|---|---|
| Free | 30 / 5 / 10 | 30 x 0.0003 = 0.009; 5 x 0.04 = 0.20; 10 x 0.034 = 0.34 | $0.55 |
| Pro | 500 / 40 / 80 | 500 x 0.0003 = 0.15; 40 x 0.04 = 1.60; 80 x 0.034 = 2.72 | $4.47 |
| Team | 2,000 / 150 / 300 | 2,000 x 0.0003 = 0.60; 150 x 0.04 = 6.00; 300 x 0.034 = 10.20 | $16.80 |

How thinking could move the Pro figure. In both cases Haiku readings stay at $0.15 because thinking can be disabled there.

- If thinking doubles the billed output on Opus: draft = 0.016 + 2 x 0.024 = $0.064; message = 0.024 + 2 x 0.010 = $0.044. Month = 40 x 0.064 + 80 x 0.044 + 0.15 = 2.56 + 3.52 + 0.15 = **$6.23**.
- If thinking is six times the answer, as in Anthropic's example (so billed output is seven times the answer): draft = 0.016 + 7 x 0.024 = $0.184; message = 0.024 + 7 x 0.010 = $0.094. Month = 40 x 0.184 + 80 x 0.094 + 0.15 = 7.36 + 7.52 + 0.15 = **$15.03**.

The same two cases for Team, where readings stay at $0.60: with doubled output, 150 x 0.064 + 300 x 0.044 + 0.60 = 9.60 + 13.20 + 0.60 = **$23.40**. With the example's ratio, 150 x 0.184 + 300 x 0.094 + 0.60 = 27.60 + 28.20 + 0.60 = **$56.40**.

Set against the monthly prices, which are the same in every country (decision 38):

| Plan and price | Floor at full use, no thinking | If thinking doubles the billed output | If thinking is as in Anthropic's example |
|---|---|---|---|
| Pro, $15 | $4.47, which is 4.47 / 15 = 30% | $6.23, which is 6.23 / 15 = 42% | $15.03, which is 15.03 / 15 = 100% |
| Team, $39 | $16.80, which is 16.80 / 39 = 43% | $23.40, which is 23.40 / 39 = 60% | $56.40, which is 56.40 / 39 = 145% |

These are full-use cases: a workspace must use every allowance, and nobody knows how many will. They are not upper limits either. Thinking could be heavier than in Anthropic's example, and the request sizes are guesses. But they show five things.

- If thinking is as heavy as in Anthropic's example, a fully used Pro plan costs as much in AI as its monthly price, and a fully used Team plan costs more than its monthly price. Payment fees come on top (section 7.4).
- A Free workspace at full use costs $0.55 a month before thinking and pays nothing.
- The 21-day trial gives full Pro allowances with no payment (decision 10).
- At the Assisted and Autopilot levels the app prepares drafts for strong leads by itself (PRD section 6). In our judgement this makes full use of the draft allowance more likely than when a user asks for each draft. The daily cap on automatic drafts in the PRD is the control.
- The cost depends heavily on thinking, which nobody has measured.

**The ceiling the allowances must meet (decision 46).** The allowances in the plan table are provisional. Once the real cost is measured, they are set so that a workspace that uses its whole allowance costs at most 40% of what it pays after payment fees. Our arithmetic for monthly plans paid through Paddle (researcher's estimate; fees from section 7.4):

| Plan | Received after Paddle's fee | Ceiling at 40% | Floor at full use, no thinking |
|---|---|---|---|
| Pro | 15 - 1.25 = $13.75 | 0.40 x 13.75 = $5.50 | $4.47, under the ceiling |
| Team | 39 - 2.45 = $36.55 | 0.40 x 36.55 = $14.62 | $16.80, over the ceiling |

So at the assumed request sizes the Team allowances are already too large before thinking is counted, and the Pro allowances pass only if thinking adds little. Both must be reset after the measurement.

**What to do before any price or limit is final** (fact-checker's recommendation): run 20 to 50 real job posts and proposals through Haiku 5.5, Sonnet 5.6 and Opus 5.6 at low and medium effort, and record the billed tokens. Decision 19 keeps the model names in server settings and the PRD keeps the AI limits in server settings, so both can be changed after the measurement without a new release.

Controls built in from the first day. From decision 19: a monthly limit per plan, a spending cap per workspace and a spending cap for the whole product. From the research and its fact-check: a maximum output length on every call, effort set on every call and set to low where quality allows, at most 2 to 3 attempts at a failed job because a timed-out request is still billed, and a cost log per workspace.

### 8.4 Limits and the monthly spending tier

Anthropic places each account in a tier ([rate limits](https://platform.claude.com/docs/en/api/rate-limits)).

| Tier | Monthly spending cap | Note |
|---|---|---|
| Evaluation | Not published | New accounts may start here. |
| Start | $500 | Per minute: 4,000 requests, 2,000,000 input tokens, 400,000 output tokens. |
| Build | $1,000 | |
| Scale | $200,000 | |

When the cap is reached, the API stops until 00:00 UTC on the first day of the next month, unless Anthropic grants a higher limit. At the research's $3.69 per active user, $500 covers 500 / 3.69 = 135.5, so 135 active users. At the Pro full-use floor it covers 500 / 4.47 = 111.9, so 111 fully used Pro workspaces. If thinking is as heavy as in Anthropic's example, it covers 500 / 15.03 = 33.3, so 33 (researcher's estimate).

So: check the tier after the first purchase, set our own lower alarm, and ask for a higher tier before launch. If the cap is hit, the app says that AI drafting is paused and keeps everything else working; the rule-based score does not depend on it.

### 8.5 Paying for it from Pakistan

- Pakistan is on Anthropic's list of supported countries ([regions](https://platform.claude.com/docs/en/api/supported-regions), [policy](https://www.anthropic.com/legal/supported-regions)).
- Usage is paid with prepaid credits. The minimum purchase is $5. Credits expire after one year and are not refundable. There is no free tier ([payment article](https://support.claude.com/en/articles/8977456-how-do-i-pay-for-my-claude-api-usage), [pricing page](https://platform.claude.com/docs/en/about-claude/pricing)).
- Credit and debit cards are accepted. The card's billing address and country of origin must be on the supported list ([declined-card article](https://support.claude.com/en/articles/9402418-why-was-my-card-declined), dated 2026-07-10). The issuing bank can still decline a payment, for example when international use is switched off.
- **Not confirmed:** that a card issued in Pakistan is accepted. The test is to buy the $5 minimum. Buying credit is spending money, so it is the owner's step. Buy only in Anthropic's own Console; the fact-checker warns against the third-party "pay for Claude" gateways that fill the search results.

### 8.6 Data: what is sent, how long it is kept

What we send to Anthropic (proposal, not tested). Text is sent in three cases only: when the app reads a new lead into fields (by itself at every level; for Himalayas and Remote OK listings only when the user asks, section 4.8); when a draft is prepared (a proposal, a reply or a follow-up note), either because the user asked or because the workspace's automation level prepares it (PRD section 6); and when the user writes to the assistant. Nothing is sent before the user has agreed to the AI notice (section 8.9).

| Sent | Not sent |
|---|---|
| The text of the lead: what the user pasted, shared or forwarded, or what a person wrote through the user's own form, booking page or email. This can include a client's name and project details. | Passwords, sign-in tokens, API keys. |
| The user's own profile: skills, services, rates, portfolio items, past wins. | Payment details and bank details. |
| For the assistant: the records from the user's own workspace that the question needs. | Any other workspace's data. |
| | Anything fetched from a user's Google account (section 6.3). |
| | Job-board listings in bulk. A listing's text is sent only as section 4.8 describes. |

Facts about the provider:

- **Retention.** Opus 5.6, the default drafting model, requires 30-day data retention on the Anthropic account unless the account qualifies for zero retention ([migration guide](https://platform.claude.com/docs/en/models/opus-5-6/migration-guide)). Our privacy policy must say that text sent for drafting is kept by Anthropic for up to 30 days.
- **No training on customer content.** Anthropic's [Commercial Terms](https://www.anthropic.com/legal/commercial-terms) (effective 2025-06-17) say the customer owns the outputs and Anthropic does not train on customer content. They also require us to tell users to check factual claims, bar reselling without Anthropic's approval, and include a data processing agreement. (Not fact-checked: the fact-checker's copy of this part of the research was cut off.)
- Anthropic is listed as a sub-processor on our public list (section 10.3).
- We do not train any model on users' content, and marketplace leads are never used for training (decision 16).

**Not checked by anyone:** whether sending a client's job text to an AI provider fits Upwork's confidentiality clause (User Agreement s.3.3, section 4.3). What we do about it: send text only from leads the user brought in, send it to one provider under a no-training term, keep it in one workspace, and tell the user plainly before the first use that the text goes to an AI provider. Reading, and at the Assisted level drafting, then run for each new lead without a further tap (PRD section 6), so that first notice must say so.

### 8.7 Anthropic's usage policy

Anthropic's [Usage Policy](https://www.anthropic.com/legal/aup) (the page shows an effective date of 2026-12-08; not fact-checked) applies to us and to our users. The points that touch this product, and how each is met:

| Policy point | How the product meets it |
|---|---|
| No generating or sending spam. | No bulk or cold sending; one message to one client; limits and unsubscribe (section 6.1). |
| No deceptive content: no fraud, no misrepresented credentials, no impersonation. | A draft may use only skills, results and clients that are in the user's profile. A check runs on every draft, and a set of test cases runs on every build. The user reads and approves the exact text of every AI-written draft before it goes anywhere (decision 40). |
| No bots posing as humans; a chatbot must say it is AI. | The assistant is labelled as AI. It talks only to our user, never to the user's clients. |
| No help getting round other platforms' rules or terms. | No scraping, no login automation, no automatic bids, no connection to a marketplace, and no feature that helps a user dodge a marketplace's fees (sections 4.3 to 4.5). |
| No collecting private contact details without permission. | The AI never searches for anyone's contact details. It reads only what the user put in. |
| No plagiarism. | Drafts are written from the user's own profile and the lead text. |
| The operator is responsible for what an agent does through tools. | The assistant prepares actions; nothing is sent or changed until the user confirms (owner's hard rule). Automatic sends (PRD section 6) come from fixed rules and templates the user approved in advance, not from the AI. |

Two marketplace rules also apply to AI-written proposals. Upwork's Terms of Use s.3.2 bars using generative AI to substantially strengthen a proposal where the client restricts it (section 4.3). Fiverr's AI guidelines require the seller to honour a buyer's explicit no-AI request (section 4.6). The lead screen therefore has a "client asked for no AI" switch that turns drafting off for that lead, automatic drafts included (proposal, not tested).

### 8.8 Untrusted text

Job posts, emails, form submissions and web text are written by strangers. Some will contain instructions aimed at an AI. Anthropic's [guidance](https://platform.claude.com/docs/en/test-and-evaluate/strengthen-guardrails/mitigate-jailbreaks) is to keep such text in a separate, clearly marked part of the request, to state in the system instructions that it is content and not instruction, and to give the model the fewest tools it needs. How we apply it:

- Lead text is passed as data, never as part of our instructions.
- The extraction call has no tools at all. It can only return fields.
- The assistant's tools only prepare actions. The user approves each one.
- A lead that contains instructions aimed at an AI gets a red flag (PRD, "Untrusted text").
- A refusal by the model is returned as a normal result that the server checks for ([refusals](https://platform.claude.com/docs/en/build-with-claude/refusals-and-fallback)); the app then says the draft could not be written.

The official software kit, `@anthropic-ai/sdk` 1.25.0, is documented as working in the runtime that Supabase Edge Functions use ([package](https://registry.npmjs.org/@anthropic-ai/sdk)). This was read, not run.

### 8.9 Store rules for apps that generate content with AI

| Store | Rule | What we do |
|---|---|---|
| Apple | [Guideline 1.2](https://developer.apple.com/app-store/review/guidelines/) lists AI content-creation apps with apps that carry user content. It asks for a filter for objectionable material, a way to report it, a way to block abusive users and published contact details. | Each AI draft has a "report this result" control. Output is filtered. A support address is published in the app and on the website. |
| Apple | Guideline 5.1.2(i): "You must clearly disclose where personal data will be shared with third parties, including with third-party AI, and obtain explicit permission before doing so." | Before the first AI action, automatic ones included, a screen names Anthropic, says what is sent, and asks the user to agree. Without agreement the AI features stay off and the rest of the app works. |
| Apple | Guideline 4.7 names chatbots. The age-rating questions must take AI assistants into account ([Apple news, 2025-07-24](https://developer.apple.com/news/?id=ks775ehf)). | Answer the age-rating questions with the assistant in mind. |
| Google Play | The [AI-Generated Content policy](https://support.google.com/googleplay/android-developer/answer/13985936) requires in-app reporting or flagging of offensive AI content. Google's [help page](https://support.google.com/googleplay/android-developer/answer/14094294) says productivity apps that use AI to improve an existing feature are currently out of scope, and chatbots where chat is central are in scope. (Not fact-checked.) | The same report control covers it either way. The assistant is one feature among many, not the centre of the app; do not rely on being out of scope. |

### 8.10 If Anthropic cannot be used

`AiProvider` allows another provider. The research listed prices for OpenAI, Google Gemini, DeepSeek and Mistral, and the fact-checker spot-checked some of them. None was checked for sign-up or card payment from Pakistan, and none of their data terms was read. A second provider is not researched well enough to choose.

## 9. Infrastructure services

**The hosting and operations research was not fact-checked.** In this section, the Supabase facts (9.1) come from the backend research, which was fact-checked. Everything in 9.2 to 9.7 is the researcher's reading of the pricing pages on 2026-12-24.

**Not confirmed for any service here:** that a card issued in Pakistan is accepted, or that sign-up from Pakistan works. Each must be tested with a small real payment, which is the owner's step.

### 9.1 Supabase (database, sign-in, files, server functions, queues)

Supabase is the backend: a Postgres database with row-level security, user sign-in, file storage, server functions, scheduled jobs and a job queue.

| | Free | Pro |
|---|---|---|
| Price | $0 | From $25 a month, including $10 of compute credit |
| Projects | 2 active; a project is paused after 1 week without activity | Never paused |
| Monthly active users | 50,000 | 100,000, then $0.00325 each |
| Database | 500 MB | 8 GB disk |
| File storage | 1 GB, 50 MB per file | 100 GB |
| Data transfer out | 5 GB | 250 GB |
| Function calls | 500,000 | 2,000,000 |
| Realtime connections | 200 | 500 |
| Backups | None | Daily, kept 7 days |
| Spending cap | Not applicable | On by default |

Source: [Supabase pricing](https://supabase.com/pricing).

**When we would move to Pro:** before the first real users, not when a limit is hit. The Free plan has no backups and pauses a quiet project. Those two facts, not the size limits, make Pro necessary for production. Development can stay on Free.

- The plan is set per organisation, and free and paid projects cannot be mixed in one. A free development project plus a paid production project needs two organisations ([billing FAQ](https://supabase.com/docs/guides/platform/billing-faq)). Every extra project inside the paid organisation adds at least $10 a month of compute.
- A free project that sits quiet for a week is paused. That would break pipeline runs against it (fact-checker's warning).
- Payment is by credit card in US dollars. Supabase's page names Visa, Mastercard, American Express, JCB, China UnionPay and Cartes Bancaires. It does not mention debit cards.
- **Not confirmed:** that a card issued in Pakistan is accepted. Adding a card on the Free plan proves nothing; only the first $25 charge settles it. Supabase's billing page says its charges are in US dollars and may show as coming from Singapore. Tell the bank first to allow that charge (fact-checker's advice).

**Region (decision 42).** The recommended region is Frankfurt (eu-central-1). The owner chooses when creating the project. The region cannot be changed afterwards ([regions](https://supabase.com/docs/guides/platform/regions)).

Why Frankfurt. The decision gives two reasons. It is central for a user base spread over several continents. And it keeps client data in the EU, which makes privacy questions from European clients easier to answer.

What the research supports, and what it does not:

| Point | Status |
|---|---|
| Frankfurt is on Supabase's list of regions, and the region is fixed once the project exists. | Confirmed by the fact-checker on Supabase's page. |
| Supabase's list has other regions in Asia and North America and none in the Middle East. | Confirmed by the fact-checker. |
| Frankfurt is fast enough for users in every country. | **No evidence.** Supabase publishes no speed figures, and nobody measured response times to Frankfurt from any country. "Central" is a judgement from the map. |
| Hosting in the EU settles the privacy questions. | **Not established.** It answers where the data is stored. Whether it changes what is needed to let a company in Pakistan handle EU personal data was not researched (section 10.3). |

The research compared regions only by distance to the owner's own country. That comparison does not fit a user base in many countries and is not used here.

Before creating the project, time Frankfurt from the owner's own network and from the countries where the first users are expected (proposal, not tested). The fact-checker's advice was to time the candidate regions before choosing, because the choice is permanent.

**Limits that shape the design.**

| Limit | Source | Effect on the design |
|---|---|---|
| A server function may use 256 MB of memory and 2 seconds of processor time. It may run for 150 seconds on Free and 400 seconds on Pro. | [function limits](https://supabase.com/docs/guides/functions/limits) | Long work (AI drafts, imports, PDF sets) goes through the job queue in small steps. AI answers are streamed. |
| Functions cannot open mail ports 25 and 587. | same | Email is sent through a provider's web API, not by direct mail connection. |
| The names of our own function secrets may not begin with `SUPABASE_`. | same | See section 12 for how the names are mapped. |
| Built-in sign-in email is limited to 2 an hour and only to team addresses. With our own mail provider connected in the dashboard it starts at 30 an hour until raised. Connected through the management API it stays at 2. | [sign-in email](https://supabase.com/docs/guides/auth/auth-smtp) | Our mail provider is connected from the start, and the limit is raised before launch. |
| New key types: a publishable key for the app and a secret key for the server. The old key types are due to be retired in early 2027. A secret key bypasses row-level security and is refused when sent from a browser. | [API keys](https://supabase.com/docs/guides/api/api-keys) | The app holds only the publishable key. Row-level security protects every table. |
| A function that receives a webhook cannot rely on a user's sign-in. | [function auth](https://supabase.com/docs/guides/functions/auth) | Each webhook function checks the sender's signature itself. |
| Private files are reached through signed, time-limited links. | [storage](https://supabase.com/docs/guides/storage/uploads/resumable-uploads) | Client documents open from a signed link (decision 21). |
| A vault stores secrets encrypted in the database. | [Vault](https://supabase.com/docs/guides/database/vault) | Tokens for a user's connected accounts (Slack, later Google) are kept there. |
| A scheduled job that calls a server function sends the secret key, read from the vault. While the request waits, the key sits in a database queue table that any role able to log in to the database can read (fact-checker's caution). | [scheduling](https://supabase.com/docs/guides/functions/schedule-functions) | Database logins are kept to the fewest possible. |
| Anonymous sign-in is limited to 30 an hour per IP address. | [anonymous sign-in](https://supabase.com/docs/guides/auth/auth-anonymous) | Demo Mode uses no account at all (decision 28). |
| On the web, Sign in with Apple needs its secret renewed every 6 months. | [Apple sign-in](https://supabase.com/docs/guides/auth/social-sign-in/auth-apple) | A calendar reminder for the owner; the iPhone app uses the native flow, which needs no renewal. |
| Passkeys are marked experimental. | [passkeys](https://supabase.com/docs/guides/auth/passkeys) | Built behind a switch that stays off until Supabase marks them stable. |

Sign-in at launch (the research's recommendation): email, Google and Apple, with an optional authenticator-app code as a second step. What Google's consent screen needs for plain sign-in was not researched.

### 9.2 Email sending and inbound

| Service | Use | Free tier | First paid step | When we would hit it |
|---|---|---|---|---|
| Resend | Sending all email, including sign-in email | 3,000 emails a month, 100 a day, 3 domains ([pricing](https://resend.com/pricing)) | Pro: $20 a month for 50,000, no daily limit | The 100-a-day limit comes first. Our example: 50 active users sending 2 emails a day each is 50 x 2 = 100 a day. Sign-in emails count too. |
| Cloudflare Email Routing with an Email Worker | Receiving forwarded mail and replies | Unlimited and free; messages up to 25 MiB ([routing](https://developers.cloudflare.com/email-routing/setup/email-routing-addresses/)) | Workers Paid, $5 a month | Only if the Worker runs out of free processor time on large messages. |

Notes:

- Resend can also receive mail, but each received message counts against the same quota, and its notice carries only the message's details, not its body, which must be fetched in a second call ([receiving](https://resend.com/docs/dashboard/receiving/get-email-content)). That is why inbound goes through Cloudflare.
- On a subdomain, Cloudflare routes only named addresses to a Worker. So private addresses take the form of one fixed mailbox name plus a private code after a plus sign.
- Alternatives if Resend is unavailable: Amazon SES at $0.10 per 1,000 emails sent ([SES](https://aws.amazon.com/ses/pricing/)); Postmark, with inbound on its Pro plan at $16.50 per 10,000 ([Postmark](https://postmarkapp.com/pricing)). Amazon's approval step for new senders was not checked.

### 9.3 Web hosting, landing page and domain

| Service | Use | Free tier | First paid step | When we would hit it |
|---|---|---|---|---|
| Cloudflare Workers, static assets | The Flutter web app | Requests for static files are free and unlimited. Up to 20,000 files, 25 MiB each ([pricing](https://developers.cloudflare.com/workers/platform/pricing/), [limits](https://developers.cloudflare.com/workers/platform/limits/)). | Workers Paid: $5 a month minimum | Only when Worker code (not static files) passes 100,000 requests a day. The inbound email Worker is the one piece of code. |
| Cloudflare Workers, a second site | The public landing page, built as a small static site with Astro ([guide](https://docs.astro.build/en/guides/deploy/cloudflare/)) | Same | Same | Not expected. |
| Cloudflare Registrar | The domain | None. Sold at the registry's price ([registrar](https://developers.cloudflare.com/registrar/get-started/register-domain/)). | A .com is about $11.17 a year; a .app is $8.20 in year one, then $14.20 (unofficial price tracker: [cfdomainpricing](https://cfdomainpricing.com/)). | Day one. $11.17 / 12 = $0.93 a month. |

Notes:

- The landing page is separate because Flutter's own documentation says Flutter web output does not suit search engines ([Flutter FAQ](https://docs.flutter.dev/platform-integration/web/faq)).
- The app is served with the cross-origin isolation headers of decision 26, set in a headers file ([headers](https://developers.cloudflare.com/workers/static-assets/headers/)). A bad release is undone with one rollback command ([commands](https://developers.cloudflare.com/workers/wrangler/commands/workers/)).
- Fallback host: Firebase Hosting, free up to 10 GB stored and 360 MB transferred a day ([pricing](https://firebase.google.com/pricing)).
- Not usable: Vercel's free plan is for non-commercial use only ([terms](https://vercel.com/legal/terms)).

### 9.4 Crash reporting and product analytics

| Service | Use | Free tier | First paid step | When we would hit it |
|---|---|---|---|---|
| Sentry | Crash and error reports | Developer plan: free, one user. Read as 5,000 errors a month and 1 uptime monitor; the numbers were not visible in the page's own text, so they are not confirmed ([pricing](https://sentry.io/pricing/)). | Team: $29 a month | When a second person needs access, or errors pass the monthly allowance. |
| PostHog, EU cloud | Product analytics and feature switches | Each month: 1,000,000 events, 1,000,000 feature-switch requests, 5,000 web recordings ([pricing](https://posthog.com/pricing)) | $0.00005 per extra event | If each active user produces 200 events a month (our assumption), 1,000,000 / 200 = 5,000 active users. |

Notes:

- Sentry cannot yet turn a WebAssembly crash trace on the web into readable names ([features](https://docs.sentry.io/platforms/dart/guides/flutter/features/)). Google's Crashlytics has no web version.
- PostHog data is kept in the EU ([Flutter docs](https://posthog.com/docs/libraries/flutter), [GDPR guide](https://posthog.com/docs/privacy/gdpr-compliance)). Analytics stay off until the user agrees where consent is required, and the user can turn them off at any time. No lead text, client name or message content is ever sent as an analytics event.
- Crash reports are scrubbed of personal data before sending.

### 9.5 Push

Firebase Cloud Messaging is free (section 6.7). There is no paid step. iOS push needs the Apple membership.

### 9.6 Build services

| Service | Use | Free tier | First paid step | When we would hit it |
|---|---|---|---|---|
| GitHub Actions | Tests, Android builds, web builds and deploys | $12 of compute a month for private repositories on the free plan. Linux costs $0.006 a minute: 12 / 0.006 = 2,000 minutes ([billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions), [rates](https://docs.github.com/en/billing/reference/actions-runner-pricing)). | Pay per minute beyond the allowance | If a run takes 10 minutes (our assumption), 2,000 / 10 = 200 runs a month. |
| Codemagic | iPhone builds, which need a Mac | 250 free Mac minutes a month on a personal account ([pricing](https://docs.codemagic.io/billing/pricing/)) | $0.095 a minute | If a build takes 20 minutes (our assumption), 250 / 20 = 12 builds a month. |

Notes:

- Mac minutes on GitHub cost $0.062 each, so the $12 allowance covers only 12 / 0.062 = about 193 Mac minutes. That is why iPhone builds go to Codemagic.
- Codemagic signs the app from an App Store Connect key ([signing](https://docs.codemagic.io/yaml-code-signing/signing-ios/)), so it needs the Apple membership first.
- Apple has required Xcode 26 or later for uploads since 2026-04-28 ([Apple](https://developer.apple.com/news/upcoming-requirements/)).
- **What has and has not been built.** The research and its fact-check ran no Android or iPhone build. Decision 8 shows that an Android build was attempted in a cloud session and needed a mirror for its downloads; no result of a complete Android build is recorded. No iPhone build has been run by anyone. A WebAssembly web build with the main packages was compiled and opened in a test browser by the fact-checker of the Flutter research; real calls to the services were not exercised.

### 9.7 Uptime checks

| Service | Use | Free tier | First paid step |
|---|---|---|---|
| UptimeRobot | Checks every 5 minutes that the app, the API and the landing page answer | 50 monitors; commercial use allowed ([pricing](https://uptimerobot.com/pricing/)) | The Solo plan starts at $144 a year. Telegram, Slack and Teams alerts start there (search-snippet only). Not needed at launch. |
| healthchecks.io | Alerts when a scheduled job (feed sync, reminders) fails to report in | 20 jobs; Telegram alerts listed ([site](https://healthchecks.io/)) | Not needed at launch |

Alternatives read: Better Stack's free plan has 10 monitors and heartbeats combined ([pricing](https://betterstack.com/pricing)); Sentry's free plan was read as including one uptime monitor (not confirmed, section 9.4).

### 9.8 Running cost (researcher's estimate, not fact-checked)

| Stage | Arithmetic | Per month |
|---|---|---|
| Web-only launch on free tiers | Domain $11.17 / 12 | $0.93 |
| With the iPhone app | $0.93 + Apple $99 / 12 = 0.93 + 8.25 | $9.18, plus $25 once for Google Play |
| Production on Supabase Pro | $9.18 + $25 | $34.18 |
| With Resend Pro and Workers Paid as well | $34.18 + $20 + $5 | $59.18 |

AI usage (section 8.3), payment fees and payout charges (sections 7.4 and 7.11) and RevenueCat's 1% of all tracked revenue once it passes $2,500 a month (section 7.6) come on top and grow with use. The research's own range for 1,000 users is $34 to $59 a month, which is the last two rows.

## 10. Legal rules that the features depend on

> **Needs review by a lawyer before launch.** This section is a reading of public pages by people who are not lawyers. It exists so the features are designed the right way round. It is not advice, and nothing here should be quoted to users as legal fact.

### 10.1 Anti-spam law

**The conclusion first.** The law that applies depends on the country of the person who receives the email, and our users' clients can be in any country. The product cannot know every country's law, so it does not try to apply a different rule for each one. It applies one list of product rules, built to meet the strictest requirement found in the countries that were read. The table comes first and the list follows it.

Our users send follow-up emails through the product, and at the Autopilot level some messages go out by rule (PRD section 6). Under US law both the business being promoted and the company that sends the mail can be liable, so the rules are built into the product and not left to the user.

**What each country or region requires.** Only these places were read. Every other country is not researched.

| Country or region | Is consent needed before sending? | What each message must carry | Opt-out: how fast, and how long it must work | Penalty named in the source | Source and how sure |
|---|---|---|---|---|---|
| United States (CAN-SPAM Act) | No. It is an opt-out system. It applies to business-to-business email as well, with no exception. | An accurate "From", "Reply-To" and routing; an honest subject line; advertising identified as such; a valid physical postal address; a clear way to opt out, with no fee and no extra data asked for. | Within 10 business days. The opt-out must keep working for 30 days after sending. | Up to $53,088 per email. The business promoted and the company that sends can both be liable. | [FTC guide](https://www.ftc.gov/business-guidance/resources/can-spam-act-compliance-guide-business). Verified. The fact-checker saw a notice saying the 2026 amount stays at this level (search-snippet only). |
| Canada (CASL) | Yes, express or implied. Implied consent lasts 2 years after a purchase and 6 months after an enquiry. An address the person published counts only if it carried no "no solicitation" statement and the message relates to their business role. | The sender identified; an unsubscribe. | Within 10 business days. The unsubscribe must work for 60 days. | Up to C$1 million for a person and C$10 million for a business, per violation. | [CRTC FAQ](https://crtc.gc.ca/eng/com500/faq500.htm), [CRTC guide](https://crtc.gc.ca/eng/com500/guide.htm) (search-snippet only; the official pages were blocked). Partly verified. The 2-year and 6-month periods appeared in snippets of the CRTC guidance. The 10 business days, the 60 days and the penalties were seen only in law-firm and university summaries, some from 2015 to 2017. Verify with counsel (a lawyer) before anything is published. |
| European Union | For an individual: yes, prior consent, with an exception for a sender's own existing customers. For a business recipient: left to each country. | The sender may never hide who they are. A valid address for opting out. The right to object must be pointed out at the latest in the first message (GDPR [Article 21](https://gdpr-info.eu/art-21-gdpr/)). | No number of days in what was read. A person may object to direct marketing at any time, and the processing must then stop (GDPR Article 21). | Not stated in what was read. | [ePrivacy Directive, Article 13](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:02002L0058-20091219). Verified on a copy of the text. Article 21 was read by the researcher on an unofficial copy. |
| Europe, country by country, for business recipients | Consent needed: Germany (double opt-in advised), Austria, Italy, Spain, Netherlands, Poland, Denmark, Belgium (for an individual's address), Switzerland, and others the research does not name. Opt-out is enough: France, Hungary, Estonia, Latvia, Luxembourg, Slovenia, Croatia; and Ireland, Sweden and Finland when the message relates to the person's role. | Varies. | Varies. | Varies. | [Law-firm table, January 2024](https://res.cloudinary.com/fieldfisher/image/upload/v1706627634/PDFs/EU_e-marketing_requirements_-_January_2024_lqpl6s.pdf). The fact-checker's own reading of the file confirmed nine rows: Hungary, Estonia, Latvia, Luxembourg, Slovenia and Croatia (opt-out), and Poland, Denmark and Italy (consent). The other countries rest on the researcher's reading. A starting map only, not current law for each country. |
| France | No prior consent for a business message related to the recipient's profession, if the person was told their address may be used and can object easily and free of charge. Generic company addresses are outside these rules. | Every message identifies the sender and offers an easy way to refuse. | Not stated. | Not stated. | [CNIL](https://www.cnil.fr/fr/la-prospection-commerciale-par-courrier-electronique), page dated 2026-06-10. Verified. |
| United Kingdom | To a company: no. To a sole trader or some partnerships: yes, because they count as individuals. | The sender identified; an opt-out address. A named person at a company keeps the right to object. | Not stated in what was read. | Up to £17.5 million or 4% of turnover since 5 February 2026. | [ICO guidance](https://ico.org.uk/for-organisations/direct-marketing-and-privacy-and-electronic-communications/business-to-business-marketing/), [ICO statement](https://ico.org.uk/about-the-ico/media-centre/news-and-blogs/2026/02/statement-on-the-commencement-of-the-data-use-and-access-act-duaa) (search-snippet only; the pages were blocked). |
| Australia (Spam Act) | Yes, express or inferred. The sender must keep evidence of it. | The sender's identity and contact details; a free unsubscribe. The research adds that no sign-in may be required; the fact-checker did not see that point. | Within 5 working days (the fact-checker notes that the Act itself says 5 business days). The unsubscribe must work for 30 days. | Not stated in what was read. | [ACMA fact sheet](https://www.acma.gov.au/sites/default/files/2024-05/Fact%20sheet%20-%20email%20and%20SMS%20unsubscribe%20rules.pdf) (search-snippet only; the file was blocked). Partly verified. Verify with counsel. |
| Pakistan, where the company is run from (Prevention of Electronic Crimes Act 2016, known as PECA, s.25) | No prior-consent rule in what was read. Sending harmful, fraudulent, misleading, illegal or unsolicited information without permission is an offence. "Unsolicited" means marketing sent after the recipient has explicitly refused it. | Direct marketers must offer an unsubscribe. | Not stated. | First offence: fine up to Rs 50,000. Later offences: Rs 50,000 to Rs 1 million. Harmful or fraudulent spam: up to 3 months in prison or Rs 50,000 to Rs 5 million. | [Copy of the Act](https://nasirlawsite.com/laws/peca1.htm) on a law site, not the official gazette. The text matches that copy. Not checked against the 2025 amendments. Get the official text before quoting penalties. |

Three points to read with the table:

- **Sole traders.** Where a user's client is a sole trader, the UK counts that client as an individual, so the stricter consent rule applies.
- **What kind of email the product sends.** The researcher's reading is that a reply to an enquiry, a proposal the client asked for, an invoice and a payment reminder to an existing client are messages about an existing matter, not marketing, provided no marketing is mixed in. A lawyer must confirm this for each country. The product does not offer cold outreach to strangers (section 7.10).
- **Which law reaches us.** Whether a sender outside a country is bound by that country's law was not researched. For Canada this was named as an open question. The product rules below do not depend on the answer.

**One list of product rules that meets the strictest requirement found.** Each rule names the requirement it is built to meet. The first five are the ones the owner's brief requires.

1. **Sender identity.** Every email shows the user's real name or business name. The subject line is written or approved by the user. A postal address is required before a user can run a sequence or switch on any rule that sends email, and it is shown in the footer. *Strictest requirement met:* the United States (accurate sender, honest subject, a valid postal address). The other countries read ask that the sender be identified; Australia also asks for contact details.
2. **Unsubscribe.** A visible link in every automated email, plus the one-click headers (section 6.1). It takes effect at once, needs no sign-in, costs nothing and asks for no extra data. The link does not expire. *Strictest requirement met:* for speed, Yahoo's sender rule of 2 days and Australia's 5 working days; for lifetime, Canada's 60 days (search-snippet only).
3. **Suppression list.** One list per workspace. A suppressed address cannot be emailed again by a sequence or a rule. Importing it again does not remove it, and no rule can remove it. *Strictest requirement met:* GDPR Article 21 (processing must stop); the US 10 business days; Pakistan's rule on sending after an explicit refusal.
4. **Sending limits.** A low daily limit per workspace, lower for new workspaces, and a limit per recipient. Sending pauses by itself when bounces or complaints rise. No list sends. *Requirement met:* no law in the table sets a number. This answers the mailbox providers' spam-rate ceiling of 0.3% (section 6.1) and our payment providers' ban on bulk marketing (section 7.10).
5. **User review before the first send.** The first send of every sequence and of every automatic rule is held until the user has read and approved it. Text written by AI is never sent until the user has approved that exact text (decision 40). *Requirement met:* the owner's brief. No law in the table asks for it.
6. **Only people with a link to the user.** A sequence or a rule sends only to a person who contacted the user first or whom the user added as a client (decision 40). There is no "send to this list". *Strictest requirement met:* the consent-first countries (Canada, Australia, the EU for individuals, and Germany and others for business recipients). An enquiry is the event from which Canada counts 6 months of implied consent (search-snippet only). This rule lowers the risk. It does not prove consent in every case.
7. **Record of source and consent.** Each contact keeps where the address came from, when, and the country if known. Marketing consent from a form is stored with the text version and the time (section 5.2). *Strictest requirement met:* Australia (evidence of consent must be kept); Canada's time limits on implied consent; GDPR Article 14.
8. **Warning for consent-first countries.** Before a sequence starts for a contact in a consent-first country, the app warns the user that prior consent is needed and shows the date of the enquiry. Consent-first here means Canada, Australia and the European countries listed under "consent needed" in the table. For a UK contact the warning says that a sole trader counts as an individual. When the country is not known, the app shows the same warning, because it cannot rule out a consent-first country. *Strictest requirement met:* CASL, the Spam Act, the EU country rules.
9. **First message to a contact who did not write in.** When a contact was imported or added by hand, the first email carries a line saying where the user got the address, and the unsubscribe link is the way to object. *Strictest requirement met:* GDPR Article 14, and Article 21 (the right to object is pointed out at the latest in the first message).
10. **Stop conditions.** Everything queued for a person stops when they reply, unsubscribe, object or bounce, when the lead is marked Lost, or when the client is marked "do not contact". *Strictest requirement met:* GDPR Article 21; the brief's "stop on reply".
11. **No marketing mixed into messages about an existing matter.** Acknowledgements, contracts, invoices, reminders and receipts are built from templates that carry no marketing. *Requirement met:* this keeps those messages inside the researcher's reading above, which a lawyer must still confirm.
12. **Acceptable-use terms.** Our terms ban bought and scraped lists and make the user responsible for having a lawful reason to email each contact. Nothing in the app presents these rules to users as legal advice.

These rules are the researcher's design, extended here to messages sent by rule (proposal, not tested). Three points go one step beyond the research, so that one list can cover every country in the table: the postal address for every sending rule and not only for sequences (rule 1), the link that does not expire (rule 2), and the warning when the country is not known (rule 8). A lawyer must confirm that the list meets each country's law.

**Not researched:** any country outside the table; whether Canada's law reaches a sender outside Canada; Pakistan's 2009 telecom rules on SMS spam; the 2025 amendments to Pakistan's Act; consent rules for tracking whether a client opened a document.

### 10.2 E-signature law

**The conclusion first.** Four jurisdictions were read: the United States, the European Union, the United Kingdom and Pakistan. In each, the law read says that a signature on an ordinary business contract is not invalid only because it is electronic. Each excludes some kinds of document. For every other country the research has no answer, so the product tells the signer that acceptance depends on their own law and their client's.

An **electronic signature** here means a typed or drawn signature made by a clear "I agree to sign" action on a document page.

| Place | Law | What it says | Documents it does not cover | Source |
|---|---|---|---|---|
| United States | ESIGN Act | A signature or contract cannot be denied effect only because it is electronic. An electronic signature is a sound, symbol or process attached to a record and adopted with intent to sign. | Wills; family-law matters such as adoption and divorce; most of the Uniform Commercial Code; court documents; certain notices such as eviction and insurance cancellation. | [s.7001](https://www.law.cornell.edu/uscode/text/15/7001), [s.7003](https://www.law.cornell.edu/uscode/text/15/7003), [s.7006](https://www.law.cornell.edu/uscode/text/15/7006) |
| United States, state level | Uniform Electronic Transactions Act | Adopted by every state except New York, which has its own law (search-snippet only). Applies where the parties agreed to deal electronically. | As set by each state. | [New Jersey's version](https://pub.njleg.gov/Bills/2000/PL01/116_.HTM) |
| European Union | eIDAS Regulation, Article 25 | A signature cannot be denied legal effect only because it is electronic or because it is not a "qualified" signature. Only a qualified signature is equal to a handwritten one everywhere. National rules on form still apply. | Set by national law. | [eIDAS](https://eur-lex.europa.eu/legal-content/EN/TXT/HTML/?uri=CELEX:02014R0910-20240520), read on [this copy](https://www.legislation.gov.uk/eur/2014/910/article/25/adopted) |
| United Kingdom | Electronic Communications Act 2000, s.7; Law Commission report of 2019 | Electronic signatures are admissible as evidence. They are valid if the signer intends to sign and any required formalities are met. | Deeds: the witness must be physically present. Wills and registered land transfers were outside the report. | [s.7](https://www.legislation.gov.uk/ukpga/2000/7/section/7), [Law Commission](https://lawcom.gov.uk/document/electronic-execution-of-documents) |
| Pakistan | Electronic Transactions Ordinance 2002 | A document is not invalid for being electronic (s.3). A signature requirement is met by an electronic signature (s.7). Legal presumptions attach only to "advanced" signatures (s.9); a disputed simple signature must be proved by showing a security procedure was applied (Article 78-A). | Negotiable instruments, powers of attorney, trusts, wills, and contracts for sale or transfer of land and buildings (s.31). | [Ordinance text](https://www.sbp.org.pk/assets/documents/laws_regulations/ETC202.pdf) |

**Limits the product must state, in the product itself:**

1. "This is a simple electronic signature." The words "qualified", "advanced" and "equal to a handwritten signature" are never used.
2. "Not for these documents": wills, powers of attorney, trusts, cheques and other negotiable instruments, sale or transfer of land or buildings, deeds that need a witness, family-law and court documents. The contract templates in the product are for service agreements, proposals, non-disclosure agreements and statements of work only.
3. Before signing, the signer sees a statement that they agree to sign electronically, and can decline and ask for another format.
4. The signature is tied to one exact version of the document. The document cannot be changed after signing.
5. Every party receives the final signed PDF and can download it at any time (decision 21).
6. "Whether an electronic signature is accepted for your contract depends on the law of your country and your client's. If in doubt, ask a lawyer."

**The audit trail.** No law read gives a list. This is the researcher's engineering inference from the rules on attribution, integrity and retention: signer's name and email; the event that verified them (a link sent to their email, or a one-time code); times in UTC for sent, viewed, consented and signed; IP address; browser details; a SHA-256 fingerprint of the document before and after signing; the version of the consent text; and a certificate page added to the PDF.

**What the research covered, and what it did not.** Users and their clients can be in any country (decision 37), so the table above is a starting set only.

| | Covered | Not covered |
|---|---|---|
| Countries | United States (the federal Act, and New Jersey's version of the state law), European Union, United Kingdom, Pakistan. | Every other country. The fact-checker named Canada, Australia, India and the Gulf states as gaps. Inside the EU, each country's own rules on form were not read. |
| Kind of signature | A simple electronic signature: typed or drawn, made by a clear action. | Advanced and qualified signatures. The product does not offer them. |
| Document types | Ordinary business documents between a freelancer or agency and a client: proposals, service agreements, non-disclosure agreements and statements of work. | Every other type. That includes contracts with a consumer, for which the US Act adds a consent step before electronic disclosures (15 U.S.C. 7001(c)); employment contracts; and any document that needs a witness, a notary or a stamp. The documents each law excludes are in the table above. |
| Two parties in different countries | Nothing. | Which country's law decides whether the signature is accepted. |
| Pakistan, two open points | The Ordinance's text and its list of excluded documents. | Stamp duty on electronic contracts. Whether the government has extended the Ordinance to any excluded document. |

**How sure the table of laws is.** The fact-checker read 15 U.S.C. 7003 and 7006, eIDAS Article 25 (on a copy of the regulation), the UK section, the Law Commission report and the text of Pakistan's Ordinance, and all matched. It did not re-open 15 U.S.C. 7001 or the eIDAS articles that define advanced and qualified signatures. The statement about every US state except New York is (search-snippet only).

### 10.3 Privacy law and where the data is kept

**The conclusion first.** For the leads and clients in a workspace, our user is the controller and we are the processor. We owe each user a written data processing agreement and a public list of sub-processors. The recommended database region is Frankfurt (decision 42), so client data would be stored in the EU. Three questions are open and need a lawyer before we sell to customers in the EU: how EU personal data may lawfully be handled by a company in Pakistan, whether we must appoint a representative in the EU, and what applies in the UK. Nothing below is legal advice.

**What the research establishes, and what it does not.**

| Topic | Established | Not confirmed, or not researched |
|---|---|---|
| Who the law reaches | The GDPR applies to a company outside the EU when it offers services to people in the EU ([Article 3](https://gdpr-info.eu/art-3-gdpr/)). | The fact-checker did not re-open Article 3. The privacy law of every country outside the EU, California and Pakistan. |
| Roles of controller and processor | Our user is the controller for the data in a workspace, and we are the processor. We are the controller for our users' own account, billing and usage data. | This is the researcher's reading; no lawyer has confirmed it. Whether a merchant of record is our processor or a controller in its own right. |
| Data processing agreement (DPA) | [Article 28](https://gdpr-info.eu/art-28-gdpr/) requires one and says what it must cover. | The agreement is not drafted. The research says counsel must draft it, including any EU standard contractual clauses. |
| Sub-processors | Article 28 allows them only with the controller's authorisation and with notice of changes. Anthropic's Commercial Terms include a DPA (not fact-checked). Google acts as a processor under the Firebase data terms. PostHog says a DPA is available (not fact-checked). | The data terms of Supabase, Resend, Cloudflare, Sentry, RevenueCat and the payment providers were not read. |
| Where the data is kept | Frankfurt is on Supabase's list of regions, and the choice is permanent. PostHog's EU cloud keeps analytics data in the EU. | Where every other sub-processor keeps and handles data. Text sent for AI work goes to Anthropic, which keeps it for up to 30 days (section 8.6); where Anthropic handles it was not researched. |
| Transfers out of the EU | Pakistan is not on the European Commission's list of adequacy decisions (search-snippet only). | Everything else. That standard contractual clauses would be needed is the researcher's general knowledge, not a page that was read. The transfer assessment an EU customer would need, and whether hosting in the EU changes the answer, were not researched. Verify with counsel. |
| EU representative | [Article 27](https://gdpr-info.eu/art-27-gdpr/) requires one unless the processing is occasional and low-risk. The fact-checker thinks that exception is unlikely to fit us. | What a representative costs. |
| United Kingdom | Nothing. | UK privacy law as a whole, the UK's own representative rule and the UK regulator's fee. |
| AI | Apple requires explicit permission before personal data is shared with a third-party AI (section 8.9). | The EU AI Act's transparency duties for an AI assistant. |

The rest of this section gives the detail behind each row.

**Who the law reaches.** The GDPR applies to a company outside the EU when it offers services to people in the EU ([Article 3](https://gdpr-info.eu/art-3-gdpr/)). We will.

**Roles.**

| Data | Controller | Processor |
|---|---|---|
| Leads, clients, proposals, contracts, invoices in a workspace | Our user | Us |
| Our users' accounts, billing records and usage | Us | Our service providers |

**Data processing agreement.** [Article 28](https://gdpr-info.eu/art-28-gdpr/) requires a written contract between each user and us. It must cover: what is processed and why; that we act only on the user's instructions; confidentiality; security; sub-processors only with authorisation and notice of changes; help with requests from individuals; return or deletion at the end; and support for audits. We publish it as part of our terms. A lawyer drafts it.

**Where the data is kept (decision 42).** The recommended Supabase region is Frankfurt (eu-central-1). The owner picks the region when creating the project, and it cannot be changed later (section 9.1). The decision gives two reasons:

1. Frankfurt is central for an international user base.
2. It keeps client data in the EU, which makes privacy questions from European clients easier to answer.

What this does and does not mean:

- The region sets where the Supabase project is hosted. Whether backups, logs and server functions stay in that region was not researched.
- Data handled by the other services does not follow the Supabase region: text sent to Anthropic for AI work, email passing through Resend and Cloudflare, push messages through Google, crash reports to Sentry, and subscription status at RevenueCat. Where each keeps data was not researched.
- So the privacy policy may say where the database is hosted. It may not say that all data stays in the EU.

**Transfers.** Storing the database in Frankfurt does not by itself answer the transfer question, because our company is in Pakistan and the service is run from there. What is known is one line: Pakistan has no adequacy decision (search-snippet only). Section 5.4 lists the open points. A lawyer must settle them before we sell to EU customers.

**Sub-processor list.** A public page, updated before any change. The planned list (proposal):

| Sub-processor | What it handles | Section |
|---|---|---|
| Supabase | Database, files, sign-in, server functions | 9.1 |
| Anthropic | Text sent for AI extraction, drafting and the assistant | 8 |
| Resend | Outgoing email | 9.2 |
| Cloudflare | Web hosting, inbound email, DNS | 9.2, 9.3 |
| Google (Firebase Cloud Messaging) | Push notification delivery | 6.7 |
| Sentry | Crash reports | 9.4 |
| PostHog | Product analytics, with consent | 9.4 |
| RevenueCat | Subscription status | 7.6 |
| The web payment provider (Paddle, Polar or Creem) | Our subscribers' payments. Whether a merchant of record is our processor or a controller in its own right is a question for the lawyer. | 7 |
| Slack, Telegram, Discord | Alerts, only for a user who connects one | 6.6 |

**EU representative.** [Article 27](https://gdpr-info.eu/art-27-gdpr/) requires a company outside the EU to appoint a representative in the EU in writing, unless its processing is occasional, low-risk and not large-scale sensitive data. The fact-checker notes that "occasional" is narrow and a service continuously serving EU users is unlikely to qualify. So the working assumption is that we need one once we have EU customers. The cost of a representative service was not researched. The UK's separate representative rule and the UK regulator's fee were not researched.

**Breaches.** A controller must tell the authority within 72 hours where feasible; a processor must tell the controller without undue delay ([Article 33](https://gdpr-info.eu/art-33-gdpr/)). We keep a written procedure to tell affected users quickly enough for them to meet their 72 hours.

**California.** The CCPA applies to a business above $26,625,000 of yearly revenue for 2025 and 2026, and $28,488,750 from 1 January 2027 ([California regulator](https://www.cppa.ca.gov/regulations/cpi_adjustment.html)). It also applies to a business that buys, sells or shares the personal information of 100,000 or more California consumers or households, or earns 50% or more of its revenue from selling or sharing personal information ([California Attorney General](https://oag.ca.gov/privacy/ccpa)). It will not apply at launch.

**Pakistan.** The Personal Data Protection Bill had not become law according to sources up to about October 2026 ([Chambers guide](https://chambers.com/practice-guides/guides/data-protection-privacy-2026/pakistan/law-and-practice), search-snippet only). November and December 2026 are not confirmed. Re-check before launch.

**Every other country.** Our users and their clients can be in any country (decision 37). The privacy law of no other country was read. This document makes no claim about any of them.

**Store privacy forms.**

| Store | Requirement | Source |
|---|---|---|
| Apple | "App Privacy" details: every type of data collected by the app and by the software kits inside it, the purpose, whether it is linked to the user, and whether it is used for tracking. A public privacy policy address. | [Apple](https://developer.apple.com/app-store/app-privacy-details/) |
| Google Play | The Data safety form is required for every app. It covers collection, sharing, purposes, encryption in transit and deletion, including data handled by software kits. A wrong form can block updates or remove the app. | [Google](https://support.google.com/googleplay/android-developer/answer/10787469) |

Both forms must cover push tokens, analytics, crash reports and text sent to the AI provider.

**Account deletion.**

| Store | Requirement | Source |
|---|---|---|
| Apple, guideline 5.1.1(v) | An app that lets users create an account must let them start deleting it inside the app. Deactivation is not enough. If deletion finishes on the web, the app links straight to that page. | [Apple](https://developer.apple.com/support/offering-account-deletion-in-your-app/) |
| Google Play | A deletion path inside the app **and** a web link that works without the app. Associated data must be deleted and any retention disclosed. | [Google](https://support.google.com/googleplay/android-developer/answer/13327111) |

The product has "Delete account" in Settings on every platform and a public web page for the same request (PRD principle 8). Deletion removes the workspace's data from our database and files and asks our sub-processors to delete their copies. Export is offered first.

**Sharing with a third-party AI.** Apple's guideline 5.1.2(i) requires clear disclosure and explicit permission before personal data is shared with a third-party AI (section 8.9).

**Not researched:** how EU personal data may lawfully be transferred to a company in Pakistan (section 5.4); the EU AI Act's transparency duties for an AI assistant; UK privacy law, the UK representative and fee; the privacy law of any country outside the EU, California and Pakistan.

### 10.4 Regional formats and tax on invoices (decision 44)

**The conclusion first.** The app lets a user write an invoice that fits their own country. It does not decide which tax applies, at what rate, or to whom. That is the user's responsibility. The research did not cover tax in any country.

**What the app supports** (decision 44; PRD section 7).

| Item | What the app does |
|---|---|
| Dates, numbers, currency, first day of the week, time zone | They follow the user's region, not the language. The app takes the region from the device, and the user can change it. |
| PDF paper size | Letter for the United States and Canada, A4 elsewhere. The user can change it. |
| Tax lines | An invoice can carry tax lines (VAT, GST or sales tax) with their rates. The user chooses them. |
| Tax IDs | An invoice can show a tax ID for each side. |
| Reverse-charge note | An invoice can carry a reverse-charge note. The user decides when to add it. |

**What the app does not do.** It does not work out which tax applies; the user chooses (PRD section 7). It gives no tax advice.

**What the research has on this: nothing.** No tax rule of any country was read. That includes VAT in the EU and the UK, GST, US sales tax, e-invoicing rules, and the fields a tax invoice must carry. So:

- Nothing in the app, the invoice templates, the website or the help pages may say what tax a user must charge or what makes an invoice valid in a country.
- The invoice screen carries a plain line (proposal, not tested): "Tapish does not give tax advice. You choose the tax on your invoices. Ask an accountant what applies to you and your client."
- An invoice sent by an Autopilot rule carries only the tax lines the user set up. A rule does not choose a tax (proposal, not tested).

Two separate matters, so they are not confused with this one:

- **Tax on our own subscription sales.** The merchant of record sells to our customers in its own name and handles sales tax on those sales (section 7).
- **The owner's own tax in Pakistan** on money received from abroad is in section 7.11.

## 11. Checklist for the owner: accounts, verifications and approvals

Listed in the order to start them. Slow or uncertain items come early because other work waits on them. "Reported time" is what the provider's own page says, unless marked. Where the research gives no time, the table says so.

Steps that spend money, accept legal terms in the owner's name or publish something are the owner's to take (working rule 2). Everything before each step is prepared for the owner first.

**Start in week 1**

| # | Item | Why now | Reported time | Cost |
|---|---|---|---|---|
| 1 | Domain, at Cloudflare Registrar, and a Cloudflare account | Everything else needs the domain: the website, email, the Paddle application. | Minutes. | About $11.17 a year for a .com (unofficial tracker). Account free. |
| 2 | Formal trademark search for the name (decisions 6 and 43) | Cheaper to change the name before the domain, stores and payment accounts carry it. Decision 43 confirms the final name only in Phase 8, but items 1, 3, 4 and 10 put the name on accounts much earlier, so the search belongs before them. | not researched | not researched |
| 3 | Apple Developer Program, as an individual. Then: sign the paid-apps agreement, complete the US tax form, **try to add the bank account**, apply for the Small Business Program. | The largest unknown in the plan. Enrolment from Pakistan and payout to a Pakistani bank are not confirmed. | Not stated by Apple. Forum reports of long delays could not be opened. | 99 USD a year. |
| 4 | Google Play Console, personal account. Verify identity and an Android 10 or later phone. | The closed test takes at least 14 days and cannot begin until the app is set up in the console. | Account verification time: not researched. Closed test: 14 days with 12 testers, then a review that "usually takes seven days or less". | $25 once. Prepaid cards are not accepted. |
| 5 | Recruit 20 or more Android testers | 12 must stay opted in for 14 days without a break. | Depends on the owner. | $0 |
| 6 | Bank: open an exporter's foreign-currency account. Ask the bank and a tax adviser in writing how a rupee credit from Stripe or Wise is recorded. | Decides whether Polar and Creem are usable fallbacks. | not researched | not researched |
| 7 | Supabase account and a development project. Choose the region with care: it cannot be changed. Decision 42 recommends Frankfurt; nobody has timed it, so time it first (section 9.1). | Phase 1 needs it. | Minutes. | $0. Pro, from $25 a month, before real users. |
| 8 | Anthropic Console account; buy the $5 minimum credit; note the tier. | Proves that the owner's card works and shows the spending cap. | Minutes. | $5 minimum, not refundable, expires in a year. |

**Start as soon as the website exists**

| # | Item | Why now | Reported time | Cost |
|---|---|---|---|---|
| 9 | Website live on our domain: one product, prices, terms, privacy policy, refund policy, contact address. Lawyer's review of those texts first. The same review covers the open questions of section 10: the data processing agreement, how EU data may be handled from Pakistan, the EU representative, and whether the product rules in section 10.1 meet each country's law. | Paddle, Polar and Creem all review the live site. Google's and Microsoft's verifications need the homepage and privacy policy too. | Our own work. Lawyer's time: not researched. | Lawyer: not researched. |
| 10 | Paddle application as a sole trader. Ask support to pre-check a seller in Pakistan. Send the real feature list, Autopilot included, and ask for written clearance. | Billing code waits on the answer (section 7.3). | Identity check "typically instant", or 1 to 3 business days if reviewed by hand. Website review time: not stated. | $0 to apply. 5% + 50¢ per sale. |
| 11 | If Paddle refuses: Polar, then Creem. Do item 6 first. | Fallbacks. | Polar: automated first review; one founder reports about 30 minutes. Creem: 1 to 2 working days. | $0 to apply. |
| 12 | Resend account; add the sending domain's DNS records (SPF, DKIM, DMARC). Cloudflare Email Routing for the inbound domain. | Sign-in email and all product email depend on it. | Self-service. Time for records to verify: not stated. | $0 on the free tier. |
| 13 | Register with the Pakistan Software Export Board; keep tax registration current. | Affects the tax rate on export proceeds (section 7.11). | not researched | Rs 1,000 reported (search-snippet only). |

**Start when the feature that needs it is being built**

| # | Item | Needed for | Reported time | Cost |
|---|---|---|---|---|
| 14 | RevenueCat account. Connect the stores. Connect Paddle only after Paddle approves. | Store subscriptions (section 7.6). | Self-service. | $0 until $2,500 a month of tracked revenue, then 1%. |
| 15 | Firebase project; an Apple push key (needs item 3); a web push key. | Push (section 6.7). | Self-service. | $0 |
| 16 | Google Cloud project and sign-in client. Apple sign-in setup (needs item 3; the web secret is renewed every 6 months). | Sign in with Google and Apple. | Self-service. Google's consent-screen checks for sign-in: not researched. | $0 |
| 17 | Sentry and PostHog (EU region) accounts. | Crash reports and analytics. | Minutes. | $0 on free tiers. |
| 18 | Codemagic account with an App Store Connect key (needs item 3). | iPhone builds. | Self-service. | $0 for 250 Mac minutes a month. |
| 19 | UptimeRobot and healthchecks.io accounts. | Uptime checks. | Minutes. | $0 |
| 20 | A Slack app (not listed) and a Telegram bot. | Alerts (section 6.6). | Self-service. | $0 |

**Written permissions to ask for (one email each)**

| # | Ask | For | Reported time | Cost |
|---|---|---|---|---|
| 21 | Hacker News (hn@ycombinator.com): may a paid product show hiring-thread comments with a link back? | The Hacker News feed (section 4.9). | Unknown. | $0 |
| 22 | We Work Remotely (hello@weworkremotely.com): may the RSS feed be shown inside a signed-in lead inbox? | The We Work Remotely feed. | Unknown. | $0 |
| 23 | Remotive (hello@remotive.com): permission for a signed-in app, or the price of the private API. | The Remotive feed. | Unknown. | Private API price not published. |
| 24 | Freelancer.com (api-support@freelancer.com): does the current programme approve a "work sourcer" app? | A Freelancer.com adapter (section 4.6). | App review about 5 business days, from pages dating from about 2017. | No API fee stated. |
| 25 | Upwork (partnerships@upwork.com): what are the conditions under Integration Terms s.7.4? | Knowing whether any official route exists (section 4.4). | Unknown. | $0 |
| 26 | Zapier: are invoice triggers and record actions acceptable under rule 1.4? | A listed Zapier app (section 6.8). | Unknown. | $0 |

**Later verifications, only when the feature is wanted**

| # | Item | Needed for | Reported time | Cost |
|---|---|---|---|---|
| 27 | Google sensitive-scope verification. Read the Workspace AI Tools Addendum first. | Sending through Gmail; Google Calendar sync (sections 6.3, 6.4). | Up to 10 days, by Google's own figure. | No fee mentioned. |
| 28 | Microsoft publisher verification through a Partner Program account. | Sending through Outlook; Outlook calendar. | Not stated. Eligibility for a sole proprietor in Pakistan not checked. | No charge, per Microsoft. |
| 29 | Meta Business Verification, then App Review as a Tech Provider. | WhatsApp Business Platform (section 6.5). | Template review up to 24 hours; verification and App Review times not stated in the research. | No programme fee mentioned. Users pay Meta per message. |
| 30 | Slack Marketplace listing. | A listed Slack app. Needs 10 or more active workspaces first. | First review up to 10 business days; functional review up to 10 weeks. | No fee stated. |
| 31 | Zapier public listing; Make approval. | Listed apps (section 6.8). Zapier needs a fully launched product. | Not stated. | Zapier: free. Make: not stated. |
| 32 | An EU representative, if the lawyer says one is needed. | Selling to EU customers (section 10.3). | not researched | not researched |
| 33 | A D-U-N-S number. | Only if the owner prefers a Google Play organisation account. | Up to 30 days. Availability for a Pakistani sole proprietor not confirmed. | Free. |

Not on the list, on purpose: Google's restricted-scope security assessment (we do not ask for Gmail read access), an Upwork API key (decision 5), and a Stripe account (not available in Pakistan).

## 12. Keys and settings

**Rules.**

- No secret is ever committed to the repository. The repository holds a `.env.example` file with these names and empty values.
- **Only the publishable key and public identifiers ever reach the app.** A public identifier is a value the provider designed to be visible in an app, such as a Sentry DSN or a Google sign-in client ID. It lets the app talk to the service but grants no access to data.
- Every secret lives on the server: in Supabase's function secrets, or in the provider's own dashboard.
- An optional value that is missing switches its integration off, and that integration is then absent from the app (section 3). A missing value never causes an error screen.
- Secrets that belong to one workspace are data, not settings: a user's API keys, webhook signing secrets, a pasted Discord address, a Slack webhook address, tokens for a connected account. They are stored encrypted in the database and never appear in this table.

**A note on the Supabase names.** Supabase does not allow our own function secrets to begin with `SUPABASE_`. Inside a server function, the platform itself supplies the project address and keys under its own names (for the new key types, `SUPABASE_PUBLISHABLE_KEYS` and `SUPABASE_SECRET_KEYS`). So `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` and `SUPABASE_SECRET_KEY` below are the names used in `.env.example`, in local development and in the build pipeline. They are never created by hand as function secrets.

### 12.1 Values that reach the app (all public)

| Name | Required? | What it is | What turns on when it is set |
|---|---|---|---|
| `SUPABASE_URL` | Required for real accounts | The address of our Supabase project | Sign-in and sync. Without it the app offers Demo Mode only. |
| `SUPABASE_PUBLISHABLE_KEY` | Required for real accounts | Supabase's key for apps. Row-level security limits what it can reach. | Same as above. |
| `GOOGLE_OAUTH_CLIENT_ID` | Optional | Public ID of our Google sign-in client | The "Continue with Google" button. |
| `SENTRY_DSN` | Optional | Public address for sending crash reports | `CrashReporter` |
| `POSTHOG_KEY` | Optional | Public project key | `ProductAnalytics`, subject to the user's consent |
| `POSTHOG_HOST` | Optional, with `POSTHOG_KEY` | The EU address, `https://eu.i.posthog.com` | Keeps analytics data in the EU |
| `REVENUECAT_APPLE_PUBLIC_KEY` | Optional | RevenueCat's public key for the iPhone app | Purchase buttons on iPhone and iPad |
| `REVENUECAT_GOOGLE_PUBLIC_KEY` | Optional | RevenueCat's public key for the Android app | Purchase buttons on Android |
| `PADDLE_CLIENT_TOKEN` | Optional | The public token for Paddle's web checkout | The upgrade button on the web |
| `FIREBASE_WEB_PUSH_KEY` | Optional | The public web push key | Push in browsers |
| `CAPTCHA_SITE_KEY` | Optional | Public key of the form challenge | The challenge on public forms |

The Firebase configuration files for Android and iOS also hold public identifiers and are added at build time.

### 12.2 Values that stay on the server (all secret unless marked)

| Name | Required? | What turns on when it is set |
|---|---|---|
| `SUPABASE_SECRET_KEY` | Required | Server functions and scheduled jobs. It bypasses row-level security, so it is used only in server code. |
| `ANTHROPIC_API_KEY` | Optional | `AiProvider`: lead reading, proposal drafts, the assistant |
| `AI_MODEL_DRAFT` | Optional setting, not secret. Default `claude-opus-5-6` | Model for drafts and the assistant (decision 19) |
| `AI_MODEL_EXTRACT` | Optional setting, not secret. Default `claude-haiku-5-5` | Model for extraction and classification |
| `AI_MONTHLY_SPEND_CAP_USD` | Required when `ANTHROPIC_API_KEY` is set. Not secret. | The whole-product spending cap; AI pauses when it is reached |
| `RESEND_API_KEY` | Optional | `EmailSender`: real email. Also used for sign-in email. |
| `EMAIL_SENDING_DOMAIN` | Required with `RESEND_API_KEY`. Not secret. | The verified domain that mail is sent from |
| `INBOUND_EMAIL_DOMAIN` | Optional. Not secret. | The domain of forwarding and reply addresses |
| `INBOUND_EMAIL_SECRET` | Required with `INBOUND_EMAIL_DOMAIN` | `InboundEmail`: proves that an incoming message came from our own mail Worker |
| `BILLING_WEB_PROVIDER` | Optional setting, not secret: `paddle`, `polar` or `creem` | Which web checkout `BillingProvider` uses |
| `PADDLE_API_KEY` | Optional | Paddle: creating checkouts, reading subscriptions |
| `PADDLE_WEBHOOK_SECRET` | Required with `PADDLE_API_KEY` | Checks that a payment event really came from Paddle |
| `POLAR_ACCESS_TOKEN`, `POLAR_WEBHOOK_SECRET` | Optional, fallback only | Polar as the web checkout |
| `CREEM_API_KEY`, `CREEM_WEBHOOK_SECRET` | Optional, second fallback only | Creem as the web checkout |
| `REVENUECAT_WEBHOOK_SECRET` | Optional | Store purchases update the `entitlements` table |
| `FCM_SERVICE_ACCOUNT_JSON` | Optional | `PushSender`: push to Android, iOS and browsers |
| `TELEGRAM_BOT_TOKEN` | Optional | `ChatNotifier`: Telegram alerts |
| `SLACK_CLIENT_ID` | Optional. Not secret, but used only on the server. | `ChatNotifier`: the "Add to Slack" step |
| `SLACK_CLIENT_SECRET` | Required with `SLACK_CLIENT_ID` | Completes the Slack connection |
| `GOOGLE_OAUTH_CLIENT_SECRET` | Required with `GOOGLE_OAUTH_CLIENT_ID` | Google sign-in. Entered in Supabase's sign-in settings. |
| `APPLE_SIGNIN_SERVICE_ID`, `APPLE_SIGNIN_SECRET` | Optional | Sign in with Apple on the web. The secret is renewed every 6 months. |
| `MICROSOFT_CLIENT_ID`, `MICROSOFT_CLIENT_SECRET` | Optional, later | Sending through Outlook, after publisher verification |
| `JOB_FEEDS_ENABLED` | Optional setting, not secret. A list, for example `jobicy,himalayas,remoteok` | `JobFeed`: which boards are synced. A board is added only when its terms or a written permission allow it. |
| `HIMALAYAS_API_KEY` | Optional | Higher request limits for the Himalayas feed |
| `CAPTCHA_SECRET_KEY` | Required with `CAPTCHA_SITE_KEY` | Checks the challenge on public forms |

### 12.3 Values used only by the build pipeline (all secret)

| Name | What it is for |
|---|---|
| `SUPABASE_ACCESS_TOKEN`, `SUPABASE_DB_PASSWORD`, `SUPABASE_PROJECT_ID` | Applying database changes from the pipeline |
| `CLOUDFLARE_API_TOKEN`, `CLOUDFLARE_ACCOUNT_ID` | Deploying the web app and the landing page |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | Signing the Android app |
| `PLAY_SERVICE_ACCOUNT_JSON` | Uploading to Google Play |
| `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_PRIVATE_KEY` | Signing and uploading the iPhone app from Codemagic |

The pipeline applies database changes with `supabase db push --yes --remote`, as Supabase's own guide does. In version 3 of the Supabase command-line tool, the same command without `--remote` writes to the local database, so an old-style script would skip production without an error (fact-checker's finding).

**How sure these names are.** These names were set when this document was commissioned and are fixed: `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, `SUPABASE_SECRET_KEY`, `ANTHROPIC_API_KEY`, `RESEND_API_KEY`, `PADDLE_API_KEY`, `PADDLE_WEBHOOK_SECRET`, `REVENUECAT_WEBHOOK_SECRET`, `SENTRY_DSN`, `POSTHOG_KEY`, `TELEGRAM_BOT_TOKEN`, `SLACK_CLIENT_ID`, `SLACK_CLIENT_SECRET` and `GOOGLE_OAUTH_CLIENT_ID`. The three Supabase pipeline names are the ones Supabase's own guide uses. Every other name is our own choice (proposal, not tested). The exact set of credentials each provider issues was not researched for Paddle, Polar, Creem, RevenueCat or the form challenge, so a name may be added or dropped when that adapter is written against the provider's current documentation. `.env.example` in the repository is the list of record once Phase 1 creates it.

---

*Sources: every link above was taken from the research files in `docs/research/raw/` and was read, or attempted, on 2026-12-24. No integration described here has been run against a live service.*
