// The staff panel on the running local Supabase: both steps of signing in, every page, and what a
// customer sees of a change. Built and started like journey.js.
const crypto = require('crypto');
const walk = require('./walk');

/** The code of an authenticator app (RFC 6238). */
function totp(secret, at = Date.now()) {
  const bits = [...secret.replace(/=+$/, '')].map((c) => 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567'.indexOf(c).toString(2).padStart(5, '0')).join('');
  const bytes = Buffer.from(bits.match(/.{8}/g).map((b) => parseInt(b, 2)));
  const count = Buffer.alloc(8);
  count.writeBigUInt64BE(BigInt(Math.floor(at / 30000)));
  const mac = crypto.createHmac('sha1', bytes).update(count).digest();
  const from = mac[19] & 15;
  return String((mac.readUInt32BE(from) & 0x7fffffff) % 1e6).padStart(6, '0');
}

walk(async ({ page: app, click, fill, workspace, me, site, sql, same, at, open, shot, another, code }) => {
  const address = `dana${Date.now()}@staff.example`;
  sql(`update workspaces set name = 'Northlight Studio' where id = '${workspace}'`);
  // Only on this throwaway database: the panel wants to be opened by its first person.
  sql(`delete from private.staff`);
  sql(`select private.first_staff('${address}', 'Dana Cole')`);
  const staff = await another();
  const { page } = staff;
  const press = async (name) => { at(`press ${name}`); await page.getByRole('button', { name, exact: true }).last().click({ timeout: 9000 }); await page.waitForTimeout(900); };
  const visit = async (path, wait = 1200) => { at(`visit ${path}`); await page.goto(`${site}/admin${path}`); await page.waitForTimeout(wait); };

  await visit('/workspaces');
  await page.getByLabel('Email address').fill(address);
  await staff.shot('staff-sign-in');
  await press('Send me a code');
  await page.getByLabel('6-digit code').fill(await code(address));
  await press('Continue');
  await page.getByText('Set up the second step').waitFor({ timeout: 9000 });
  await staff.shot('staff-second-step');
  same(await page.locator('img.qr').evaluate((i) => i.complete && i.naturalWidth > 0), true, 'the code to scan is drawn');
  const secret = await page.locator('code').innerText();
  await page.getByLabel(/6-digit code/).fill('000000');
  await press('Continue');
  same(await page.getByRole('alert').innerText(), "That didn't match. Try again.", 'a wrong code opens nothing');
  await page.getByLabel(/6-digit code/).fill(totp(secret));
  await press('Continue');
  await page.waitForTimeout(1500);
  same(await page.getByRole('heading', { level: 1 }).innerText(), 'Workspaces', 'after both steps the asked page opens');

  for (const [path, title] of [['', 'Overview'], ['/workspaces', 'Workspaces'], ['/accounts', 'Accounts'], ['/subscriptions', 'Subscriptions'], ['/support', 'Support'], ['/errors', 'Errors'], ['/automation', 'Automation'],
    ['/deliveries', 'Emails and work'], ['/blocked', 'Blocked addresses'], ['/features', 'Features'], ['/ai', 'AI'], ['/deletions', 'Deletions'], ['/staff', 'Staff'], ['/log', 'Log']]) {
    await visit(path);
    if (await page.getByText('This did not').count()) throw new Error(`${title} did not load`);
    same(await page.getByRole('heading', { level: 1 }).innerText(), title, `${title} opens`);
    await staff.shot(`staff-${title.toLowerCase().replaceAll(' ', '-')}`);
  }

  await visit('/workspaces');
  await page.getByLabel(/^Name, ID/).fill(me);
  await press('Search');
  await page.getByRole('link', { name: 'Northlight Studio' }).click();
  await page.waitForTimeout(1200);
  await staff.shot('staff-workspace');
  await press('Set a limit');
  await page.getByLabel('A month').fill('90');
  await page.getByLabel('Reason').fill('A busy month with many leads');
  await staff.shot('staff-limit');
  await press('Apply');
  same(sql(`select most from private.overrides where workspace_id = '${workspace}'`), '90', 'staff give a higher limit');
  same(sql(`select words from notices where workspace_id = '${workspace}' and kind = 'support'`).startsWith('did:Your monthly limit for AI proposal drafts is 90'), true, 'and the owner is told');

  // The owner writes to us, and lets us look.
  await open('/settings/help/write');
  await fill('Your message', 'The total of my last invoice looks wrong to me');
  await click('Send message', 1500);
  await shot('help-sent');
  const number = sql(`select 'T-' || no from private.tickets where workspace_id = '${workspace}'`);
  await visit('/support?state=new');
  await page.getByRole('link', { name: number }).click();
  await page.waitForTimeout(1200);
  await press('Suggest an answer');
  same(await page.getByText('AI is not set up on this server.').or(page.getByText('no suggestion is written')).count(), 1, 'without a key or without the sender allowing it, nothing is written');
  // What the AI writes lands here. This text stands in for it: no AI is asked in this walk.
  sql(`select public.suggest_done((select id from private.tickets where workspace_id = '${workspace}'), '{"text":"Open the invoice and look at the tax of each line. The total is the lines, less the discount, plus the tax.","articles":["tax-lines"]}', '{}')`);
  await page.reload();
  await page.waitForTimeout(1500);
  await staff.shot('staff-suggestion');
  await press('Put it into my answer');
  same((await page.getByLabel('Your answer').inputValue()).startsWith('Open the invoice'), true, 'a suggestion only fills the box');
  await page.getByLabel('Your answer').fill('Can we look at the invoice with you?');
  await press('Read again and send');
  await staff.shot('staff-answer');
  await press('Send');
  await staff.shot('staff-ticket');
  const id = sql(`select id from private.tickets where workspace_id = '${workspace}'`);
  await visit(`/workspaces/${workspace}?view=clients`);
  same(await page.getByText('Support view.').count(), 0, 'without the owner nobody looks');
  await visit(`/workspaces/${workspace}`);
  await press('Ask for support access');
  await page.getByLabel('Reason').fill(`To find the wrong total (${number})`);
  await press('Ask');
  await open(`/settings/help/write/${id}`);
  await shot('help-answer');
  await open('/settings/support-access');
  await shot('access-asked');
  await click('Allow for 24 hours', 1800);
  await visit(`/workspaces/${workspace}?view=clients`);
  same(await page.getByText('Support view.').count(), 1, 'with the owner staff may read');
  await staff.shot('staff-view');
  await open('/settings/support-access');
  await shot('access-looks');
  await click('End access now', 1800);
  await visit(`/workspaces/${workspace}?view=clients`);
  same(await page.getByText('Support view.').count(), 0, 'and no more once access ended');

  await visit('/features');
  await page.getByRole('button', { name: 'Turn off for everyone now' }).first().click();
  await page.getByLabel('Reason').fill('Answers are wrong today');
  await press('Turn off');
  await open('/today');
  await app.waitForTimeout(1500);
  same(await app.getByRole('button', { name: 'Assistant' }).count(), 0, 'a feature that is off is gone in the app');
  sql(`update private.flags set state = 'all' where key = 'assistant'`);

  sql(`update entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days' where workspace_id = '${workspace}'`);
  await open('/settings/audit-log');
  await app.waitForTimeout(1500);
  await shot('audit-log');

  await visit(`/workspaces/${workspace}`);
  await press('Suspend the workspace');
  await page.getByLabel('Reason').fill('Sends unwanted emails');
  await press('Suspend');
  same(sql(`select count(*) from private.suspensions where workspace_id = '${workspace}'`), '1', 'a workspace is suspended');
  await open('/today');
  await app.waitForTimeout(1500);
  await shot('suspended');
  await press('Restore the workspace');
  await page.getByLabel('Reason').fill('The list is clean now');
  await press('Restore');
  same(sql(`select count(*) from private.suspensions where workspace_id = '${workspace}'`), '0', 'and restored');

  await visit('/');
  await press('Sign out');
  await visit('');
  same(await page.getByLabel('Email address').count(), 1, 'after signing out the panel is closed');
  console.log('the staff panel works');
});
