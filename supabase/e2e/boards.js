// Job boards on the running local Supabase: a saved search, its lead and its suggestions. Built and
// started like arrive.js, with JOB_FEEDS_ENABLED=jobicy for the functions. No board is asked: the
// listings are made up and put where the reader of the boards would put them.
const walk = require('./walk');

walk(async ({ page, workspace, sql, open, click, fill, same, shot, at }) => {
  const functions = `${process.env.URL}/functions/v1/leads`;
  const mark = `walk${Date.now()}`;
  const word = `zyx${Date.now()}`;
  const listing = (n, title, pay, about) => ({
    key: `${mark}-${n}`, url: `https://jobicy.com/jobs/${mark}-${n}`, apply_url: `https://jobicy.com/jobs/${mark}-${n}`, title,
    company: 'Harbour Books', place: 'Worldwide', work: 'Contract', contract: true, tags: ['Flutter', word], pay,
    description: about, posted_at: new Date(Date.now() - 3600e3).toISOString(),
  });
  const put = (list, closed = []) => sql(`select board_take('jobicy', $x$${JSON.stringify(list)}$x$::jsonb, '{${closed}}')`);
  const leads = (where) => sql(`select count(*) from leads where workspace_id = '${workspace}' and deleted_at is null and ${where}`);
  const run = async () => {
    const answer = await fetch(`${functions}/boards`, { method: 'POST', headers: { 'x-worker-secret': process.env.SECRET ?? '' } });
    same(answer.status, 200, 'the reader answers');
  };
  const pay = (from, to) => ({ min_minor: from, max_minor: to, currency: 'USD', per: 'hour' });
  sql(`update workspaces set name = 'Northlight Studio' where id = '${workspace}'`);
  put([
    listing(1, 'Flutter app for a bookshop', pay(12000, 15000), 'We need a Flutter app for our bookshop: catalogue, orders and payments. It should be live in ten weeks. Please send two examples of apps you made. '.repeat(3)),
    listing(2, 'Flutter help needed', null, 'Help.'),
    listing(3, 'Flutter and more', null, 'Some help.'),
  ]);

  await open('/settings/capture/feeds');
  await page.getByRole('checkbox', { name: 'Jobicy' }).click();
  await page.waitForTimeout(1500);
  same(sql(`select boards from board_choices where workspace_id = '${workspace}'`), '{jobicy}', 'the board is on');
  await click('New search', 2000);
  await fill('Name', 'Flutter work');
  // Without skills and rates in the profile no listing gets a high score.
  await fill('Estimated score of at least', '50');
  await fill('Add a keyword', word);
  await page.keyboard.press('Enter');
  await page.waitForTimeout(2500);
  await shot('search');
  await page.mouse.move(700, 500);
  await page.mouse.wheel(0, 900);
  await page.waitForTimeout(800);
  await shot('search-preview');
  const seen = await page.locator('flt-semantics-host').innerHTML();
  same(/3 listings of the last 7 days match/.test(seen), true, 'the preview counts what is there');
  await click('Create search', 2500);
  same(sql(`select look_for @> array['${word}'] from job_searches where workspace_id = '${workspace}'`), 't', 'the search is saved');
  await run();
  const line = sql(`select coalesce(string_agg(state || ':' || score, ' ' order by score desc), '') from suggestions where workspace_id = '${workspace}'`);
  console.log(`      ${line}`);
  const added = Number(leads("source = 'jobBoard'"));
  same(added >= 1, true, 'the strong listing is a lead');
  same(leads("source = 'jobBoard' and via = 'Jobicy' and score is not null"), String(added), 'with its board and a score');
  await open('/leads/suggestions');
  await shot('suggestions');
  await click('Save as lead', 2500);
  same(leads("source = 'jobBoard'"), String(added + 1), 'a suggestion is saved as a lead');
  await click('Hide', 2000);
  same(sql(`select count(*) from suggestions where workspace_id = '${workspace}' and state = 'hidden'`), '1', 'another is hidden');

  at('the board closes the listing');
  put([], [`${mark}-1`]);
  const closed = sql(`select id from leads where workspace_id = '${workspace}' and listing_closed_at is not null`);
  same(closed.length, 36, 'the lead knows that its listing closed');
  await open(`/leads/${closed}`);
  await page.waitForTimeout(3000);
  await shot('closed');
  same(/This listing has closed/.test(await page.locator('flt-semantics-host').innerHTML()), true, 'and says so');
  sql(`delete from private.listings where key like '${mark}-%' and not exists (select 1 from suggestions g where g.listing_id = listings.id)`);
});
