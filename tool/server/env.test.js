const test = require('node:test');
const assert = require('node:assert');
const fs = require('fs');
const path = require('path');
const e = require('./env');

const root = path.join(__dirname, '../..');
const secret = 'a-long-line-of-letters-0123456789';

test('reads names, quotes, comments and empty lines', () => {
  assert.deepEqual(e.parse('# x\nA=1\n B = "two words" \nC=\nexport D=\'{"a":"b"}\'\r\nE=a=b\n'), { A: '1', B: 'two words', D: '{"a":"b"}', E: 'a=b' });
});

test('makes the same words from one secret each time, and keeps what is given', () => {
  const a = e.complete({ OWN_SECRET: secret });
  assert.deepEqual(a, e.complete({ OWN_SECRET: secret }));
  assert.notEqual(a.MAIL_WORKER_SECRET, a.MAIL_INBOUND_SECRET);
  assert.equal(e.complete({ OWN_SECRET: secret, MAIL_WORKER_SECRET: 'mine' }).MAIL_WORKER_SECRET, 'mine');
  assert.throws(() => e.complete({ OWN_SECRET: 'short' }));
});

test('the push keys belong together', async () => {
  const { VAPID_PUBLIC_KEY: pub, VAPID_PRIVATE_KEY: d } = e.complete({ OWN_SECRET: secret });
  const point = Buffer.from(pub, 'base64url');
  assert.equal(point.length, 65);
  const jwk = { kty: 'EC', crv: 'P-256', x: point.subarray(1, 33).toString('base64url'), y: point.subarray(33).toString('base64url') };
  const curve = { name: 'ECDSA', namedCurve: 'P-256' };
  const how = { name: 'ECDSA', hash: 'SHA-256' };
  const words = Buffer.from('x');
  const signed = await crypto.subtle.sign(how, await crypto.subtle.importKey('jwk', { ...jwk, d }, curve, false, ['sign']), words);
  assert.ok(await crypto.subtle.verify(how, await crypto.subtle.importKey('jwk', jwk, curve, false, ['verify']), signed, words));
});

test('every name in .env.example is used, and every name the server asks for is there', () => {
  const example = fs.readFileSync(path.join(root, '.env.example'), 'utf8');
  const named = new Set([...example.matchAll(/^([A-Z][A-Z0-9_]*)=/gm)].map((m) => m[1]));
  const tests = ['BILLING_SIMULATED', 'STORE_SIMULATED']; // never on a server
  const tools = ['OWN_SECRET', 'SUPABASE_ACCESS_TOKEN', 'SUPABASE_PLAN', 'VERCEL_TOKEN', 'VERCEL_PROJECT', 'BACKUP_PASSWORD', 'GOOGLE_CLIENT_ID', 'GOOGLE_CLIENT_SECRET', 'APPLE_CLIENT_ID', 'APPLE_CLIENT_SECRET'];
  assert.deepEqual([...named].sort(), [...new Set([...e.forFunctions, ...e.forPhones, ...tests, ...tools])].sort());
});

test('the rows are safe SQL', () => {
  const env = e.complete({ OWN_SECRET: secret, SUPABASE_URL: 'https://abcdefghijklmnopqrst.supabase.co/', SITE_URL: "https://o'app.example/" });
  assert.equal(e.project(env), 'abcdefghijklmnopqrst');
  assert.match(e.rowsSql(env), /'https:\/\/o''app\.example'/);
  assert.equal(e.rows(env).alerts_worker_url, 'https://abcdefghijklmnopqrst.supabase.co/functions/v1/alerts/work');
  assert.equal(e.rows(env).mail_domain, undefined);
});

test('the sign-in of a hosted project gets the real addresses and no secret in the file', () => {
  const config = e.jsonc(fs.readFileSync(path.join(root, 'supabase/config.jsonc'), 'utf8'));
  const c = e.hosted(config, { SITE_URL: 'https://app.example', RESEND_API_KEY: 're_secret', MAIL_DOMAIN: 'mail.example', GOOGLE_CLIENT_ID: 'id', GOOGLE_CLIENT_SECRET: 'hidden' });
  assert.equal(c.auth.site_url, 'https://app.example');
  assert.ok(c.auth.additional_redirect_urls.includes('app.tapish://auth/return'));
  assert.equal(c.auth.external.google.enabled, true);
  assert.equal(c.auth.external.apple, undefined);
  assert.doesNotMatch(JSON.stringify(c), /re_secret|hidden/);
  assert.equal(config.auth.site_url, 'http://localhost:8123');
  assert.ok(c.auth.email.template);
  assert.ok(c.auth.sessions);
  assert.equal(e.hosted(config, { SUPABASE_PLAN: 'free' }).auth.sessions, undefined);
  assert.equal(e.hosted(config, { SITE_URL: 'https://app.example' }).auth.email.template, undefined);
});

test('migrations through the web API: only what is missing, in order, and no gaps', () => {
  const { waiting } = require('./push');
  const files = ['2_b.sql', '1_a.sql', '3_c.sql', 'notes.md'];
  assert.deepEqual(waiting(files, ['1']).map((m) => m.file), ['2_b.sql', '3_c.sql']);
  assert.throws(() => waiting(files, ['1', '3']), /older/);
  assert.throws(() => waiting(files, ['9']), /not here/);
});
