// Another program works with a workspace, on the running local Supabase: a key made in the app,
// leads and clients through the API, and an address that is told what happens. Built and started
// like journey.js, also with SERVICE (the secret key that "supabase status" shows). It starts the
// function "api" by itself, because only here may that function send to this machine. The receiving
// address is https://127.0.0.1, so port 443 must be free.
const { execFileSync, spawn } = require('child_process');
const crypto = require('crypto');
const fs = require('fs');
const https = require('https');
const os = require('os');
const path = require('path');
const walk = require('./walk');

const folder = fs.mkdtempSync(path.join(os.tmpdir(), 'program-'));
const [pem, keyFile] = ['cert.pem', 'key.pem'].map((name) => path.join(folder, name));
execFileSync('openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '2', '-subj', '/CN=127.0.0.1', '-addext', 'subjectAltName=IP:127.0.0.1',
  '-addext', 'basicConstraints=critical,CA:FALSE', '-keyout', keyFile, '-out', pem], { stdio: 'ignore' });
const got = [];
let answer = 200;
const receiver = https.createServer({ cert: fs.readFileSync(pem), key: fs.readFileSync(keyFile) }, (ask, reply) => {
  let body = '';
  ask.on('data', (part) => body += part).on('end', () => {
    got.push({ headers: ask.headers, text: body, body: JSON.parse(body) });
    reply.writeHead(answer).end(answer === 200 ? 'thanks' : 'not now');
  });
});
const worker = spawn('deno', ['run', '-A', 'index.ts'], {
  cwd: path.join(__dirname, '../functions/api'), stdio: ['ignore', 'ignore', 'inherit'],
  env: { ...process.env, API_PORT: '8005', SUPABASE_URL: process.env.URL, SUPABASE_SERVICE_ROLE_KEY: process.env.SERVICE, MAIL_WORKER_SECRET: 'walk', WEBHOOKS_TO_THIS_MACHINE: 'true', DENO_CERT: pem },
});
const api = 'http://127.0.0.1:8005/api';

(async () => {
  await new Promise((done) => receiver.listen(443, '127.0.0.1', done));
  await walk(async ({ page, workspace, sql, open, click, fill, same, shot, at, me, code }) => {
    sql(`update entitlements set paid_plan = 'pro', state = 'active', access_until = now() + interval '30 days' where workspace_id = '${workspace}'`);
    sql(`update workspaces set name = 'Northlight Studio' where id = '${workspace}'`);
    const send = () => fetch(`${api}/work`, { method: 'POST', headers: { 'x-worker-secret': 'walk' } });
    // The API sends by itself after a new record, so a message may be on its way already.
    const last = async (event, tries = 1) => {
      for (let i = 0; i < 40; i++) {
        const found = got.filter((g) => g.body.event === event);
        if (found.length >= tries) return found.at(-1);
        await page.waitForTimeout(200);
      }
      throw new Error(`${event} did not arrive`);
    };
    const signedBy = (g, secret) => {
      const [time, ...marks] = g.headers['tapish-signature'].split(',');
      const mark = crypto.createHmac('sha256', secret).update(`${time.slice(2)}.${g.text}`).digest('hex');
      return marks.includes(`v1=${mark}`);
    };
    await page.context().grantPermissions(['clipboard-read', 'clipboard-write']);
    const copied = async (name) => {
      await click(`Copy: ${name}`, 500);
      return page.evaluate(() => navigator.clipboard.readText());
    };
    // Each confirmation has its own code; the mail arrives a moment later.
    const confirm = async (name) => {
      // Such a mail may only be asked for once in a while.
      sql(`update auth.users set recovery_sent_at = now() - interval '5 minutes' where email = '${me}'`);
      await click(name);
      at('the code for a sensitive change');
      await page.waitForTimeout(2500);
      await fill('Code', await code(me));
      const go = page.getByRole('button', { name: 'Continue', exact: true });
      if (await go.count()) await go.last().click().catch(() => {});
      await page.waitForTimeout(2500);
    };
    await open('/settings/api');
    await click('New key');
    await fill('Name', 'Zapier');
    for (const right of ['Read', 'Add and change leads', 'Add and change clients']) await page.getByRole('checkbox', { name: right, exact: true }).click();
    await shot('new-key');
    await confirm('Create key');
    const key = await copied('Key');
    same(/^tap_live_[0-9a-f]{32}$/.test(key), true, 'a key is made');
    await shot('key-once');
    await click('I have copied it');
    same(await page.getByRole('button', { name: 'Copy: Key', exact: true }).count(), 0, 'the key is shown once');
    const ask = async (method, at, body, more = {}) => {
      const reply = await fetch(`${api}/v1/${at}`, { method, body: body && JSON.stringify(body), headers: { authorization: `Bearer ${key}`, 'idempotency-key': crypto.randomUUID(), ...more } });
      return { code: reply.status, ...await reply.json() };
    };

    await open('/settings/api/webhooks/new');
    await fill('Address', 'https://127.0.0.1/hook');
    await fill('What it is for', 'Our books');
    const tick = (event) => page.getByRole('checkbox', { name: event, exact: true }).click();
    await tick('A lead arrives or is added');
    await tick('A lead changes its stage');
    // What is far below is only there once it is near.
    const down = async () => {
      await page.mouse.move(900, 600);
      await page.mouse.wheel(0, 900);
      await page.waitForTimeout(800);
    };
    await down();
    await tick('A client is added');
    await confirm('Create endpoint');
    const secret = await copied('Signing secret');
    await click('I have copied it', 1500);
    await down();
    await click('Send a test', 1500);
    await send();
    same((await last('test.ping')).headers['tapish-event'], 'test.ping', 'a test arrives');
    same(signedBy(await last('test.ping'), secret), true, 'with the signature of the secret');
    same(signedBy(await last('test.ping'), 'whsec_wrong'), false, 'and no other');

    at('a program adds a lead');
    const once = crypto.randomUUID();
    const lead = await ask('POST', 'leads', { title: 'Website redesign', description: 'We need a new shop by March.', client_name: 'Dana Ortiz', budget_min: '3000', currency: 'USD' }, { 'idempotency-key': once });
    same(lead.code, 201, 'a lead is made');
    same((await ask('POST', 'leads', { title: 'Website redesign' }, { 'idempotency-key': once })).id, lead.id, 'and only once');
    await send();
    same((await last('lead.created')).body.data.id, lead.id, 'the address is told of it');
    answer = 503;
    same((await ask('PATCH', `leads/${lead.id}`, { stage: 'Contacted' })).stage, 'Contacted', 'its stage moves');
    await send();
    same(sql(`select d.state || d.tries || d.code from private.deliveries d join endpoints e on e.id = d.endpoint_id where e.workspace_id = '${workspace}' and event = 'lead.stage_changed'`), 'waiting1503', 'a failure is tried again');
    answer = 200;
    sql(`update private.deliveries set next_at = now() where state = 'waiting'`);
    await send();
    same((await last('lead.stage_changed', 2)).body.data.stage, 'Contacted', 'and arrives then');
    same((await ask('POST', 'clients', { name: 'Orchard', country: 'DE' })).code, 201, 'a client');
    same((await ask('GET', 'leads?limit=1')).data.length, 1, 'a list');
    same((await ask('GET', 'leads', undefined, { authorization: 'Bearer tap_live_wrong' })).error, 'key_unknown', 'a wrong key');
    await send();

    await page.reload();
    await page.waitForTimeout(3000);
    await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
    await page.waitForTimeout(600);
    await shot('endpoint');
    await down();
    await down();
    await shot('log');
    await click(/^A lead changes its stage[^]*Arrived/);
    await down();
    await shot('delivery');
    await open('/settings/api');
    await shot('keys');
    await open(`/leads/${lead.id}`);
    same(await page.getByText('Website redesign').count() > 0, true, 'the lead stands in the app');
    await shot('lead');

    await open('/settings/api');
    await click('Revoke', 1500);
    await click('Revoke key', 2000);
    same((await ask('GET', 'leads')).error, 'key_revoked', 'a revoked key does nothing');
  });
  worker.kill();
  receiver.close();
  fs.rmSync(folder, { recursive: true });
})();
