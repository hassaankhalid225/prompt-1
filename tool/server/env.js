// The one list of settings of a server (the file described in .env.example), and what follows from it.
const crypto = require('crypto');
const fs = require('fs');

/** Lines NAME=value. A value may stand in quotes. */
function parse(text) {
  const out = {};
  for (const line of text.split(/\r?\n/)) {
    const m = /^\s*(?:export\s+)?([A-Z][A-Z0-9_]*)\s*=\s*(.*?)\s*$/.exec(line);
    if (!m) continue;
    const quoted = /^(['"])([\s\S]*)\1$/.exec(m[2]);
    const value = quoted ? quoted[2] : m[2];
    if (value) out[m[1]] = value;
  }
  return out;
}

// Words that only our own parts share are made from OWN_SECRET, so nobody has to invent or copy them.
// A value that stands in the list wins.
const made = ['MAIL_WORKER_SECRET', 'MAIL_INBOUND_SECRET', 'TELEGRAM_WEBHOOK_SECRET', 'BACKUP_PASSWORD'];
const from = (secret, name) => crypto.createHmac('sha256', secret).update(`tapish:${name}`).digest();

function complete(given) {
  const env = { ...given };
  if (env.OWN_SECRET) {
    if (env.OWN_SECRET.length < 24) throw new Error('OWN_SECRET is too short. Take at least 24 random letters and digits.');
    for (const name of made) env[name] ||= from(env.OWN_SECRET, name).toString('hex');
    if (!env.VAPID_PRIVATE_KEY) {
      // The keys for push in browsers: a point on the curve P-256.
      const pair = crypto.createECDH('prime256v1');
      pair.setPrivateKey(from(env.OWN_SECRET, 'VAPID'));
      env.VAPID_PRIVATE_KEY = pair.getPrivateKey('base64url');
      env.VAPID_PUBLIC_KEY = pair.getPublicKey('base64url');
    }
  }
  for (const name of ['SUPABASE_URL', 'SITE_URL', 'LEGAL_SITE']) if (env[name]) env[name] = env[name].replace(/\/+$/, '');
  return env;
}

function load(file) {
  if (file) return complete(parse(fs.readFileSync(file, 'utf8')));
  if (process.env.SERVER_ENV) return complete(parse(process.env.SERVER_ENV));
  throw new Error('No settings. Give the file as an argument, or its text in the variable SERVER_ENV.');
}

/** The id of the Supabase project, from its address. */
const project = (env) => /^https:\/\/([a-z]{20})\.supabase\.co$/.exec(env.SUPABASE_URL || '')?.[1];

// What the functions get. SUPABASE_... they have by themselves.
const forFunctions = ['ANTHROPIC_API_KEY', 'GROK_API_KEY', 'AI_STRONG_MODEL', 'AI_STRONG_MODEL_FALLBACK', 'AI_SMALL_MODEL', 'AI_STRONG_EFFORT', 'AI_SMALL_EFFORT',
  'RESEND_API_KEY', 'RESEND_WEBHOOK_SECRET', 'MAIL_DOMAIN', 'MAIL_REPLY_DOMAIN', 'MAIL_WORKER_SECRET', 'MAIL_INBOUND_SECRET', 'SITE_URL', 'SUPPORT_EMAIL',
  'PADDLE_API_KEY', 'PADDLE_WEBHOOK_SECRET', 'PADDLE_CLIENT_TOKEN', 'PADDLE_PRICE_PRO_MONTH', 'PADDLE_PRICE_PRO_YEAR', 'PADDLE_PRICE_TEAM_MONTH', 'PADDLE_PRICE_TEAM_YEAR', 'PAYMENT_PAGE_URL',
  'REVENUECAT_WEBHOOK_SECRET', 'STORES_SANDBOX', 'TURNSTILE_SITE_KEY', 'TURNSTILE_SECRET_KEY', 'JOB_FEEDS_ENABLED', 'HIMALAYAS_API_KEY',
  'VAPID_PUBLIC_KEY', 'VAPID_PRIVATE_KEY', 'FIREBASE_SERVICE_ACCOUNT', 'SLACK_CLIENT_ID', 'SLACK_CLIENT_SECRET', 'TELEGRAM_BOT_TOKEN', 'TELEGRAM_BOT_NAME', 'TELEGRAM_WEBHOOK_SECRET'];
// What is built into the app. All of it is public.
const forWeb = ['SUPABASE_URL', 'SUPABASE_PUBLISHABLE_KEY', 'LEGAL_SITE'];
const forPhones = [...forWeb, 'SITE_URL', 'REVENUECAT_APPLE_KEY', 'REVENUECAT_GOOGLE_KEY', 'FIREBASE_PROJECT_ID', 'FIREBASE_SENDER_ID',
  'FIREBASE_ANDROID_APP_ID', 'FIREBASE_ANDROID_API_KEY', 'FIREBASE_IOS_APP_ID', 'FIREBASE_IOS_API_KEY'];
const pick = (env, names) => Object.fromEntries(names.filter((n) => env[n]).map((n) => [n, env[n]]));
const defines = (env, names) => Object.entries(pick(env, names)).map(([k, v]) => `--dart-define=${k}=${v}`);

/** The rows of private.server_settings. */
function rows(env) {
  const at = `${env.SUPABASE_URL}/functions/v1`;
  return Object.fromEntries(Object.entries({
    site_url: env.SITE_URL,
    mail_domain: env.MAIL_DOMAIN,
    intake_domain: env.MAIL_REPLY_DOMAIN,
    mail_worker_secret: env.MAIL_WORKER_SECRET,
    mail_worker_url: `${at}/mail`,
    leads_worker_url: `${at}/leads`,
    api_worker_url: `${at}/api/work`,
    alerts_worker_url: `${at}/alerts/work`,
    calendar_worker_url: `${at}/calendar/work`,
  }).filter(([, v]) => v));
}
const text = (value) => `'${String(value).replace(/'/g, "''")}'`;
const rowsSql = (env) => `insert into private.server_settings (key, value) values\n  ${Object.entries(rows(env)).map(([k, v]) => `(${text(k)}, ${text(v)})`).join(',\n  ')}\non conflict (key) do update set value = excluded.value;\n`;

/** The settings of the sign-in for a hosted project, from supabase/config.jsonc. */
function hosted(config, env) {
  const c = structuredClone(config);
  c.auth.site_url = env.SITE_URL;
  c.auth.additional_redirect_urls = [`${env.SITE_URL}/auth/return`, 'app.tapish://auth/return'];
  if (env.RESEND_API_KEY && env.MAIL_DOMAIN) {
    c.auth.email.smtp = { enabled: true, host: 'smtp.resend.com', port: 465, user: 'resend', pass: 'env(RESEND_API_KEY)', admin_email: `hello@${env.MAIL_DOMAIN}`, sender_name: 'Tapish' };
  } else {
    // Supabase sends its own plain emails then, and refuses other texts or a higher limit.
    delete c.auth.email.template;
    delete c.auth.rate_limit.email_sent;
  }
  // Only Supabase Pro ends sessions that nobody uses.
  if (env.SUPABASE_PLAN === 'free') delete c.auth.sessions;
  for (const name of ['google', 'apple']) {
    const up = name.toUpperCase();
    if (env[`${up}_CLIENT_ID`] && env[`${up}_CLIENT_SECRET`]) {
      c.auth.external ||= {};
      c.auth.external[name] = { enabled: true, client_id: env[`${up}_CLIENT_ID`], secret: `env(${up}_CLIENT_SECRET)` };
    }
  }
  return c;
}

/** JSON with comments, as in config.jsonc. */
const jsonc = (words) => JSON.parse(words.replace(/"(?:\\.|[^"\\])*"|\/\/[^\n]*|\/\*[\s\S]*?\*\//g, (m) => (m[0] === '"' ? m : '')).replace(/,(\s*[}\]])/g, '$1'));

module.exports = { parse, complete, load, project, pick, defines, rows, rowsSql, hosted, jsonc, forFunctions, forWeb, forPhones };
