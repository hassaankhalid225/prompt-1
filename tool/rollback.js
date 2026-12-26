// Goes back to the version before, with one command. For when a new version does harm.
//
//   node tool/rollback.js staging|production <file with the settings> [--dry-run]
//
// The web app goes back at once (Vercel keeps the last one), then the functions of the same version.
// The database stays: migrations only add, so the version before works with it. If data was damaged,
// restore a backup (docs/OPERATIONS.md).
const fs = require('fs');
const os = require('os');
const path = require('path');
const e = require('./server/env');

const args = process.argv.slice(2);
const dry = args.includes('--dry-run');
const [name, file] = args.filter((a) => !a.startsWith('--'));
if (!['staging', 'production'].includes(name)) throw new Error('Say which server: staging or production.');
const env = e.load(file);
const { run, onServer } = require('./server/run')({ dry, env });
const project = env.VERCEL_PROJECT || (name === 'production' ? 'tapish' : 'tapish-staging');
const vercel = { VERCEL_TOKEN: env.VERCEL_TOKEN, VERCEL_TELEMETRY_DISABLED: '1' };
const live = async () => (await (await fetch(`${env.SITE_URL}/build.json?${Date.now()}`, { cache: 'no-store' })).json()).commit;

(async () => {
  const work = fs.mkdtempSync(path.join(os.tmpdir(), 'rollback-'));
  const before = dry ? 'the live version' : await live();
  console.log(`Online now: ${before}`);
  run('npx', ['--yes', 'vercel@latest', 'link', '--yes', '--project', project], { cwd: work, extra: vercel });
  run('npx', ['--yes', 'vercel@latest', 'rollback', '--yes'], { cwd: work, extra: vercel });
  let now = before;
  for (let n = 0; now === before && n < 24 && !dry; n++) {
    await new Promise((r) => setTimeout(r, 5000));
    now = await live();
  }
  if (now === before && !dry) throw new Error('The web app did not change. There may be no version before this one.');
  if (!dry && !/^[0-9a-f]{40}$/.test(now)) throw new Error('The web app is back. Its version is unknown, so the functions were left as they are.');
  console.log(`The web app is back at: ${dry ? 'the version before' : now}`);
  const tree = path.join(work, 'tree');
  run('git', ['worktree', 'add', '--detach', tree, dry ? '<commit>' : now]);
  try {
    onServer(['functions', 'deploy', `--remote=${e.project(env)}`, '--use-api', '--yes'], { cwd: dry ? work : tree });
  } finally {
    run('git', ['worktree', 'remove', '--force', tree]);
  }
  run('node', ['tool/watch.js'], { extra: { WATCH_SITE: env.SITE_URL, WATCH_SERVER: env.SUPABASE_URL, WATCH_KEY: env.SUPABASE_PUBLISHABLE_KEY, WATCH_WAIT: '60' } });
  console.log(dry ? 'Nothing was changed.' : 'The version before is online again.');
})().catch((problem) => {
  console.error(`Stopped: ${problem.message}`);
  process.exitCode = 1;
});
