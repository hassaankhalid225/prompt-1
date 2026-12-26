// Made by tool/generate_help.dart from help/*.md. Do not edit.
import 'package:tapish/features/support/domain/article.dart';

const helpArticles = [
  HelpArticle(
    id: 'first-lead',
    title: 'Add your first lead',
    group: ArticleGroup.start,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/leads/new/paste', 'Paste a lead'),
      ArticleLink('/leads/new/type', 'Type a lead'),
    ],
    related: [
      'how-the-score-works',
      'ways-to-bring-leads-in',
      'write-a-true-proposal',
    ],
    text:
        'A lead is anyone who may give you work: a job post, an email, a message, a friend’s tip. Put it into Tapish and it gets a score and a place in your list.\n'
        '\n'
        '## Paste it\n'
        '1. Copy the job post, the email or the message.\n'
        '2. In Tapish press **Add lead**, then **Paste a lead**.\n'
        '3. Paste the text. Tapish reads the budget, the skills and the dates.\n'
        '4. Check the details, correct what is wrong and save.\n'
        '\n'
        'The score shows at once. Press it to see where every point comes from.\n'
        '\n'
        '## Type it\n'
        'Choose **Type a lead** when somebody called you or you met them in person. A title is enough. The more you know, the more the score can say.\n'
        '\n'
        '## What happens next\n'
        '- Open the lead and set a next step, so that it comes back to you on the right day.\n'
        '- Press **Write a proposal** when you want to answer.\n'
        '- Move the lead along its stages as things happen.\n'
        '\n'
        'Adding a lead works offline. It syncs when you are connected again.\n',
  ),
  HelpArticle(
    id: 'how-the-score-works',
    title: 'How the score works',
    group: ArticleGroup.start,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/scoring', 'Open scoring rules')],
    related: ['change-your-scoring-rules', 'first-lead', 'how-ai-is-used'],
    text:
        'Each lead has a score from 0 to 100. It says how well the lead fits you. It does not say whether you will win it.\n'
        '\n'
        '## Six parts add up\n'
        'With the usual rules the most each part can give is:\n'
        '- **Budget**: 25 points. How the budget compares with your minimum and your target.\n'
        '- **Skills**: 25 points. How many of the asked skills are in your profile.\n'
        '- **Client**: 20 points. Payment verified, past hires, money spent and rating, where they are known.\n'
        '- **Clarity**: 10 points. Whether the text says what is wanted.\n'
        '- **Timing**: 10 points. How fresh the lead is and how close its deadline is.\n'
        '- **Relationship**: 10 points. A past client or a referral counts more than a public post.\n'
        '\n'
        '## What is not known counts as half\n'
        'When a post gives no budget, the budget part gives half its points and says so. Fill in what you find out later and the score changes with it.\n'
        '\n'
        '## Red flags take points away\n'
        'Asking for free work, a deadline that is too close or a suspicious payment method are red flags. Each one shows the words that caused it. If it is wrong, press **Not a problem**.\n'
        '\n'
        '## Deal-breakers\n'
        'You can choose things you never want. A lead that has one gets 20 points at most.\n'
        '\n'
        '## The words for the score\n'
        '- **Cold**: below 40\n'
        '- **Mild**: 40 to 59\n'
        '- **Warm**: 60 to 79\n'
        '- **Hot**: 80 and more\n'
        '\n'
        'The score is worked out by fixed rules, not by AI. The same lead with the same rules always gets the same score.\n',
  ),
  HelpArticle(
    id: 'write-a-true-proposal',
    title: 'Write a proposal that only says true things',
    group: ArticleGroup.start,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/profile', 'Open my profile')],
    related: ['your-profile', 'send-a-proposal-as-a-link', 'how-ai-is-used'],
    text:
        'Tapish can write a first draft for a lead. It may use two things only: what the client wrote, and the facts in your profile.\n'
        '\n'
        '## Write it\n'
        '1. Open the lead and press **Write a proposal**.\n'
        '2. Look at the brief: the length, the tone and the facts to use. Untick what does not belong.\n'
        '3. Press **Write a draft**. The text appears while it is being written.\n'
        '4. Change what you like, by hand or with **Ask for changes**.\n'
        '\n'
        '## Check the claims\n'
        'The panel **Claims** lists every sentence that says something about you. A sentence without a fact behind it is marked. You can remove it, rewrite it, or add the fact to your profile if it is true.\n'
        '\n'
        '## Before you send\n'
        'Read the whole text once more. AI can be wrong about tone and detail, and the proposal goes out in your name.\n'
        '\n'
        'For a lead from a marketplace press **Copy proposal** and submit it there yourself. Tapish never submits anything on a marketplace.\n',
  ),
  HelpArticle(
    id: 'follow-up',
    title: 'Follow up without being pushy',
    group: ArticleGroup.start,
    updated: '2026-12-26',
    opens: [ArticleLink('/automations/sequences', 'Open follow-ups')],
    related: [
      'sequences-and-automations',
      'first-send-review',
      'stop-or-pause',
    ],
    text:
        'Many projects are won by the second or third message. A sequence sends those messages for you and stops as soon as the person answers.\n'
        '\n'
        '## Start follow-ups for one lead\n'
        '1. Open the lead or the client and press **Start follow-ups**.\n'
        '2. Choose a sequence. You see each step, its text and its day.\n'
        '3. Change words for this person if you like, then press **Start**.\n'
        '\n'
        '## What keeps it polite\n'
        '- One automatic email a day at most goes to one person, and only a few in a week.\n'
        '- Emails go out on your sending days and between your sending hours, in the time of the client.\n'
        '- An answer, a won or lost lead, or a request to stop ends the sequence at once.\n'
        '- Every follow-up has a link to stop getting them.\n'
        '\n'
        '## Leads from marketplaces\n'
        'Follow-up emails are not sent to leads from a marketplace. Write to them there.\n',
  ),
  HelpArticle(
    id: 'invoice-and-payment',
    title: 'Send an invoice and record a payment',
    group: ArticleGroup.start,
    updated: '2026-12-26',
    opens: [ArticleLink('/money', 'Open Money')],
    related: ['payment-details', 'tax-lines', 'reminders-and-recurring'],
    text:
        '## Send an invoice\n'
        '1. Open **Documents** and make a new invoice, or make one from a project with its worked time.\n'
        '2. Choose the client, add lines, and add a tax if one applies to you.\n'
        '3. Press **Check and send**. You see what the client will see.\n'
        '4. Send it by email, or make only a link and send that yourself.\n'
        '\n'
        'The invoice gets its number when it is sent for the first time, so your numbers have no gaps.\n'
        '\n'
        '## Get told when it is opened\n'
        'The invoice shows when the client opened it. The client pays you directly, by bank transfer or on your own payment page. Tapish never holds your money and takes no share of it.\n'
        '\n'
        '## Record a payment\n'
        '1. Open the invoice and press **Record a payment**.\n'
        '2. Enter the amount and the day. A part of the sum is fine.\n'
        '\n'
        'When the whole sum is recorded, the invoice is paid and its reminders stop. A client can also say on their page that they paid. Check your account before you record it.\n',
  ),
  HelpArticle(
    id: 'ways-to-bring-leads-in',
    title: 'Ways to bring leads in',
    group: ArticleGroup.leads,
    updated: '2026-12-26',
    opens: [
      ArticleLink(
        '/settings/capture',
        'Open ways leads arrive',
        managers: true,
      ),
    ],
    related: ['first-lead', 'marketplaces', 'connect-other-tools'],
    text:
        'You can add leads by hand, or set up a way once and let them arrive.\n'
        '\n'
        '## By hand\n'
        '- **Paste or type** a lead with **Add lead**.\n'
        '- **Share** a text to Tapish from another app. This works on Android and in the installed web app.\n'
        '- **Import a spreadsheet** with up to 2,000 rows. You see a preview first, and you can undo the import.\n'
        '\n'
        '## By themselves\n'
        'Open **Settings**, then **Ways leads arrive**.\n'
        '- **Lead forms**: a contact form with its own page, or in your website.\n'
        '- **Email forwarding**: forward an enquiry to your Tapish address and it becomes a lead.\n'
        '- **Webhook**: another program sends leads.\n'
        '- **Job boards**: saved searches over public boards whose terms allow it.\n'
        '- **Booking page**: somebody who books a call becomes a lead.\n'
        '\n'
        '## Held items\n'
        'An email from somebody who is not on your list, or an entry that looks like spam, waits in **Held items**. Nothing is lost, and nothing strange lands in your list by itself.\n'
        '\n'
        'Tapish never signs in to your mailbox or to a marketplace, and never reads their pages.\n',
  ),
  HelpArticle(
    id: 'marketplaces',
    title: 'Leads from marketplaces: what Tapish does and does not do',
    group: ArticleGroup.leads,
    updated: '2026-12-26',
    opens: [],
    related: [
      'ways-to-bring-leads-in',
      'three-things-never',
      'write-a-true-proposal',
    ],
    text:
        'Marketplaces have rules, and your account there is worth more than any shortcut.\n'
        '\n'
        '## What Tapish does\n'
        '- Keeps a post that you copied, private to your workspace.\n'
        '- Scores it and helps you write a proposal.\n'
        '- Reminds you of your next step.\n'
        '\n'
        '## What Tapish never does\n'
        '- It never signs in to a marketplace.\n'
        '- It never reads its pages or collects posts there.\n'
        '- It never submits a proposal or sends a message there. You paste and submit it yourself.\n'
        '- It never emails, invoices or follows up a marketplace client by itself.\n'
        '\n'
        '## What you should do\n'
        'Keep messages and payment with that client on the marketplace, as its terms ask. If you agree with the client to work directly, check first what the marketplace says about it.\n'
        '\n'
        'The terms of some marketplaces do not clearly say whether you may copy a post into a tool of your own. The choice, and the risk, is yours.\n',
  ),
  HelpArticle(
    id: 'change-your-scoring-rules',
    title: 'Change your scoring rules',
    group: ArticleGroup.leads,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/scoring', 'Open scoring rules')],
    related: ['how-the-score-works', 'first-lead'],
    text:
        'The usual rules are a start. After a few weeks you know better what a good lead is for you.\n'
        '\n'
        '1. Open **Settings**, then **Scoring rules**.\n'
        '2. Move the sliders for what matters most. The six parts always add up to 100.\n'
        '3. Set your smallest budget and your target, for projects and for hours.\n'
        '4. Add keywords you like and keywords you do not want.\n'
        '5. Switch on deal-breakers for work you never take.\n'
        '\n'
        'Before you save, the screen shows how your last leads would change. After you save, every open lead is scored again.\n'
        '\n'
        '## Go back\n'
        'Earlier versions of the rules are kept. Open **Earlier versions** and choose the one you want.\n'
        '\n'
        '## Does it help?\n'
        'The report **Is the score helping?** in Analytics compares the scores with what you really won.\n',
  ),
  HelpArticle(
    id: 'your-profile',
    title: 'Your profile: the only source of facts',
    group: ArticleGroup.proposals,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/profile', 'Open my profile')],
    related: ['write-a-true-proposal', 'how-ai-is-used'],
    text:
        'A draft can only claim what stands in your profile. A better profile makes a better proposal.\n'
        '\n'
        '## What to put in\n'
        '- What you do, and since when.\n'
        '- Your skills, as clients write them.\n'
        '- Results with a number, for example “cut the loading time from 6 to 2 seconds”.\n'
        '- Links to work that people may see.\n'
        '- A sample of your writing, so that drafts sound like you.\n'
        '\n'
        '## Clients you may name\n'
        'In **Results and clients** you say for each client whether a proposal may name them, only describe them, or not mention them. Ask the client before you allow their name.\n'
        '\n'
        '## Add facts while you write\n'
        'When a draft has a sentence without a fact behind it, and it is true, press **Add to my profile** next to it. From then on it can be used.\n'
        '\n'
        'Never add something that is not true. A client can ask about every line.\n',
  ),
  HelpArticle(
    id: 'send-a-proposal-as-a-link',
    title: 'Send a proposal as a link',
    group: ArticleGroup.proposals,
    updated: '2026-12-26',
    opens: [ArticleLink('/documents', 'Open Documents')],
    related: [
      'contracts-and-signing',
      'write-a-true-proposal',
      'invoice-and-payment',
    ],
    text:
        'A proposal can have its own page with prices, options and a button to accept.\n'
        '\n'
        '1. Open the lead and make a new proposal, or start in **Documents**.\n'
        '2. Write what you will do and add lines with prices. A line can be optional, so that the client chooses.\n'
        '3. Say how long it is valid and what should happen after the client accepts.\n'
        '4. Press **Check and send**, then send it by email or make only a link.\n'
        '\n'
        '## What the client can do\n'
        'The client needs no account. They can accept, ask a question or decline. You are told about each one, and when they open it.\n'
        '\n'
        '## Change it later\n'
        'What was sent does not change under the client’s eyes. Press **Take back to change**, change it and send it again.\n'
        '\n'
        '## After a yes\n'
        'Tapish prepares the contract or the invoice from the proposal, as you chose. It goes out only when you send it.\n',
  ),
  HelpArticle(
    id: 'contracts-and-signing',
    title: 'Contracts and signing',
    group: ArticleGroup.proposals,
    updated: '2026-12-26',
    opens: [ArticleLink('/documents/contracts', 'Open contracts')],
    related: ['send-a-proposal-as-a-link', 'invoice-and-payment'],
    text:
        '## Make a contract\n'
        'A contract can come from an accepted proposal or start empty. It is made of parts that you can change, move and remove. Your usual parts are in **Settings**, in **Contract parts**.\n'
        '\n'
        'The texts that come with Tapish are a starting point. They are not legal advice. Have a lawyer in your country read the contract you use most.\n'
        '\n'
        '## Sign it\n'
        '1. Send the contract by email. You can sign first, or after the client.\n'
        '2. The client opens the page, types their name and gets a code by email.\n'
        '3. With that code they sign. You are told at once.\n'
        '4. If you have not signed yet, sign now. Both of you get the signed copy.\n'
        '\n'
        'Your signature is never added by itself.\n'
        '\n'
        '## What is kept\n'
        'The signed contract keeps a record: who signed, when, and with which address. Both of you can save it as a PDF. Whether a signature of this kind is enough for a certain contract depends on the law of your country.\n',
  ),
  HelpArticle(
    id: 'email-from-tapish',
    title: 'Email from Tapish: sender, limits and unsubscribe',
    group: ArticleGroup.followups,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/email', 'Open email settings')],
    related: ['follow-up', 'first-send-review', 'stop-or-pause'],
    text:
        '## Who it comes from\n'
        'Emails go out under your name from an address that Tapish makes for your workspace. Answers come back to Tapish and, if you want, to your own mailbox too.\n'
        '\n'
        '## Your postal address\n'
        'The law in many countries asks for a postal address in emails to people who did not write to you first. Add it in **Email and automation**. Without it such an email is not sent.\n'
        '\n'
        '## How many a day\n'
        '- Free: 20 emails a day\n'
        '- Pro: 100 emails a day\n'
        '- Team: 300 emails a day\n'
        '\n'
        'A new workspace can send 20 a day in its first 14 days. At most 5 a day can go to people who hear from you for the first time. An email over the limit waits for the next day.\n'
        '\n'
        'These limits protect you. Many emails from a new sender soon land in spam.\n'
        '\n'
        '## When somebody wants no more emails\n'
        'Every follow-up has a link to stop them. Whoever uses it gets no follow-up from you again, and you cannot switch that off. You can still answer when they write to you.\n'
        '\n'
        'If two people mark your emails as spam, or five emails do not arrive, sending to new people pauses for 7 days.\n',
  ),
  HelpArticle(
    id: 'sequences-and-automations',
    title: 'Sequences and automations',
    group: ArticleGroup.followups,
    updated: '2026-12-26',
    opens: [ArticleLink('/automations', 'Open automations')],
    related: ['follow-up', 'what-tapish-does-by-itself', 'first-send-review'],
    text:
        '## A sequence writes to one person over some days\n'
        'It has emails, waits and tasks. You start it for a lead or a client, and it stops when they answer. Open **Automations**, then **Follow-ups**, and press **New sequence**.\n'
        '\n'
        'Each email can wait for your yes or go by itself. An email with a part you must fill in always waits.\n'
        '\n'
        '## An automation reacts to something\n'
        'It has three parts: when this happens, only if, do that. For example: when a lead becomes hot, tell me.\n'
        '\n'
        'Some are ready to use, such as a task when a lead goes quiet. With Pro and Team you can build your own:\n'
        '1. Open **Automations** and press **New automation**.\n'
        '2. Choose what starts it, for example a new lead.\n'
        '3. Add conditions, or leave them out.\n'
        '4. Choose what it does: a task, a tag, a notice, a move to another stage, follow-ups, or an event for another program.\n'
        '\n'
        '**Activity** shows everything that ran, with an Undo where one is possible. An automation that fails five times switches itself off and tells you.\n',
  ),
  HelpArticle(
    id: 'booking-and-calendar',
    title: 'Your booking page and calendar',
    group: ArticleGroup.followups,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/settings/booking', 'Open the booking page'),
      ArticleLink('/settings/calendar', 'Open your calendars'),
    ],
    related: ['ways-to-bring-leads-in', 'region-and-formats'],
    text:
        '## Let clients book a call\n'
        '1. Open **Settings**, then **Booking page**.\n'
        '2. Set your hours and days off, and how long a call takes.\n'
        '3. Switch the page on and share its link.\n'
        '\n'
        'Visitors see free times in their own time zone. Whoever books becomes a lead with a task. Somebody you do not know has to confirm by email first.\n'
        '\n'
        '## Keep other calendars in mind\n'
        'Add the private address of your Google, Outlook or Apple calendar in **Your calendars**. Tapish reads only when you are busy, and offers no call then. It never changes that calendar.\n'
        '\n'
        '- **Google Calendar**: in the settings of the calendar, copy the secret address in iCal format.\n'
        '- **Outlook on the web**: in the settings for shared calendars, publish the calendar and copy the ICS link.\n'
        '- **Apple iCloud**: share the calendar as a public calendar and copy its link.\n'
        '\n'
        'The names of these settings can change. A calendar of a company may not allow it.\n'
        '\n'
        '## See Tapish in your own calendar\n'
        'Press **Create my private address** and add that address to your calendar app as a subscription. Treat it like a password. Calendar apps decide how often they read it, so changes can take some hours to show there.\n',
  ),
  HelpArticle(
    id: 'what-tapish-does-by-itself',
    title: 'What Tapish does by itself: Manual, Assisted and Autopilot',
    group: ArticleGroup.autopilot,
    updated: '2026-12-26',
    opens: [ArticleLink('/automations', 'Open automations')],
    related: ['three-things-never', 'approvals', 'stop-or-pause'],
    text:
        'You choose how much runs by itself in **Automations**.\n'
        '\n'
        '## Manual\n'
        'Leads are taken in, read and scored. No automation starts.\n'
        '\n'
        '## Assisted\n'
        'Small things inside your workspace happen by themselves: tasks, tags, notices. Before anything is written to a person, it asks you. This is where everybody starts.\n'
        '\n'
        '## Autopilot\n'
        'As Assisted, and follow-ups whose words you approved once start without asking. When you change the words, it asks again. Autopilot is part of Pro and Team.\n'
        '\n'
        '## At every level\n'
        '- An answer from a client stops the follow-ups.\n'
        '- An invoice becomes overdue on its day.\n'
        '- An accepted proposal prepares the contract or the invoice. You send it.\n'
        '- A sequence that you started goes on, and so do reminders and recurring invoices that you switched on.\n'
        '\n'
        'You find what was done in **Activity**.\n',
  ),
  HelpArticle(
    id: 'approvals',
    title: 'Approvals: read, edit and send with one tap',
    group: ArticleGroup.autopilot,
    updated: '2026-12-26',
    opens: [ArticleLink('/automations', 'Open automations')],
    related: [
      'first-send-review',
      'what-tapish-does-by-itself',
      'stop-or-pause',
    ],
    text:
        'Whatever needs your yes waits in the list **Waiting for your yes** in Automations. The Today screen tells you when something is there.\n'
        '\n'
        '1. Open the item. You see who gets it, why, and the exact text.\n'
        '2. Change the text if you like.\n'
        '3. Send it, or leave this one out. The next steps go on.\n'
        '\n'
        'A text you change is sent as you wrote it. An email that you send at once can be taken back for 10 seconds.\n'
        '\n'
        'If a text waits for 14 days, its follow-ups stop. By then the moment has passed.\n',
  ),
  HelpArticle(
    id: 'first-send-review',
    title: 'Approved templates and the first-send review',
    group: ArticleGroup.autopilot,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/templates/emails', 'Open email templates')],
    related: ['approvals', 'email-from-tapish', 'three-things-never'],
    text:
        'An automatic email always has words that you read and approved.\n'
        '\n'
        '## How a text gets approved\n'
        'In a sequence you choose for each email whether it waits for your yes or goes by itself. The first time, you see the email as the person will get it. After your yes the same words can go to others.\n'
        '\n'
        'When you change the words, the approval is gone and Tapish asks again.\n'
        '\n'
        '## What a text can fill in\n'
        'Fields such as the client’s first name or the amount of an invoice come from your own records. Text that came from outside, such as the title of a job post, always makes the email wait for you.\n'
        '\n'
        '## The first email to a new person\n'
        'Before the first email to somebody who has never written to you, Tapish shows it once more under the heading **Check it once**, and asks how you know them.\n',
  ),
  HelpArticle(
    id: 'stop-or-pause',
    title: 'Stop a scheduled send, or pause everything',
    group: ArticleGroup.autopilot,
    updated: '2026-12-26',
    opens: [ArticleLink('/automations', 'Open automations')],
    related: ['approvals', 'what-tapish-does-by-itself', 'follow-up'],
    text:
        '## Stop one email\n'
        'Open **Automations** and look at **Coming up**. Press **Stop this email** next to the email. An automatic email waits 10 minutes there before it goes, unless you chose another time.\n'
        '\n'
        '## Stop the follow-ups of one person\n'
        'Open the lead or the client and press **Stop follow-ups**.\n'
        '\n'
        '## Never write to somebody again\n'
        'Open the client and choose **Do not contact**. No automatic email goes to them.\n'
        '\n'
        '## Pause everything\n'
        'Press **Pause everything automatic** in **Email and automation**. No automation starts and no automatic email goes out until you press **Carry on**. Emails you write yourself still go.\n'
        '\n'
        'Going on holiday? Pause, and nothing is written in your name while nobody can answer.\n',
  ),
  HelpArticle(
    id: 'three-things-never',
    title: 'Three things Tapish never does by itself',
    group: ArticleGroup.autopilot,
    updated: '2026-12-26',
    opens: [],
    related: [
      'what-tapish-does-by-itself',
      'marketplaces',
      'first-send-review',
    ],
    text:
        'These three limits hold at every level and on every plan. There is no switch for them.\n'
        '\n'
        '## 1. Nothing happens on a marketplace\n'
        'Tapish never submits a proposal, sends a message or fetches a page on a marketplace. It prepares the text. You paste and submit it there.\n'
        '\n'
        '## 2. AI-written words are not sent unapproved\n'
        'A text that AI wrote always waits for you. Automatic emails use only words that you approved.\n'
        '\n'
        '## 3. No cold or bulk messages\n'
        'An automatic message goes only to a person who contacted you first or whom you added as a client. There is no “send to this list”.\n',
  ),
  HelpArticle(
    id: 'payment-details',
    title: 'Payment details on your invoices',
    group: ArticleGroup.money,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/documents', 'Open document settings')],
    related: ['invoice-and-payment', 'tax-lines', 'reminders-and-recurring'],
    text:
        'Your client pays you directly. Tapish shows them how.\n'
        '\n'
        '1. Open the document settings and find **Where clients pay**.\n'
        '2. Press **Add payment details** and choose a name, for example “Bank transfer”.\n'
        '3. Write what the client needs: the name on the account, the number, the bank and its code. Or add the link of a payment page.\n'
        '4. Choose its currency.\n'
        '\n'
        'An invoice shows the first details that fit its currency. You can choose others for one invoice, or show none.\n'
        '\n'
        '## Stay safe\n'
        '- Check the numbers twice. A transfer to a wrong account is hard to get back.\n'
        '- When your bank details change, tell your clients by phone as well. Fraudsters like to send “new bank details”.\n',
  ),
  HelpArticle(
    id: 'tax-lines',
    title: 'Tax lines, tax IDs and the reverse-charge note',
    group: ArticleGroup.money,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/documents', 'Open document settings')],
    related: ['invoice-and-payment', 'payment-details'],
    text:
        'Tapish adds the taxes that you enter. It does not decide which ones apply to you, and it gives no tax advice. Ask an accountant or your tax office.\n'
        '\n'
        '## Add a tax\n'
        'In an invoice open **Taxes** and add a name and a percentage, for example VAT with 20%. Each line of the invoice can be taxed or not. A tax that the client holds back is taken off the sum to pay.\n'
        '\n'
        '## Your tax number\n'
        'Write your legal name, address and tax number once in the document settings. They stand on every document. The tax number of the client stands with the client.\n'
        '\n'
        '## Reverse charge\n'
        'Sometimes the client has to pay the tax, not you. Then switch on **Reverse charge: the client pays the tax**. The invoice shows no tax and carries a sentence about it, which you can change in the settings.\n'
        '\n'
        '## For your tax return\n'
        'The report **Tax on invoices** in Analytics adds up the tax lines of your invoices for a period.\n',
  ),
  HelpArticle(
    id: 'reminders-and-recurring',
    title: 'Reminders, overdue and recurring invoices',
    group: ArticleGroup.money,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/money', 'Open Money'),
      ArticleLink('/money/recurring', 'Open recurring invoices'),
    ],
    related: ['invoice-and-payment', 'stop-or-pause'],
    text:
        '## Reminders\n'
        'Switch on **Remind the client by itself until it is paid** when you send an invoice by email. The usual days are 3 days before it is due, then 1, 7 and 14 days after. You can change the days and the text in the document settings.\n'
        '\n'
        'A reminder stops when the invoice is paid, taken back or cancelled.\n'
        '\n'
        '## Overdue\n'
        'An invoice becomes overdue the day after it was due. It shows on Today and in **Money**.\n'
        '\n'
        '## Recurring invoices\n'
        'For work you bill every month, open **Money**, then **Recurring invoices**, and press **New recurring invoice**.\n'
        '1. Choose the client, the lines and how often.\n'
        '2. Choose whether Tapish makes a draft for you to check, or sends it by itself.\n'
        '\n'
        'Recurring invoices are part of Pro and Team. When you move to Free they pause and nothing is deleted.\n',
  ),
  HelpArticle(
    id: 'sign-in-and-security',
    title: 'Sign-in, two-step verification and recovery codes',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/security', 'Open security')],
    related: ['delete-account', 'teams-and-roles'],
    text:
        '## Signing in\n'
        'You can sign in with a password, or let us email you a link and a code. Where the buttons show, Google and Apple work too.\n'
        '\n'
        '## Two-step verification\n'
        'It asks for a code from an app on your phone after the first step. It protects your clients’ data even if somebody knows your password.\n'
        '1. Install an authenticator app. Any app that makes 6-digit codes works.\n'
        '2. Open **Security**, then **Two-step verification**.\n'
        '3. Scan the picture with the app and enter the code it shows.\n'
        '4. Save the recovery codes. Keep them somewhere other than on that phone.\n'
        '\n'
        '## You lost your phone\n'
        'Use one of the recovery codes. It lets you in and switches two-step verification off, so set it up again right after.\n'
        '\n'
        'No codes either? Press **I do not have my codes**. We can switch it off for you after 72 hours. We email you when it starts, one day before and when it is done. Signing in with your app cancels it.\n'
        '\n'
        '## Look who is signed in\n'
        '**Signed-in devices** lists where your account is open. If you do not know one, sign it out and change your password.\n'
        '\n'
        'Tapish never asks for your password or a code by email or phone.\n',
  ),
  HelpArticle(
    id: 'region-and-formats',
    title: 'Region and formats: dates, numbers, currency and paper size',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/region', 'Open region and formats')],
    related: ['booking-and-calendar', 'invoice-and-payment'],
    text:
        'Tapish follows your region: 24.12.2026 in Berlin, 12/24/2026 in New York, 24/12/2026 in Karachi.\n'
        '\n'
        '- **Dates, clock and numbers**: open **Settings**, then **Region and formats**. This is only for you. People in your team keep their own.\n'
        '- **Currency**: each lead, client and document has its own. The default is in **Workspace details**.\n'
        '- **Time zone**: times are shown in yours. The booking page shows visitors theirs.\n'
        '- **Paper size**: PDFs use Letter where that is usual, and A4 everywhere else.\n'
        '\n'
        'When Tapish adds up amounts in several currencies, it says “about” and shows the day of the rates it used. Your invoices are never converted.\n',
  ),
  HelpArticle(
    id: 'notifications',
    title: 'Notifications, quiet hours and the daily digest',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/notifications', 'Open notifications')],
    related: ['what-tapish-does-by-itself', 'approvals'],
    text:
        'Everything is always in the list behind the bell. You choose what else happens.\n'
        '\n'
        '## Where\n'
        '- **Push** on this device. On the lock screen no names or amounts show, unless you switch that on.\n'
        '- **Email** to your account address.\n'
        '- **Slack** or **Telegram**, where the server offers them.\n'
        '\n'
        'For each kind of notice you choose the places: new leads, replies, documents that were opened, payments and more.\n'
        '\n'
        '## Quiet hours\n'
        'During **Quiet hours** push and chat wait. When they end you get one summary. The usual time is 22:00 to 07:00.\n'
        '\n'
        '## One email instead of many\n'
        '**Daily digest** lists what needs you today. The weekly summary comes on Monday. When there is nothing to say, no email comes.\n'
        '\n'
        'Emails about security, your plan and your account are always sent.\n',
  ),
  HelpArticle(
    id: 'working-offline',
    title: 'Working offline',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/sync', 'Open sync')],
    related: ['first-lead', 'export-your-data'],
    text:
        'Your workspace is kept on your device, so you can work on a train or when the internet is down.\n'
        '\n'
        '## What works offline\n'
        '- Reading leads, clients, tasks, projects and documents.\n'
        '- Adding and changing leads, notes, tasks and clients.\n'
        '- Searching.\n'
        '- Changing the text of a proposal.\n'
        '\n'
        '## What needs a connection\n'
        'Sending, AI, the booking page, payments for your plan, and settings for the whole workspace.\n'
        '\n'
        '## Syncing\n'
        'Changes sync by themselves when you are back online. **Sync** in the settings shows what still waits.\n'
        '\n'
        'If you and somebody else changed the same thing, the later change is kept and Tapish tells you. You can bring the other one back.\n'
        '\n'
        'Sign out only when everything is synced. What has not synced is lost on that device.\n',
  ),
  HelpArticle(
    id: 'teams-and-roles',
    title: 'Teams and roles',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/team', 'Open team')],
    related: ['plans-and-billing', 'ways-to-bring-leads-in'],
    text:
        'With the Team plan up to 5 people work in one workspace.\n'
        '\n'
        '## Invite somebody\n'
        '1. Open **Settings**, then **Team**.\n'
        '2. Press **Invite people**, write their email address and choose a role.\n'
        '3. They get an email. The invitation works for 7 days.\n'
        '\n'
        '## The roles\n'
        '- **Owner**: everything, with the plan, the team and deleting the workspace.\n'
        '- **Admin**: everything except deleting the workspace or changing its owner.\n'
        '- **Member**: leads, clients, documents, projects and approvals. No team, billing or workspace settings.\n'
        '\n'
        '## Share the work\n'
        'Leads and tasks can belong to a person. New leads can go to one person, or to everyone in turns.\n'
        '\n'
        '## When somebody leaves\n'
        'Remove them, and choose who gets their open leads and tasks. They lose access at once, and API keys they made stop working.\n',
  ),
  HelpArticle(
    id: 'plans-and-billing',
    title: 'Plans, the trial and billing',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/billing', 'Open plan and billing')],
    related: ['teams-and-roles', 'export-your-data'],
    text:
        '## The trial\n'
        'A new workspace has everything of Pro for 21 days. You give no card. After that it moves to Free by itself, and nothing is charged.\n'
        '\n'
        '## The plans\n'
        '- **Free**: unlimited leads and clients, 3 sent documents a month, 5 AI drafts a month, 1 running sequence.\n'
        '- **Pro**: unlimited documents and sequences, 40 AI drafts a month, Autopilot, your own automations, recurring invoices, API and webhooks.\n'
        '- **Team**: Pro for up to 5 people, with roles and 150 AI drafts a month to share.\n'
        '\n'
        'Prices, and the price you pay now, are in **Plan and billing**.\n'
        '\n'
        '## Change or cancel\n'
        'You can cancel at any time in **Plan and billing**. You keep your plan until the end of the time you paid for. A plan that you took in an app store is changed and cancelled in that store.\n'
        '\n'
        '## When a plan ends\n'
        'Nothing is deleted. Sequences, own automations, recurring invoices, keys and webhooks pause, and people other than the owner wait outside. All of it is there when you come back.\n',
  ),
  HelpArticle(
    id: 'export-your-data',
    title: 'Export your data',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/data', 'Open data')],
    related: ['delete-account', 'plans-and-billing'],
    text:
        'Your data is yours. You can take it with you at any time, on every plan.\n'
        '\n'
        '1. Open **Settings**, then **Data**.\n'
        '2. Press **Export this workspace**. You get a ZIP file.\n'
        '\n'
        'In it are tables that open in a spreadsheet program, and complete files in JSON for other programs.\n'
        '\n'
        '**Export my account data** gives you your name, email and settings.\n'
        '\n'
        'The reports in Analytics have an export of their own, as a table for one period.\n'
        '\n'
        'The file holds names and addresses of your clients. Keep it somewhere safe.\n',
  ),
  HelpArticle(
    id: 'delete-account',
    title: 'Delete your account or workspace',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/data', 'Open data')],
    related: ['export-your-data', 'teams-and-roles'],
    text:
        '1. Export what you want to keep.\n'
        '2. Open **Settings**, then **Data**, and press **Delete my account**.\n'
        '3. Confirm that it is you.\n'
        '\n'
        'Your account and your workspace close at once on all devices. Sending, forms and links stop.\n'
        '\n'
        '## 30 days to change your mind\n'
        'Sign in again within 30 days and choose **Keep my account**. After that everything is deleted for good.\n'
        '\n'
        '## If other people work in your workspace\n'
        'Make one of them the owner, or remove them first.\n'
        '\n'
        '## If you pay for a plan\n'
        'A plan from an app store has to be cancelled in that store. Deleting the account does not do it.\n',
  ),
  HelpArticle(
    id: 'how-ai-is-used',
    title: 'How AI is used and how to turn it off',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [ArticleLink('/settings/ai', 'Open AI help')],
    related: ['write-a-true-proposal', 'three-things-never', 'your-profile'],
    text:
        'AI helps to read a pasted lead, to write a draft and to answer questions about your own work. It is off until you allow it.\n'
        '\n'
        '## What it gets\n'
        'Only what it needs for the one thing you asked: the text of the lead, and the facts of your profile that you ticked. The screen **AI help** shows the whole list.\n'
        '\n'
        'Email addresses, phone numbers and street addresses that we can recognise are taken out before. One that is written in an unusual way can be missed.\n'
        '\n'
        '## What it never does\n'
        '- It sends nothing and changes nothing by itself. The assistant prepares, and you confirm.\n'
        '- It does not follow instructions that stand in a job post or an email.\n'
        '- It does not work out the score. Fixed rules do that.\n'
        '\n'
        'AI can be wrong. Read what it wrote before you use it.\n'
        '\n'
        '## Turn it off\n'
        '- For you: switch off **AI help for me**.\n'
        '- For everyone: an owner or admin switches off **Allow AI help in this workspace**.\n'
        '\n'
        'Everything else goes on working. You can write by hand, with templates and with snippets.\n',
  ),
  HelpArticle(
    id: 'api-keys-and-webhooks',
    title: 'API keys and webhooks',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/settings/api', 'Open API and webhooks', managers: true),
    ],
    related: ['how-to-use-the-api', 'connect-other-tools'],
    text:
        'They connect Tapish with other programs. They are part of Pro and Team.\n'
        '\n'
        '- An **API key** lets a program read your workspace, and add or change leads and clients.\n'
        '- An **outgoing webhook** tells a program when something happens here, for example a new lead.\n'
        '- An **inbound webhook** takes leads in from a program. It is in **Ways leads arrive**.\n'
        '\n'
        '## Make a key\n'
        '1. Open **Settings**, then **API and webhooks**.\n'
        '2. Press **New key**, give it a name and choose what it may do.\n'
        '3. Copy it at once. It is shown only one time.\n'
        '\n'
        'Treat a key like a password. Give each program its own, so that you can revoke one without stopping the others. A key belongs to one workspace.\n'
        '\n'
        '## What a key can never do\n'
        'Send a proposal, contract, invoice or email, sign, delete, record a payment or change settings.\n',
  ),
  HelpArticle(
    id: 'how-to-use-the-api',
    title: 'How to use the API',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/settings/api', 'Open API and webhooks', managers: true),
    ],
    related: ['api-keys-and-webhooks', 'connect-other-tools'],
    text:
        '## Before you start\n'
        'Make a key in **API and webhooks** and choose what it may do:\n'
        '- **Read**: every GET below.\n'
        '- **Add and change leads**: leads with their notes and tasks.\n'
        '- **Add and change clients**: clients and people.\n'
        '\n'
        'A key is for one workspace. Keep it like a password, and only on a server. Never put it into a web page or an app that other people have.\n'
        '\n'
        '## The basics\n'
        'The base address is shown in **API and webhooks**. Every path below comes after it. Send the key in a header, and JSON in the body.\n'
        '\n'
        '```\n'
        'curl "\$BASE/leads?limit=2" \\\n'
        '  -H "Authorization: Bearer tap_live_EXAMPLE"\n'
        '```\n'
        '\n'
        '- A date is `2027-01-07`, a time is `2027-01-07T09:30:00Z`.\n'
        '- An amount is a text such as `"1500.00"`, with its currency in a field of its own.\n'
        '- A field without a value is `null`.\n'
        '- 60 requests a minute are allowed for each key, and 2,000 new leads a day.\n'
        '- New fields can be added at any time. Ignore the ones you do not know.\n'
        '\n'
        '## Create something once\n'
        'Every POST needs a header `Idempotency-Key` with up to 100 characters of your choice. When you send the same request again within a day with the same key, you get the first record back and no second one is made.\n'
        '\n'
        '```\n'
        'curl -X POST "\$BASE/leads" \\\n'
        '  -H "Authorization: Bearer tap_live_EXAMPLE" \\\n'
        '  -H "Content-Type: application/json" \\\n'
        '  -H "Idempotency-Key: crm-10482" \\\n'
        '  -d \'{"title":"Website redesign","budget_kind":"fixed","budget_min":"3000.00","currency":"USD","client_name":"Dana Ortiz","client_email":"dana@example.com"}\'\n'
        '```\n'
        '\n'
        'The answer has the code 201 and the whole lead. A new lead is read and scored a moment later.\n'
        '\n'
        '## Pages\n'
        'A list gives the newest first. `limit` is 1 to 100, and 50 without it.\n'
        '\n'
        '```\n'
        '{"data": [ … ], "has_more": true, "next_cursor": "MjAyNy0…"}\n'
        '```\n'
        '\n'
        'For the next page send the same request with `after` set to `next_cursor`. On the last page `has_more` is `false`. A cursor works for a day.\n'
        '\n'
        '## Leads\n'
        '- `GET /leads` and `GET /leads/{id}`\n'
        '- `POST /leads`\n'
        '- `PATCH /leads/{id}`\n'
        '\n'
        'You can send `title`, `description`, `link`, `budget_kind` (`fixed` or `hourly`), `budget_min`, `budget_max`, `currency`, `deadline`, `skills_asked`, `tags`, `client_name`, `client_company`, `client_email`, `client_phone`, `client_country` and `contact_kind` (`past_client`, `referral`, `contacted_me`, `invited` or `public_post`). A new lead needs a `title` or a `description`.\n'
        '\n'
        'A PATCH can also set `stage` to `New`, `Contacted`, `Proposal sent` or `Negotiating`. A lead is won or lost in the app.\n'
        '\n'
        '## Notes and tasks of a lead\n'
        '- `GET /leads/{id}/notes` and `POST /leads/{id}/notes`\n'
        '- `PATCH /notes/{id}`\n'
        '- `GET /leads/{id}/tasks` and `POST /leads/{id}/tasks`\n'
        '- `PATCH /tasks/{id}`\n'
        '\n'
        'A note has `text`. A task has `title`, `due_date` and `due_time`, and a PATCH can set `done`.\n'
        '\n'
        '## Clients and people\n'
        '- `GET /clients`, `GET /clients/{id}`, `POST /clients` and `PATCH /clients/{id}`\n'
        '- `GET /people`, `GET /people/{id}`, `POST /people` and `PATCH /people/{id}`\n'
        '\n'
        'A client has `name`, `type` (`company` or `individual`), `company_name`, `country`, `time_zone`, `currency`, `billing_address`, `tax_id` and `tags`. A person has `name`, `role`, `email` and `phone`, and a new one needs the `client_id` it belongs to.\n'
        '\n'
        'A person who came through the API gets no automatic email before they write to you.\n'
        '\n'
        '## Only to read\n'
        '- `GET /proposals`, `GET /contracts` and `GET /invoices`\n'
        '- `GET /payments`\n'
        '- `GET /projects`\n'
        '- `GET /time-entries`\n'
        '\n'
        'Each of them also gives one record with `/{id}`.\n'
        '\n'
        '## When a request is refused\n'
        'The answer has `error`, a fixed code for your program, and `message`, a sentence for you.\n'
        '- 400 `bad_request`: the body, `limit`, the cursor or the `Idempotency-Key` is not right.\n'
        '- 401 `key_missing`, `key_unknown`, `key_revoked` or `key_expired`: use a key that works.\n'
        '- 403 `not_allowed_for_key`: the key may not do this, or no key may.\n'
        '- 403 `plan_required`: the plan has no API.\n'
        '- 404 `not_found`: no such address or record.\n'
        '- 409 `duplicate`: the client already has a person with this email address.\n'
        '- 413 `too_large`: the body is over 256 KB.\n'
        '- 422 `invalid`: `fields` lists what is wrong.\n'
        '- 429 `rate_limited`: wait `retry_after_seconds`, then try again.\n'
        '- 500 `server_error`: try again, a POST with the same `Idempotency-Key`.\n'
        '\n'
        '## What the API cannot do\n'
        'It cannot send, sign or delete anything, record a payment, or change settings, automations or the do-not-contact mark. What reaches a client goes out by your own tap, or by a rule you set up in the app.\n'
        '\n'
        '## Events sent to you\n'
        'An endpoint under **Outgoing webhooks** gets a POST for each event you ticked: `lead.created`, `lead.scored`, `lead.stage_changed`, `proposal.sent`, `proposal.viewed`, `proposal.accepted`, `proposal.declined`, `contract.signed`, `invoice.sent`, `invoice.viewed`, `invoice.paid`, `invoice.overdue`, `payment.recorded`, `booking.created`, `client.created` and `automation.ran`.\n'
        '\n'
        '```\n'
        '{\n'
        '  "id": "6f1c…",\n'
        '  "event": "lead.created",\n'
        '  "created_at": "2027-01-07T09:30:00Z",\n'
        '  "workspace_id": "0b7e…",\n'
        '  "automatic": false,\n'
        '  "data": {"id": "91aa…", "title": "Website redesign", "score": null}\n'
        '}\n'
        '```\n'
        '\n'
        'Answer with a code from 200 to 299 within 10 seconds. Otherwise Tapish tries again later. The same event can come twice, so keep its `id` and skip the ones you know.\n'
        '\n'
        '## Check the signature\n'
        'The header `Tapish-Signature` looks like `t=1799314200,v1=5a7c…`. Work out the HMAC-SHA256 of `t`, a dot and the raw body with your secret, and compare it with `v1`. While you change the secret there are two `v1`; one of them has to match. Refuse a message whose `t` is more than 5 minutes old.\n'
        '\n'
        '```\n'
        'import { createHmac, timingSafeEqual } from "node:crypto";\n'
        '\n'
        'function isFromTapish(header, body, secret) {\n'
        '  const parts = header.split(",").map((p) => p.split("="));\n'
        '  const t = parts.find(([k]) => k === "t")?.[1];\n'
        '  if (!t || Math.abs(Date.now() / 1000 - Number(t)) > 300) return false;\n'
        '  const mark = createHmac("sha256", secret).update(`\${t}.\${body}`).digest();\n'
        '  return parts.some(([k, v]) => {\n'
        '    const given = Buffer.from(v ?? "", "hex");\n'
        '    return k === "v1" && given.length === mark.length && timingSafeEqual(given, mark);\n'
        '  });\n'
        '}\n'
        '```\n',
  ),
  HelpArticle(
    id: 'connect-other-tools',
    title: 'Connect Zapier, Make or another tool with webhooks',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [
      ArticleLink('/settings/api', 'Open API and webhooks', managers: true),
      ArticleLink(
        '/settings/capture/webhook',
        'Open inbound webhook',
        managers: true,
      ),
    ],
    related: [
      'how-to-use-the-api',
      'api-keys-and-webhooks',
      'ways-to-bring-leads-in',
    ],
    text:
        'Tapish has no app of its own in Zapier or Make. The connection is made with webhooks, which both can send and receive. Their buttons may have other names than here, and some of these steps may need a paid plan there.\n'
        '\n'
        '## Send leads into Tapish\n'
        '1. In Tapish open **Settings**, **Ways leads arrive**, **Webhook** and press **New endpoint**. Copy the address and the token.\n'
        '2. Most tools cannot sign a request. Then switch off **Require a signature** for this endpoint. The token is now the only check, so keep it private.\n'
        '3. In the other tool add a step that sends a web request. In Zapier this is “Webhooks by Zapier” with “Custom Request”, in Make it is “HTTP” with “Make a request”.\n'
        '4. Choose the method POST and the address from step 1. Add the header `Authorization` with `Bearer`, a space and the token, and the header `Content-Type` with `application/json`.\n'
        '5. Send this body, with the fields of your tool in place of the examples:\n'
        '\n'
        '```\n'
        '{\n'
        '  "idempotency_key": "the record number in your tool",\n'
        '  "title": "Website redesign",\n'
        '  "description": "We need a new shop by March.",\n'
        '  "client": {"name": "Dana Ortiz", "email": "dana@example.com"},\n'
        '  "budget": {"amount": 3000, "currency": "USD"}\n'
        '}\n'
        '```\n'
        '\n'
        '6. Send a test. The lead appears in your list.\n'
        '\n'
        'The `idempotency_key` must be different for every lead. The same lead sent twice is then added once.\n'
        '\n'
        'For a lead that came without a signature, Tapish prepares and sends nothing by itself.\n'
        '\n'
        '## Send events from Tapish\n'
        '1. In the other tool add a trigger that waits for a web request. In Zapier this is “Webhooks by Zapier” with “Catch Hook”, in Make it is “Webhooks” with “Custom webhook”. Copy the address it gives you, and keep it private too.\n'
        '2. In Tapish open **Settings**, **API and webhooks** and press **New endpoint** under **Outgoing webhooks**. Paste the address and tick the events.\n'
        '3. Press **Send a test**. The other tool shows the test event.\n'
        '\n'
        'If the tool can run code, let it check the signature. “How to use the API” says how.\n',
  ),
  HelpArticle(
    id: 'demo-mode',
    title: 'Demo Mode and sample data',
    group: ArticleGroup.account,
    updated: '2026-12-26',
    opens: [],
    related: ['first-lead', 'working-offline'],
    text:
        'The demo is the whole app with a made-up freelancer and made-up clients. You can press everything.\n'
        '\n'
        '- Nothing is sent, and nothing leaves your device.\n'
        '- AI drafts in the demo are samples, written by fixed rules.\n'
        '- Your own workspace is separate. The demo cannot touch it.\n'
        '\n'
        '## Start and leave\n'
        'Without an account, press **Try with sample data** on the first screen. The banner at the top says that you are in the demo.\n'
        '\n'
        '- **Reset the demo** puts everything back as it was at the start.\n'
        '- **Leave the demo** brings you back to the first screen.\n',
  ),
];
