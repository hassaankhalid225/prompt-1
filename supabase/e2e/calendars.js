// A calendar elsewhere blocks time here, and another calendar app reads what is in Tapish. Built
// and started like journey.js, also with SERVICE like program.js. It starts the function "calendar"
// by itself, because only here may it read from this machine; port 443 must be free.
const { execFileSync, spawn } = require('child_process');
const fs = require('fs');
const https = require('https');
const os = require('os');
const path = require('path');
const walk = require('./walk');

const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'calendars-'));
const [pem, keyFile] = ['cert.pem', 'key.pem'].map((name) => path.join(folder, name));
execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-subj', '/CN=127.0.0.1', '-addext', 'subjectAltName=IP:127.0.0.1',
  '-addext', 'basicConstraints=critical,CA:FALSE', '-keyout', keyFile, '-out', pem], { stdio: 'ignore' });
const day = (days, hour) => new Date(Date.now() + days * 864e5).toISOString().slice(0, 10).replaceAll('-', '') + `T${hour}0000Z`;
let there = true;
const elsewhere = https.createServer({ cert: fs.readFileSync(pem), key: fs.readFileSync(keyFile) }, (ask, reply) => {
  if (!there) return reply.writeHead(404).end();
  reply.writeHead(200, { 'content-type': 'text/calendar' }).end(['BEGIN:VCALENDAR', 'VERSION:2.0', 'BEGIN:VEVENT', 'UID:1', 'SUMMARY:Secret dinner',
    `DTSTART:${day(1, '10')}`, `DTEND:${day(1, '11')}`, 'RRULE:FREQ=DAILY;COUNT=3', 'END:VEVENT', 'END:VCALENDAR', ''].join('\r\n'));
});
const worker = spawn('deno', ['run', '-A', 'index.ts'], {
  cwd: path.join(__dirname, '../functions/calendar'), stdio: ['ignore', 'ignore', 'inherit'],
  env: { ...process.env, CALENDAR_PORT: '8006', SUPABASE_URL: process.env.URL, SUPABASE_ANON_KEY: process.env.KEY, SUPABASE_SERVICE_ROLE_KEY: process.env.SERVICE, MAIL_WORKER_SECRET: 'walk', WEBHOOKS_TO_THIS_MACHINE: 'true', DENO_CERT: pem },
});
const here = 'http://127.0.0.1:8006/calendar';

(async () => {
  await new Promise((done) => elsewhere.listen(443, '127.0.0.1', done));
  await walk(async ({ page, workspace, sql, open, click, fill, same, shot, at }) => {
    await page.route('**/functions/v1/calendar/**', async (route) => {
      const ask = route.request();
      if (ask.method() === 'OPTIONS') return route.continue();
      const answer = await fetch(here + new URL(ask.url()).pathname.split('/calendar')[1], { method: ask.method(), headers: ask.headers(), body: ask.postData() });
      await route.fulfill({ status: answer.status, headers: { 'access-control-allow-origin': '*', 'content-type': 'application/json' }, body: await answer.text() });
    });
    const count = (what) => Number(sql(`select count(*) from busy_times where workspace_id = '${workspace}' and ${what}`));

    await open('/settings/calendar');
    await shot('start');
    at('a calendar elsewhere');
    await click('Add a calendar');
    await fill('Name', 'Family');
    await fill('Calendar address', 'webcal://127.0.0.1/family.ics');
    await shot('add');
    await click('Add calendar', 3500);
    same(count("label = 'Family' and deleted_at is null"), 3, 'three evenings are blocked');
    same(count("label like '%dinner%'"), 0, 'without their title');
    await shot('added');

    at('the private address');
    await click('Create my private address', 2500);
    await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);
    await click('Copy: Address for your calendar app', 500);
    const address = await page.evaluate(() => navigator.clipboard.readText());
    await shot('address');
    await click('I have copied it');
    sql(`insert into tasks (id, workspace_id, created_by, title, due_on, due_at, time_zone) select gen_random_uuid(), '${workspace}', account_id, 'Call the printer', current_date + 2, '15:00', 'Europe/London' from memberships where workspace_id = '${workspace}'`);
    // The function that Supabase runs, as a calendar app would ask it.
    const file = await fetch(address);
    same(file.headers.get('content-type'), 'text/calendar; charset=utf-8', 'a calendar file');
    same((await file.text()).includes('SUMMARY:Call the printer'), true, 'with the task');
    await open('/settings/calendar');
    await shot('read');
    await click('Make a new address');
    await page.getByRole('button', { name: 'Make a new address', exact: true }).last().click();
    await page.waitForTimeout(2500);
    same((await fetch(address)).status, 404, 'the old address is dead');
    await click('I have copied it');

    at('the calendar');
    await open('/calendar');
    await page.waitForTimeout(1500);
    await shot('calendar');

    at('what fails and what ends');
    there = false;
    await open('/settings/calendar');
    await click('Read now', 2500);
    await shot('gone');
    same(count("label = 'Family' and deleted_at is null"), 3, 'known times stay blocked');
    await click('Remove');
    await page.getByRole('button', { name: 'Remove', exact: true }).last().click();
    await page.waitForTimeout(2500);
    same(count("label = 'Family' and deleted_at is null"), 0, 'and go with the calendar');
  });
})().finally(() => {
  worker.kill();
  elsewhere.close();
});
