// Asks each service whether its key works, and prints: connected, missing or wrong.
//
//   node tool/check_keys.js .env.production        or with the text in SERVER_ENV
//
// It only reads. It sends no email, spends no money and prints no key.
const crypto = require('crypto');
const { load, project } = require('./server/env');

const env = load(process.argv[2]);
const has = (...names) => names.every((n) => env[n]);
const get = async (url, headers = {}, more = {}) => {
  const answer = await fetch(url, { headers: { 'user-agent': 'key-check', ...headers }, redirect: 'manual', signal: AbortSignal.timeout(15000), ...more });
  const words = await answer.text();
  let body = null;
  try { body = JSON.parse(words); } catch { /* not JSON */ }
  return { status: answer.status, body };
};
const bearer = (key) => ({ authorization: `Bearer ${key}` });
const form = (values) => ({ method: 'POST', body: new URLSearchParams(values) });
const ok = (note = '') => ({ state: 'connected', note });
const wrong = (note) => ({ state: 'wrong', note });
const shape = (value, pattern, note) => (pattern.test(value) ? ok('the form is right; it cannot be tried from here') : wrong(note));

// name, the values it needs, what is off without it, whether a server needs it, the question
const checks = [
  ['Own secret', ['OWN_SECRET'], 'the parts of the server cannot trust each other', true, async () => ok()],
  ['Supabase, public', ['SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY'], 'the app has the demo only', true, async () => {
    if (!project(env)) return wrong('SUPABASE_URL must look like https://abcdefghijklmnopqrst.supabase.co');
    if (/^sb_secret_|service_role/.test(env.SUPABASE_PUBLISHABLE_KEY)) return wrong('this is the secret key. Take the publishable one, and make a new secret key');
    const a = await get(`${env.SUPABASE_URL}/auth/v1/settings`, { apikey: env.SUPABASE_PUBLISHABLE_KEY });
    if (a.status !== 200) return wrong(`Supabase answers ${a.status}`);
    const state = await get(`${env.SUPABASE_URL}/rest/v1/rpc/service_state`, { apikey: env.SUPABASE_PUBLISHABLE_KEY, 'content-type': 'application/json' }, { method: 'POST', body: '{}' });
    return ok(state.status !== 200 ? 'the tables are not there yet: run the deployment' : state.body.ok ? 'the server runs' : `behind: ${state.body.late.join(', ')}`);
  }],
  ['Supabase, access token', ['SUPABASE_ACCESS_TOKEN'], 'nothing can be put on the server', true, async () => {
    const a = await get(`https://api.supabase.com/v1/projects/${project(env)}`, bearer(env.SUPABASE_ACCESS_TOKEN));
    return a.status === 200 ? ok() : wrong(a.status === 404 ? 'the token is of an account that does not see this project' : `Supabase answers ${a.status}`);
  }],
  ['Vercel', ['VERCEL_TOKEN'], 'the website cannot be put online', true, async () => {
    const a = await get('https://api.vercel.com/v2/user', bearer(env.VERCEL_TOKEN));
    return a.status === 200 ? ok() : wrong(`Vercel answers ${a.status}`);
  }],
  ['Address of the app', ['SITE_URL'], 'no document and no email with a link can be sent', true, async () => {
    if (!/^https:\/\/[^/]+$/.test(env.SITE_URL)) return wrong('it must start with https:// and have nothing after the name');
    const a = await get(env.SITE_URL);
    return a.status === 200 ? ok() : wrong(`the address answers ${a.status}`);
  }],
  ['Email (Resend)', ['RESEND_API_KEY', 'MAIL_DOMAIN'], 'no email leaves the server, sign-in codes included', true, async () => {
    const a = await get('https://api.resend.com/domains', bearer(env.RESEND_API_KEY));
    if (a.body?.name === 'restricted_api_key') return ok('the key may only send, so the domain cannot be looked up');
    if (a.status !== 200) return wrong(`Resend answers ${a.status}`);
    const mine = a.body.data?.find((d) => d.name === env.MAIL_DOMAIN);
    return !mine ? wrong(`${env.MAIL_DOMAIN} is not a domain in this Resend account`) : mine.status === 'verified' ? ok() : wrong(`${env.MAIL_DOMAIN} is not verified yet (${mine.status})`);
  }],
  ['Email reports (Resend webhook)', ['RESEND_WEBHOOK_SECRET'], 'emails that do not arrive are not noticed', true, async () => shape(env.RESEND_WEBHOOK_SECRET, /^whsec_/, 'it starts with whsec_')],
  ['Support address', ['SUPPORT_EMAIL'], 'complaints about emails reach nobody', true, async () => shape(env.SUPPORT_EMAIL, /^\S+@\S+\.\S+$/, 'this is not an email address')],
  ['Answers by email', ['MAIL_REPLY_DOMAIN'], 'answers of clients go only to your own mailbox, and forwarding leads is off', false, async () => ok('set the Cloudflare worker up as in supabase/email-worker/README.md')],
  ['AI (Anthropic)', ['ANTHROPIC_API_KEY'], 'drafts follow a fixed pattern, reading and the assistant are off', false, async () => {
    const a = await get('https://api.anthropic.com/v1/models?limit=1', { 'x-api-key': env.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01' });
    return a.status === 200 ? ok('credit is not shown here; see the console') : wrong(`Anthropic answers ${a.status}`);
  }],
  ['AI for tests (Grok)', ['GROK_API_KEY'], 'not needed: Claude is the AI of the product', false, async () => {
    const a = await get('https://api.x.ai/v1/models', bearer(env.GROK_API_KEY));
    return a.status !== 200 ? wrong(`xAI answers ${a.status}`) : ok(env.ANTHROPIC_API_KEY ? 'not used, because the key for Claude is there' : 'for tests only: the legal drafts name Anthropic');
  }],
  ['Payments on the web (Paddle)', ['PADDLE_API_KEY', 'PADDLE_WEBHOOK_SECRET', 'PADDLE_CLIENT_TOKEN', 'PADDLE_PRICE_PRO_MONTH', 'PADDLE_PRICE_PRO_YEAR', 'PADDLE_PRICE_TEAM_MONTH', 'PADDLE_PRICE_TEAM_YEAR'], 'nobody can buy on the web', false, async () => {
    const test = env.PADDLE_API_KEY.includes('_sdbx_');
    const expected = { PADDLE_PRICE_PRO_MONTH: ['1500', 'month'], PADDLE_PRICE_PRO_YEAR: ['14400', 'year'], PADDLE_PRICE_TEAM_MONTH: ['3900', 'month'], PADDLE_PRICE_TEAM_YEAR: ['37200', 'year'] };
    for (const [name, [amount, every]] of Object.entries(expected)) {
      const a = await get(`https://${test ? 'sandbox-' : ''}api.paddle.com/prices/${encodeURIComponent(env[name])}`, bearer(env.PADDLE_API_KEY));
      if (a.status === 401 || a.status === 403) return wrong(`Paddle answers ${a.status}`);
      if (a.status !== 200) return wrong(`${name} is not a price in this account`);
      const p = a.body.data;
      if (p.unit_price?.amount !== amount || p.unit_price?.currency_code !== 'USD' || p.billing_cycle?.interval !== every) return wrong(`${name} is not ${Number(amount) / 100} USD each ${every}`);
    }
    return ok(test ? 'test account: no real money' : 'real payments');
  }],
  ['Plans in the phone apps (RevenueCat)', ['REVENUECAT_WEBHOOK_SECRET', 'REVENUECAT_GOOGLE_KEY'], 'nobody can buy in the phone apps', false, async () => shape(env.REVENUECAT_GOOGLE_KEY, /^goog_/, 'REVENUECAT_GOOGLE_KEY starts with goog_')],
  ['Person check on forms (Turnstile)', ['TURNSTILE_SITE_KEY', 'TURNSTILE_SECRET_KEY'], 'forms use the other spam checks only', false, async () => {
    const a = await get('https://challenges.cloudflare.com/turnstile/v0/siteverify', {}, form({ secret: env.TURNSTILE_SECRET_KEY, response: 'key-check' }));
    return a.body?.['error-codes']?.includes('invalid-input-secret') ? wrong('Cloudflare does not know the secret key') : ok();
  }],
  ['Job boards', ['JOB_FEEDS_ENABLED'], 'the app shows nothing about job boards', false, async () => {
    const odd = env.JOB_FEEDS_ENABLED.split(',').map((x) => x.trim()).find((x) => !['jobicy', 'himalayas', 'remoteok'].includes(x));
    return odd ? wrong(`there is no board "${odd}"`) : ok();
  }],
  ['Push in browsers', ['VAPID_PUBLIC_KEY', 'VAPID_PRIVATE_KEY'], 'no push in browsers', false, async () => {
    const pair = crypto.createECDH('prime256v1');
    pair.setPrivateKey(env.VAPID_PRIVATE_KEY, 'base64url');
    return pair.getPublicKey('base64url') === env.VAPID_PUBLIC_KEY ? ok() : wrong('the two keys do not belong together');
  }],
  ['Push on phones (Firebase)', ['FIREBASE_SERVICE_ACCOUNT', 'FIREBASE_PROJECT_ID', 'FIREBASE_SENDER_ID', 'FIREBASE_ANDROID_APP_ID', 'FIREBASE_ANDROID_API_KEY'], 'no push on phones', false, async () => {
    const a = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT);
    if (a.project_id !== env.FIREBASE_PROJECT_ID) return wrong('the service account is of another project');
    const now = Math.floor(Date.now() / 1000);
    const part = (x) => Buffer.from(JSON.stringify(x)).toString('base64url');
    const words = `${part({ alg: 'RS256', typ: 'JWT' })}.${part({ iss: a.client_email, scope: 'https://www.googleapis.com/auth/firebase.messaging', aud: 'https://oauth2.googleapis.com/token', iat: now, exp: now + 600 })}`;
    const signed = crypto.createSign('RSA-SHA256').update(words).sign(a.private_key, 'base64url');
    const t = await get('https://oauth2.googleapis.com/token', {}, form({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${words}.${signed}` }));
    return t.status === 200 ? ok() : wrong(`Google answers ${t.status}`);
  }],
  ['Slack', ['SLACK_CLIENT_ID', 'SLACK_CLIENT_SECRET'], 'Slack is not offered', false, async () => {
    const a = await get('https://slack.com/api/oauth.v2.access', {}, form({ client_id: env.SLACK_CLIENT_ID, client_secret: env.SLACK_CLIENT_SECRET, code: 'key-check' }));
    return /client/.test(a.body?.error ?? 'client') ? wrong(`Slack answers ${a.body?.error}`) : ok();
  }],
  ['Telegram', ['TELEGRAM_BOT_TOKEN', 'TELEGRAM_BOT_NAME'], 'Telegram is not offered', false, async () => {
    const a = await get(`https://api.telegram.org/bot${env.TELEGRAM_BOT_TOKEN}/getMe`);
    if (!a.body?.ok) return wrong('Telegram does not know the token');
    return a.body.result.username === env.TELEGRAM_BOT_NAME ? ok() : wrong(`the name of the bot is ${a.body.result.username}`);
  }],
  ...['Google', 'Apple'].map((name) => [`Sign-in with ${name}`, [`${name.toUpperCase()}_CLIENT_ID`, `${name.toUpperCase()}_CLIENT_SECRET`], 'the button is not shown', false, async () => {
    const a = await get(`${env.SUPABASE_URL}/auth/v1/settings`, { apikey: env.SUPABASE_PUBLISHABLE_KEY });
    return a.body?.external?.[name.toLowerCase()] ? ok('switched on; try it once by hand') : ok('it is switched on with the next deployment');
  }]),
  ['Terms and privacy', ['LEGAL_SITE'], 'the app does not link to them; needed before people sign up', true, async () => {
    for (const page of ['terms', 'privacy']) {
      const a = await get(`${env.LEGAL_SITE}/${page}`);
      if (a.status !== 200) return wrong(`${env.LEGAL_SITE}/${page} answers ${a.status}`);
    }
    return ok();
  }],
];

(async () => {
  const results = await Promise.all(checks.map(async ([name, needs, without, wanted, ask]) => {
    const gone = needs.filter((n) => !env[n]);
    if (gone.length === needs.length) return { name, state: 'missing', wanted, note: without };
    if (!has(...needs)) return { name, state: 'wrong', wanted, note: `these are missing: ${gone.join(', ')}` };
    try { return { name, wanted, ...(await ask()) }; } catch (e) {
      return { name, state: 'wrong', wanted, note: e.name === 'TimeoutError' ? 'no answer' : e.cause?.code || (e instanceof SyntaxError ? 'the value is not whole' : e.message) };
    }
  }));
  const mark = { connected: '✓', missing: '–', wrong: '✗' };
  const width = Math.max(...results.map((r) => r.name.length));
  for (const wanted of [true, false]) {
    console.log(wanted ? '\nNeeded for real customers' : '\nCan come later');
    for (const r of results.filter((x) => x.wanted === wanted)) console.log(`  ${mark[r.state]} ${r.name.padEnd(width)}  ${r.state.padEnd(9)}  ${r.state === 'missing' ? 'without it: ' : ''}${r.note}`);
  }
  const bad = results.filter((r) => r.state === 'wrong');
  console.log(`\n${results.filter((r) => r.state === 'connected').length} connected, ${results.filter((r) => r.state === 'missing').length} missing, ${bad.length} wrong.`);
  process.exitCode = bad.length ? 1 : 0;
})();
