// The pages for people without an account: booking a meeting, moving and cancelling it, the
// portal of a client, "do not email me", and the payment page without a payment. Started like
// journey.js. With AXE=<file of axe-core> each page is also checked for accessibility.
const walk = require('./walk');

walk(async ({ page, look, client, workspace, site, sql, same, shot, at }) => {
  const press = async (name, wait = 900) => {
    at(`press ${name}`);
    await client.getByRole('button', { name, exact: typeof name === 'string' }).first().click({ timeout: 9000 });
    await client.waitForTimeout(wait);
  };
  const says = async (words, what) => {
    await client.getByText(words).first().waitFor({ timeout: 9000 }).catch(() => { throw new Error(`${what}: "${words}" is not there`); });
    console.log(`ok: ${what}`);
  };
  const see = async (name) => { await look(client, name); await shot(name, client); };
  const visit = async (path) => { at(`open ${path}`); await client.goto(site + path); await client.waitForSelector('h1'); await client.waitForTimeout(700); };

  const slug = `mia-${Date.now()}`;
  sql(`insert into booking_pages (workspace_id, account_id, slug, is_on, intro, time_zone, hours, types, cutoff_hours, emails_seen_at)
    select '${workspace}', account_id, '${slug}', true, 'Pick a time that suits you.', 'Europe/London',
      (select jsonb_object_agg(d, '[["09:00","17:00"]]'::jsonb) from generate_series(1, 7) d),
      '[TYPES]'::jsonb, 0, now()
    from memberships where workspace_id = '${workspace}'`.replace('[TYPES]', JSON.stringify([{ id: 'intro', slug: 'intro', name: 'Intro call', on: true, minutes: 30, about: 'A first talk.', place: 'later', where: '', ahead: 30, notice: 0, before: 0, after: 0, every: 30, most: 8, remind: 0, note: '', questions: [] }])));

  await visit(`/b/${slug}`);
  await see('booking-times');
  await client.locator('.times button').nth(1).click();
  await client.waitForTimeout(500);
  await see('booking-details');
  await client.getByLabel('Name').fill('Visit evil.example');
  await client.getByLabel('Email').fill('omar@guest.example');
  await client.getByLabel('What do you need?').fill('A site for my shop');
  await press('Book', 1500);
  await says('without a link or address', 'a name with a link is refused');
  await client.getByLabel('Name').fill('Omar Haddad');
  await press('Book', 2000);
  await see('booking-made');
  const booking = () => sql(`select state from bookings where workspace_id = '${workspace}' order by created_at desc limit 1`);
  let link = client.url().includes('/b/manage/') ? client.url().split('/').at(-1) : null;
  if (!link) {
    link = sql(`select key from private.booking_links k join bookings b on b.id = k.booking_id where b.workspace_id = '${workspace}' order by b.created_at desc limit 1`);
    await visit(`/b/manage/${link}`);
    await see('booking-confirm');
    await press('Confirm my booking', 1500);
  }
  same(booking(), 'confirmed', 'the meeting is booked');
  same(sql(`select count(*) from private.lead_senders s join leads l on l.id = s.lead_id where l.workspace_id = '${workspace}' and s.email = 'omar@guest.example'`), '1', 'and the visitor counts as somebody who wrote first');
  await see('booking-booked');
  await press('Change time', 1500);
  await see('booking-move');
  await client.locator('.times button').last().click();
  await client.waitForTimeout(500);
  await press(/^Move to/, 1500);
  await says('Your booking is moved', 'it is moved');
  await press('Cancel booking');
  await see('booking-cancel');
  await press('Yes, cancel', 1500);
  same(booking(), 'cancelled', 'and cancelled');

  const portal = sql(`with c as (insert into clients (id, workspace_id, name) values (gen_random_uuid(), '${workspace}', 'Holt Clinic') returning id, workspace_id),
    p as (insert into projects (id, workspace_id, client_id, name, currency, shared, milestones) select gen_random_uuid(), workspace_id, id, 'The site', 'GBP', true, '[]' from c)
    insert into private.portals (client_id) select id from c returning key`).split('\n')[0];
  await visit(`/portal/${portal}`);
  await says('The page of Holt Clinic', 'the portal opens');
  await see('portal');
  await visit('/portal/nothing');
  await see('portal-unknown');

  const stop = sql(`insert into private.stop_links (workspace_id, email, kind, sender_name) values ('${workspace}', 'omar@guest.example', 'all', 'Mia Novak') returning key`).split('\n')[0];
  await visit(`/stop/${stop}`);
  await see('stop');
  await press('Do not email me again', 1500);
  same(sql(`select count(*) from suppressions where workspace_id = '${workspace}' and email = 'omar@guest.example' and deleted_at is null`), '1', 'the address gets no more emails');
  await see('stop-done');

  await visit('/pay.html');
  await see('pay-closed');
  console.log('guests find their way');
});
