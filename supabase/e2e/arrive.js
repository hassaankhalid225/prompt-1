// Leads that arrive by themselves, on the running local Supabase: a form that a visitor sends, a
// webhook, an email and a spreadsheet. Built and started like journey.js. The functions need
// MAIL_WORKER_SECRET, given here as SECRET. The email goes straight to the database: no mail
// server stands in front of the local one.
const crypto = require('crypto');
const walk = require('./walk');

walk(async ({ page, client, workspace, site, sql, open, click, fill, same, shot, button, at, another }) => {
  const functions = `${process.env.URL}/functions/v1/leads`;
  sql(`update entitlements set paid_plan = 'pro', state = 'active', access_until = now() + interval '30 days' where workspace_id = '${workspace}'`);
  sql(`update workspaces set name = 'Northlight Studio' where id = '${workspace}'`);
  // One network may send a form only a few times; earlier walks came from this one too.
  sql('update private.form_entries set network = null where network is not null');
  sql("insert into private.server_settings values ('intake_domain', 'in.example.com') on conflict do nothing");
  // The same address at many businesses in a day would be held as spam.
  const dana = `dana${Date.now()}@example.com`;
  const leads = (where = 'true') => sql(`select count(*) from leads where workspace_id = '${workspace}' and deleted_at is null and ${where}`);
  const until = async (query, wanted, what) => {
    at(what);
    for (let i = 0; i < 40 && sql(query) !== wanted; i++) await page.waitForTimeout(500);
    same(sql(query), wanted, what);
  };
  const read = () => fetch(functions, { method: 'POST', headers: { 'x-worker-secret': process.env.SECRET ?? '' } });

  await open('/settings/capture/forms');
  await click('New form', 3000);
  await fill('Heading', 'Tell us about your project');
  await shot('form-editor');
  await click('Publish', 2500);
  const key = sql(`select key from lead_forms where workspace_id = '${workspace}' and state = 'live'`);
  same(key.length, 20, 'the form is live');

  const his = await another({ viewport: { width: 390, height: 844 } });
  at('a visitor fills in the form');
  await his.page.goto(`${site}/f/${key}`);
  await his.page.waitForSelector('form');
  await his.shot('visitor-form');
  await his.page.getByRole('button', { name: 'Send' }).click();
  same(await his.page.getByText('Please fill this in.').count() > 0, true, 'an empty form is not sent');
  await his.page.getByLabel('Name').fill('Dana Ortiz');
  await his.page.getByLabel('Email').fill(dana);
  await his.page.getByLabel('Message').fill('We need a new online shop for our tea house. Our budget is 4,000 USD and it should be live by March.');
  await his.page.waitForTimeout(3000);
  await his.page.getByRole('button', { name: 'Send' }).click();
  await his.page.getByText('Thank you').waitFor({ timeout: 9000 });
  await his.shot('visitor-thanks');
  same(leads(`source = 'form' and client_email = '${dana}'`), '1', 'the entry is a lead');
  await until(`select count(*) from leads where workspace_id = '${workspace}' and source = 'form' and score is not null and value_minor = 400000`, '1', 'it was read and scored by itself');

  at('the form inside another website');
  await client.setContent(`<h1>Tea house</h1><script src="${site}/public/embed.js" data-form="${key}"></script>`);
  await client.frameLocator('iframe').getByLabel('Message').waitFor({ timeout: 9000 });
  await client.waitForTimeout(800);
  same((await client.locator('iframe').boundingBox()).height > 300, true, 'the form stands in another website');

  await open('/settings/capture/webhook');
  await click('New endpoint');
  await fill('Name', 'Website chat');
  await click('Create endpoint', 2500);
  await shot('webhook-keys');
  await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);
  const copied = async (name) => {
    await click(`Copy: ${name}`, 500);
    return page.evaluate(() => navigator.clipboard.readText());
  };
  const hook = (await copied('Address')).split('/').pop();
  const token = await copied('Token');
  const secret = await copied('Signing secret');
  same(/^[0-9a-f-]{36}$/.test(hook) && token.startsWith('tlh_') && secret.startsWith('whsec_'), true, 'the keys can be copied');
  await click('I have copied them');
  const send = async (body, id, sign = true) => {
    const text = JSON.stringify(body);
    const t = Math.floor(Date.now() / 1000);
    const v1 = crypto.createHmac('sha256', secret).update(`${t}.${id}.${text}`).digest('hex');
    const answer = await fetch(`${functions}/hook/${hook}`, { method: 'POST', body: text, headers: {
      authorization: `Bearer ${token}`, 'content-type': 'application/json', 'idempotency-key': id,
      ...(sign ? { 'x-tapish-signature': `t=${t},v1=${v1}` } : {}) } });
    return answer.status;
  };
  at('another program sends a lead');
  const lead = { title: 'Booking page for a yoga studio', client: { name: 'Priya', email: 'priya@example.com' }, budget: { amount: 1500, currency: 'USD' } };
  same(await send(lead, 'one', false), 401, 'a request without a signature is refused');
  same(await send(lead, 'one'), 201, 'a signed one is taken');
  same(await send(lead, 'one'), 409, 'a copy of the same request is refused');
  await page.waitForTimeout(1200);
  same(await send(lead, 'one'), 200, 'the same again, signed anew, adds nothing');
  same(leads("source = 'webhook'"), '1', 'there is one lead from it');

  at('an email arrives');
  const box = sql(`select key from mail_intake where workspace_id = '${workspace}'`);
  sql(`select public.intake_mail('${box}', '{"id":"m-${Date.now()}","sender":"omar@example.net","name":"Omar","subject":"Logo for a bakery","text":"Hello, we need a logo for our bakery. Can you help?","proven":true}')`);
  same(leads("source = 'email'"), '0', 'a stranger is not let in');
  await open('/leads');
  await shot('leads');
  await click(/held item to check/, 2500);
  await shot('held');
  await click('Always allow this sender', 2500);
  same(leads("source = 'email' and client_email = 'omar@example.net'"), '1', 'the held email became a lead');

  await open('/leads/import');
  at('choose the spreadsheet');
  const [chooser] = await Promise.all([page.waitForEvent('filechooser', { timeout: 9000 }), button('Choose a CSV file').click()]);
  await chooser.setFiles({ name: 'old-leads.csv', mimeType: 'text/csv', buffer: Buffer.from('Title,Name,Email,Budget\nMenu design,Lea,lea@example.com,"1,200"\nPoster,Tom,tom@example.com,300\n,,x,\n') });
  await page.waitForTimeout(1500);
  await shot('columns');
  await click('Check the rows');
  await shot('check');
  await page.getByRole('checkbox', { name: /I have the right/ }).click();
  await page.waitForTimeout(400);
  await click('Import 2 leads', 3000);
  await shot('imported');
  same(leads("source = 'import'"), '2', 'two leads came from the file');
  at('the worker reads what waits');
  same((await read()).status, 200, 'the reader answers');
  await until(`select count(*) from leads where workspace_id = '${workspace}' and score is null`, '0', 'every lead has a score');
  await click('Undo import', 2500);
  same(leads("source = 'import'"), '0', 'the import was taken back');

  await open('/leads');
  await shot('inbox');
  await click(/Enquiry from Dana Ortiz/, 2500);
  await shot('lead');
  await click('This address is right', 2000);
  same(sql(`select address_state is null from leads where workspace_id = '${workspace}' and source = 'form'`), 't', 'the address is confirmed');
});
