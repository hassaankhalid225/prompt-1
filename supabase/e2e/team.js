// Two people in one workspace, each in a browser of their own, on the running local Supabase:
// an invitation, joining, a lead handed over, a role, and leaving. Built and started like
// journey.js. The Team plan is set in the database; plan.js buys one.
const walk = require('./walk');

walk(async ({ page, workspace, sql, open, click, fill, same, shot, at, join, another }) => {
  sql(`update entitlements set paid_plan = 'team', state = 'active', access_until = now() + interval '30 days', trial_ends_at = now() where workspace_id = '${workspace}'`);
  sql(`update workspaces set name = 'Northlight Studio' where id = '${workspace}'`);
  const ben = `ben${Date.now()}@example.com`;
  const member = () => sql(`select m.role || ' ' || m.state from memberships m join auth.users u on u.id = m.account_id where u.email = '${ben}' and m.workspace_id = '${workspace}'`);

  await open('/settings/team');
  await shot('team-alone');
  await click('Invite people');
  await fill('Email addresses', ben);
  await fill('Add a note (optional)', 'You take the web projects.');
  await shot('invite');
  await click('Send 1 invitation', 2500);
  await shot('invited');
  const letter = sql(`select path from private.letters where to_address = '${ben}' order by created_at desc limit 1`);
  same(letter.startsWith('/invitation?key='), true, 'the letter leads to the invitation');

  const his = await another({ viewport: { width: 390, height: 844 }, hasTouch: true });
  at('Ben opens the letter');
  await his.open(letter);
  await his.shot('invitation');
  await join(his, letter, ben);
  await his.shot('join');
  await his.click('Join Northlight Studio', 5000);
  await his.shot('welcome');
  same(member(), 'member active', 'Ben is in');
  same(sql(`select count(*) from memberships m join auth.users u on u.id = m.account_id where u.email = '${ben}'`), '1', 'and has no empty workspace beside it');
  await his.fill('Your name', 'Ben Okafor');
  await his.page.keyboard.press('Tab');
  await his.page.waitForTimeout(1500);
  await his.shot('named');
  await his.click('Got it', 1500);
  await his.open('/settings');
  await his.shot('member-settings');

  await open('/leads/new/type');
  await fill('Title', 'Online shop for a tea house');
  await click('Add lead', 2500);
  await page.waitForTimeout(1500);
  at('hand the lead to Ben');
  await open(page.url().replace(/^https?:\/\/[^/]+/, ''));
  await shot('lead');
  await click(/Assign to/, 1200);
  await shot('assign');
  await click(/^Ben Okafor/, 2500);
  await shot('assigned');
  same(sql(`select u.email from leads l join auth.users u on u.id = l.assigned_to where l.workspace_id = '${workspace}'`), ben, 'the lead is his');
  await his.open('/notifications');
  await his.shot('notified');

  await open('/settings/team');
  await shot('team');
  await click(/^Ben Okafor/, 1200);
  await click('Remove from workspace', 1200);
  await shot('remove');
  await click('Remove', 2500);
  same(member(), 'member removed', 'Ben is out');
  same(sql(`select u.email like 'mia%' from leads l join auth.users u on u.id = l.assigned_to where l.workspace_id = '${workspace}'`), 't', 'and his lead has a new person');
  at('Ben notices');
  await his.page.waitForTimeout(4000);
  await his.open('/today');
  await his.page.waitForTimeout(3000);
  await his.shot('after-removal');
  same(sql(`select count(*) from memberships m join auth.users u on u.id = m.account_id where u.email = '${ben}' and m.state = 'active'`), '1', 'and has a workspace of his own');
  console.log('two people can work together');
});
