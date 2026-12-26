// Walks from a new account to a paid invoice in a browser, on the running local Supabase:
// the app for the freelancer, the public pages for the client.
//
//   cd app && flutter build web --release --no-web-resources-cdn \
//     --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=... -o /tmp/tapish-web
//   URL=... KEY=... node supabase/e2e/journey.js /tmp/tapish-web [folder for pictures]
//
// Needs Playwright with Chromium. The emails with codes come from the local mailbox.
const walk = require('./walk');

walk(async ({ page, look, client, workspace, site, sql, open, click, fill, same, shot, button, at }) => {
  const paper = (kind, field) => sql(`select ${field} from papers where workspace_id = '${workspace}' and kind = '${kind}'`);
  const key = (kind) => sql(`select key from private.paper_links where paper_id = '${paper(kind, 'id')}'`);
  const send = async () => {
    await click('Send', 1500);
    const why = page.getByRole('checkbox', { name: /^They asked me/ });
    if (await why.count()) {
      await why.click();
      await page.waitForTimeout(400);
    }
    if (await button('Send this email').count()) await click('Send this email', 2500);
  };

  await open('/settings/documents');
  await fill('Legal name', 'Novak Studio');
  await fill('Postal address', '1 Long Street, Leeds');
  await page.keyboard.press('Tab');
  await page.waitForTimeout(1200);
  await click('Add payment details');
  await fill('Name', 'Bank transfer');
  await fill('Details', 'IBAN: GB00 1234');
  await click('Save', 1500);

  await open('/leads/new/type');
  await fill('Title', 'A site for the clinic');
  await fill(/^Client name/, 'Sara Holt');
  await click('More details');
  await fill('Email', 'sara@holt.example');
  await click('Add lead', 2500);
  await shot('lead');

  await click('New proposal', 2000);
  await click('Add a line');
  await fill('What it is', 'The site');
  await fill(/^Price in/, '2000');
  await click('Add a line');
  await fill('Text', 'We build a site where patients book on their own.');
  await shot('proposal-writing');
  await click('Check and send', 2500);
  await shot('proposal-sending');
  await send();
  same(paper('proposal', "number || ' ' || status || ' ' || total_minor"), 'P-0001 sent 200000', 'the proposal is sent');

  at('the client accepts');
  await client.goto(`${site}/p/${key('proposal')}`);
  await client.waitForSelector('button:text-is("Accept")');
  await look(client, 'proposal');
  await client.click('button:text-is("Accept")');
  await look(client, 'proposal-accept');
  await client.check('#agree');
  await client.fill('#name', 'Sara Holt');
  await client.click('button:text-is("Accept")');
  await client.waitForSelector('.note.good');
  await page.waitForTimeout(2500);
  await shot('proposal-accepted');
  same(paper('proposal', 'status'), 'accepted', 'the client accepts it');

  await open(`/documents/contract/${paper('contract', 'id')}`);
  await click('Check and send', 2500);
  await shot('contract-writing');
  await click('Check and send', 2500);
  await send();
  same(paper('contract', "number || ' ' || status"), 'C-0001 sent', 'the contract is signed by us and sent');

  at('the client signs');
  await client.goto(`${site}/c/${key('contract')}`);
  await client.waitForSelector('#typed');
  await look(client, 'contract');
  await client.fill('#name', 'Sara Holt');
  await client.fill('#email', 'sara@holt.example');
  await client.fill('#typed', 'Sara Holt');
  await client.check('#read');
  await client.check('#agree');
  await client.click('text="Sign the contract"');
  await client.waitForSelector('.note.good');
  await page.waitForTimeout(2500);
  await shot('contract-signed');
  same(paper('contract', 'status'), 'complete', 'the client signs it');
  same(sql(`select l.stage || ' ' || p.status from leads l join projects p on p.lead_id = l.id where l.workspace_id = '${workspace}'`), 'won active', 'the lead is won and the project runs');

  await open(`/money/invoice/${paper('invoice', 'id')}`);
  await click('Check and send', 2500);
  await send();
  same(paper('invoice', "number || ' ' || status"), 'INV-0001 sent', 'the invoice is sent');
  await client.goto(`${site}/i/${key('invoice')}`);
  await client.waitForSelector('h1');
  await client.waitForTimeout(1500);
  await look(client, 'invoice');
  await click('Record a payment');
  await click('Save', 2500);
  await shot('invoice-paid');
  same(paper('invoice', "status || ' ' || paid_minor"), 'paid 200000', 'the invoice is paid');

  // The local server has no AI key, so the sample assistant answers; what it says is stored
  // and synced as any answer is.
  await open('/assistant');
  await page.getByRole('textbox').last().click();
  await page.waitForTimeout(500);
  await page.keyboard.type('Remind me to thank Sara tomorrow');
  await click('Send', 4000);
  await shot('assistant');
  await click('Create task', 2500);
  same(sql(`select title from tasks where workspace_id = '${workspace}' and title like 'Thank%'`), 'Thank Sara', 'a task from the assistant is made after the yes');
  same(sql(`select (select count(*) from chat_messages where workspace_id = '${workspace}') || ' ' || (select state from chat_cards where workspace_id = '${workspace}')`), '2 done', 'the conversation is stored');
  console.log('the whole way works');
});
