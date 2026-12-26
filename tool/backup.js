// tool/backup.sh with the settings of a server: node tool/backup.js <file with the settings>
const e = require('./server/env');

const env = e.load(process.argv[2]);
const ref = e.project(env);
if (!ref || !env.BACKUP_PASSWORD) throw new Error('SUPABASE_URL and OWN_SECRET are needed.');
require('./server/run')({ env }).run('bash', ['tool/backup.sh', `--remote=${ref}`], { extra: { SUPABASE_ACCESS_TOKEN: env.SUPABASE_ACCESS_TOKEN, BACKUP_PASSWORD: env.BACKUP_PASSWORD } });
