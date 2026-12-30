// Puts everything online: database, functions, settings, web app. One command, the same for each server.
//
//   node tool/deploy.js staging|production <file with the settings> [--dry-run]
//   --only=database,functions,settings,web   to do a part
//   --no-backup                              for a server without data
//   --https                                  database through the web API, where its port cannot be reached
//
// The file is described in .env.example; the variable SERVER_ENV can hold its text instead.
// Order: check the keys, back up, database, functions, settings, web app, look if it runs. It stops at
// the first problem. Migrations only add, so the app of before goes on working with the new database.
const fs = require('fs');
const os = require('os');
const path = require('path');
const { spawnSync } = require('child_process');
const e = require('./server/env');

const args = process.argv.slice(2);
const flags = args.filter((a) => a.startsWith('--'));
const [name, file] = args.filter((a) => !a.startsWith('--'));
const dry = flags.includes('--dry-run');
const only = flags.find((f) => f.startsWith('--only='))?.slice(7).split(',');
const does = (part) => !only || only.includes(part);
if (!['staging', 'production'].includes(name)) throw new Error('Say which server: staging or production.');

const env = e.load(file);
const root = path.join(__dirname, '..');
const { run, onServer } = require('./server/run')({ dry, env });
const ref = e.project(env);
const to = `--remote=${ref}`;
if (!ref || !env.SUPABASE_ACCESS_TOKEN || !env.SITE_URL || !env.OWN_SECRET) throw new Error('SUPABASE_URL, SUPABASE_ACCESS_TOKEN, SITE_URL and OWN_SECRET are needed. See node tool/check_keys.js.');
if (name === 'production' && spawnSync('git', ['status', '--porcelain'], { cwd: root }).stdout.toString().trim() && !dry) throw new Error('There are changes that are not in Git. What is online must be findable.');

const work = fs.mkdtempSync(path.join(os.tmpdir(), 'deploy-'));
fs.chmodSync(work, 0o700);
const temp = (file, text) => {
  const at = path.join(work, file);
  fs.mkdirSync(path.dirname(at), { recursive: true });
  fs.writeFileSync(at, text, { mode: 0o600 });
  return at;
};
const say = (words) => console.log(`\n== ${words}`);

(async () => {
  say(`Tapish, ${name}: ${ref}`);
  if (!only) {
    say('The keys');
    const checked = spawnSync('node', ['tool/check_keys.js'], { cwd: root, env: { ...process.env, SERVER_ENV: Object.entries(env).map(([k, v]) => `${k}=${v}`).join('\n') }, stdio: 'inherit' });
    if (checked.status !== 0 && !dry) throw new Error('A key is wrong. Nothing was changed.');
  }
  if (does('database') && name === 'production' && !flags.includes('--no-backup')) {
    say('A backup before the change');
    run('bash', ['tool/backup.sh', to], { extra: { SUPABASE_ACCESS_TOKEN: env.SUPABASE_ACCESS_TOKEN, BACKUP_PASSWORD: env.BACKUP_PASSWORD } });
  }
  if (does('database')) {
    say('The database');
    if (flags.includes('--https')) {
      const { push, query } = require('./server/push')({ ref, token: env.SUPABASE_ACCESS_TOKEN, dry });
      await push();
      if (!dry) await query(e.rowsSql(env));
    } else {
      onServer(['db', 'push', to, '--yes']);
      onServer(['db', 'query', to, '--yes', '--file', temp('rows.sql', e.rowsSql(env))]);
    }
  }
  if (does('functions')) {
    say('The functions');
    const secrets = Object.entries(e.pick(env, e.forFunctions)).map(([k, v]) => `${k}=${/^[\w./:@,+=-]*$/.test(v) ? v : `'${v}'`}`).join('\n');
    onServer(['secrets', 'set', to, '--env-file', temp('functions.env', `${secrets}\n`), '--yes']);
    onServer(['functions', 'deploy', to, '--use-api', '--yes']);
    if (env.TELEGRAM_BOT_TOKEN && !dry) {
      const a = await fetch(`https://api.telegram.org/bot${env.TELEGRAM_BOT_TOKEN}/setWebhook`, { method: 'POST', body: new URLSearchParams({ url: `${env.SUPABASE_URL}/functions/v1/alerts/telegram`, secret_token: env.TELEGRAM_WEBHOOK_SECRET }) });
      if (!a.ok) throw new Error(`Telegram answers ${a.status} to the address of the server.`);
    }
  }
  if (does('settings')) {
    say('The sign-in');
    const config = e.hosted(e.jsonc(fs.readFileSync(path.join(root, 'supabase/config.jsonc'), 'utf8')), env);
    temp('supabase/config.jsonc', JSON.stringify(config, null, 2));
    fs.cpSync(path.join(root, 'supabase/templates'), path.join(work, 'supabase/templates'), { recursive: true });
    onServer(['config', 'push', to, '--yes'], { cwd: work, extra: e.pick(env, ['RESEND_API_KEY', 'GOOGLE_CLIENT_SECRET', 'APPLE_CLIENT_SECRET']) });
  }
  if (does('web')) {
    say('The web app');
    const project = env.VERCEL_PROJECT || (name === 'production' ? 'tapish' : 'tapish-staging');
    run('bash', ['app/tool/deploy_web.sh', ...e.defines(env, e.forWeb)], { extra: { VERCEL_TOKEN: env.VERCEL_TOKEN, VERCEL_PROJECT: project } });
  }
  say('Does it run?');
  run('node', ['tool/watch.js'], { extra: { WATCH_SITE: env.SITE_URL, WATCH_SERVER: env.SUPABASE_URL, WATCH_KEY: env.SUPABASE_PUBLISHABLE_KEY, WATCH_WAIT: '180' } });
  say(dry ? 'Nothing was changed.' : 'Online.');
})().catch((problem) => {
  console.error(`\nStopped: ${problem.message}`);
  process.exitCode = 1;
}).finally(() => fs.rmSync(work, { recursive: true, force: true }));
