// The first page. The sample lead is lead-1 of the demo, with the parts of its score as the app shows them.
const fs = require('fs');
const path = require('path');

module.exports = ({ app, accounts, start, esc }) => {
  const parts = [
    ['Budget', 'USD 4,500.00 is at or above your target of USD 3,000.00.', 25, 25],
    ['Skills', 'You have what is asked for: Flutter, Firebase.', 25, 25],
    ['Client', 'Payment verified. 14 past hires. Rating 4.9 of 5.', 20, 20],
    ['Clarity', 'Has a budget, a deadline and named skills.', 9, 10],
    ['Timing', 'Eight applicants so far.', 7, 10],
    ['Relationship', 'Public post. You have no link to this client yet.', 3, 10],
  ];
  let sum = 0;
  const rows = parts.map(([name, why, got, most], n) => {
    const from = sum;
    sum += got;
    return `<li class="n${n}"><span class="what">${name}</span><span class="why">${esc(why)}</span><span class="got">+${got}<span class="of"> of ${most}</span></span><svg class="bar" viewBox="0 0 100 1" preserveAspectRatio="none" aria-hidden="true"><rect x="${from}" width="${got}" height="1"/></svg></li>`;
  }).join('');
  // Pictures are cut by pictures.py; the build reads their size.
  const size = (name) => {
    const b = fs.readFileSync(path.join(__dirname, `images/${name}-light.webp`));
    return `width="${b.readUInt16LE(26) & 0x3fff}" height="${b.readUInt16LE(28) & 0x3fff}"`;
  };
  const shot = (name, alt) => {
    const small = fs.existsSync(path.join(__dirname, `images/${name}-small-light.webp`));
    const narrow = '(max-width: 48rem)';
    const dark = '(prefers-color-scheme: dark)';
    return `<picture>${small ? `<source srcset="/images/${name}-small-dark.webp" media="${narrow} and ${dark}" ${size(`${name}-small`)}><source srcset="/images/${name}-small-light.webp" media="${narrow}" ${size(`${name}-small`)}>` : ''}<source srcset="/images/${name}-dark.webp" media="${dark}"><img src="/images/${name}-light.webp" alt="${esc(alt)}" ${size(name)} loading="lazy"></picture>`;
  };
  const steps = [
    ['It arrives', 'Paste a job post, forward an email, or let your web form, a job board search or another program bring it in. Tapish reads the budget, the skills and the dates.', shot('paste', 'The page for pasting a job post, a message or an email.') + shot('leads', 'The list of leads. Each has its score, its budget and a line as long as the score.'), 'pair'],
    ['You see what it is worth', 'Every lead gets a score, and every point has a reason you can read. You set the rules: your target budget, your skills, your red flags.', shot('lead', 'A lead for a clinic booking app with a score of 89 and the button for writing a proposal.') + shot('why', 'The reasons for a score of 89: budget, skills, client, clarity, timing and relationship.'), 'pair'],
    ['You send an honest proposal', 'The draft uses only what is in your profile. If you have never shipped a payments app, it will not say you have. You read it, change it and send it.', shot('proposal', 'A proposal as the client sees it, next to when it was sent and opened.'), 'broad'],
    ['Nothing is forgotten', 'Follow-ups go out on the days you chose, in words you approved, and stop when the client answers.', shot('followups', 'Three ready sequences: after a call, after a proposal and to re-contact a past client.') + shot('automations', 'The automations: tell me when a lead is hot, remind me when a lead goes quiet, follow up after a proposal.'), 'pair'],
    ['It ends in a contract and a payment', 'The accepted proposal becomes a contract to sign and an invoice to pay. Clients open a link; they need no account. Reminders ask for late money, so you do not have to.', shot('invoice', 'An overdue invoice with its history: sent, opened, reminded.'), 'broad'],
  ];
  const plans = [
    ['Free', '$0', 'for as long as you like', ['Unlimited leads and clients', '3 sent documents a month', '5 AI drafts a month', '1 running follow-up sequence']],
    ['Pro', '$15 a month', 'or $144 a year', ['Unlimited documents and sequences', '40 AI drafts a month', 'Autopilot and your own automations', 'Recurring invoices, API and webhooks']],
    ['Team', '$39 a month', 'or $372 a year, for up to 5 people', ['Everything in Pro', '150 AI drafts a month, shared', 'Roles, and leads handed out to people', 'Team reports and a log of changes']],
  ];
  return {
    title: 'Tapish · From first message to paid invoice',
    about: 'For freelancers and small agencies: score every lead with plain reasons, send honest proposals, follow up, sign the contract and get the invoice paid.',
    body: `
<section class="hero"><div class="in">
<div class="say">
<h1>From first message to paid invoice.</h1>
<p class="lead">Tapish tells you which leads are worth your time and why. Then it carries the good ones through proposal, follow-up, contract and payment, and does the routine work by itself.</p>
<p class="acts">${start}${accounts ? `<a class="button" href="${app}/demo">Try the demo</a>` : ''}</p>
<p class="small">${accounts ? 'All of Pro for 21 days. No card.' : 'Opens in your browser. No account, and nothing leaves your device.'}</p>
</div>
<figure class="sheet">
<div class="head"><div><p class="small">Pasted · Upwork</p><p class="job">Flutter app for a clinic booking system</p><p class="sum">USD 4,500.00</p></div><p class="score"><span>${sum}</span><small>Hot</small></p></div>
<ol class="ledger">${rows}</ol>
<svg class="total" viewBox="0 0 100 1" preserveAspectRatio="none" aria-hidden="true"><rect width="${sum}" height="1"/></svg>
<figcaption>A lead from the sample data. Each bar starts where the last one ended.</figcaption>
</figure>
</div></section>

<section class="how" id="how"><div class="in">
<h2>One job, start to finish</h2>
<ol class="steps">${steps.map(([head, text, picture, shape]) => `<li class="${shape}"><div class="words"><h3>${head}</h3><p>${text}</p></div><div class="shots">${picture}</div></li>`).join('')}</ol>
</div></section>

<section class="auto"><div class="in">
<h2>You choose how much runs by itself</h2>
<dl class="levels">
<div><dt>Manual</dt><dd>Leads are taken in, read and scored. The rest is yours.</dd></div>
<div><dt>Assisted</dt><dd>Tasks, tags and notices happen by themselves. Before anything goes to a person, it asks you.</dd></div>
<div><dt>Autopilot</dt><dd>Follow-ups whose words you approved start without asking. Change the words, and it asks again.</dd></div>
</dl>
<div class="never">
<h3>Three things it never does, at any level</h3>
<ul>
<li>It does nothing on a marketplace. It prepares the text; you submit it there. Your account stays yours.</li>
<li>It does not send words that AI wrote until you have approved them.</li>
<li>It sends no cold or bulk messages. Only people who wrote to you, or whom you added as a client, hear from it.</li>
</ul>
</div>
</div></section>

<section class="day"><div class="in">
<h2>Your day on one page</h2>
<p>What waits for your yes, who owes you money, what is due and which lead is hot. On the phone, the tablet and the web, and on the phone also without a connection.</p>
${shot('today', 'The Today page: two things to approve, one overdue invoice, one hot lead and the tasks of the day.')}
</div></section>
${accounts ? `
<section class="plans" id="plans"><div class="in">
<h2>Plans</h2>
<p>A new workspace has all of Pro for 21 days, without a card. Then it moves to Free by itself.</p>
<div class="three">${plans.map(([name, price, more, has]) => `<div><h3>${name}</h3><p class="price">${price}</p><p class="small">${more}</p><ul>${has.map((x) => `<li>${x}</li>`).join('')}</ul></div>`).join('')}</div>
<p>The price stays the same while you stay subscribed. You cancel inside the app and keep the plan until the end of the time you paid for. Exporting your data is free on every plan.</p>
</div></section>` : ''}
<section class="ask"><div class="in">
<h2>Good to know</h2>
<h3>Does it work with Upwork, Fiverr and LinkedIn?</h3>
<p>You paste or share the post into Tapish. It does not log in to those sites, read them or send anything there, because that can cost you your account.</p>
<h3>Does it take a share of my income?</h3>
<p>No. Clients pay you directly, with the bank details or the payment link you put on the invoice. Tapish never holds your money.</p>
<h3>What happens to my data if I stop?</h3>
<p>You can export everything on any plan, and delete your account from the settings.</p>
<h3>Is it only for developers?</h3>
<p>No. It suits anyone who sells their work by the job: designers, writers, marketers, consultants and small studios. The app is in English and handles any currency.</p>
</div></section>

<section class="end"><div class="in"><h2>See it with a full workspace</h2><p>The demo has leads, proposals and invoices in it. Change what you like; it stays in your browser.</p><p class="acts"><a class="button main" href="${app}/demo">Open the demo</a></p></div></section>`,
  };
};
