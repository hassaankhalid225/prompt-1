// Buys a plan, moves up, cancels and comes back, in a browser on the running local Supabase
// with test payments. Built and started like journey.js, with two additions: the file
// supabase/functions/.env has BILLING_SIMULATED=true and SITE_URL=http://localhost:8124 when
// Supabase starts, and PORT=8124 stands before the command.
const walk = require('./walk');

walk(async ({ page, workspace, sql, open, click, same, shot, at }) => {
  const plan = () => sql(`select paid_plan || ' ' || coalesce(period, '') || ' ' || state || ' ' || coalesce(next_plan::text, '-')
    from entitlements where workspace_id = '${workspace}'`);
  await open('/settings/billing');
  await shot('trial');
  await click('See plans', 2000);
  await shot('plans');

  await click('Choose Pro');
  await shot('confirm');
  await click('Continue to payment', 2500);
  at('leave the payment page');
  await page.click('text="Go back without paying"');
  await page.waitForURL('**/settings/billing/return?left');
  same(plan(), 'free  none -', 'leaving the payment page buys nothing');

  await open('/settings/billing/plans');
  await click('Choose Pro');
  await click('Continue to payment', 2500);
  await shot('payment-page');
  at('pay');
  await page.click('button.main');
  await page.waitForURL('**/settings/billing/return');
  await page.waitForTimeout(7000);
  await shot('thanks');
  same(plan(), 'pro month active -', 'paying brings the plan');
  same(sql(`select state || ' ' || amount_minor from plan_payments where workspace_id = '${workspace}'`), 'paid 1500', 'the payment is listed');

  await open('/settings/billing');
  await shot('paid');
  await click('See plans', 2000);
  await click('Choose Team', 1500);
  await shot('move-up');
  await click('Change plan', 2000);
  same(plan(), 'team month active -', 'a higher plan starts now');
  await click('See plans', 2000);
  await click('Choose Pro', 1500);
  await click('Change plan', 2000);
  same(plan(), 'team month active pro', 'a lower plan waits');
  await click('Keep Team', 1500);
  same(plan(), 'team month active -', 'and can be called off');

  await click('Cancel plan');
  await shot('cancel');
  await click('Continue');
  await click('Cancel plan', 2000);
  same(plan(), 'team month cancelled -', 'the plan is cancelled');
  await shot('cancelled');
  await click('Resume plan', 1500);
  same(plan(), 'team month active -', 'and taken up again');
  await click('Billing history', 2000);
  await shot('history');
  console.log('a plan can be bought, changed and cancelled');
});
