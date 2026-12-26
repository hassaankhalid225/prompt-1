// Runs programs for the deployment. A dry run only says what would run.
const { spawnSync } = require('child_process');
const path = require('path');

const root = path.join(__dirname, '../..');
const supabase = ['--yes', 'supabase@3.8.0'];

module.exports = ({ dry, env }) => {
  const run = (program, args, { cwd = root, extra = {}, quiet = false } = {}) => {
    if (dry) return void console.log(`  would run: ${program} ${args.join(' ')}`);
    // Only what the program needs: the settings themselves never go to every program.
    const done = spawnSync(program, args, { cwd, env: { ...process.env, SERVER_ENV: '', ...extra }, stdio: quiet ? ['ignore', 'pipe', 'inherit'] : 'inherit' });
    if (done.status !== 0) throw new Error(`${path.basename(program)} ${args.slice(0, 4).join(' ')} ended with ${done.status ?? done.error?.code}`);
    return done.stdout?.toString();
  };
  return { run, onServer: (args, more = {}) => run('npx', [...supabase, ...args], { ...more, extra: { SUPABASE_ACCESS_TOKEN: env.SUPABASE_ACCESS_TOKEN, ...more.extra } }) };
};
