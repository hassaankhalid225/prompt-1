// Applies the migrations through the web API of Supabase, for places that reach no database port
// (such as a cloud session). It writes the same list as `supabase db push`, so both can take turns.
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '../..');
const quote = (value) => `'${String(value).replace(/'/g, "''")}'`;

/** The files of [folder] that are not in [known], in order. A gap means that something is wrong. */
function waiting(files, known) {
  const all = files.filter((f) => /^\d+_.+\.sql$/.test(f)).sort().map((file) => ({ file, version: file.split('_')[0], name: file.replace(/^\d+_|\.sql$/g, '') }));
  const strange = known.filter((v) => !all.some((m) => m.version === v));
  if (strange.length) throw new Error(`The server has migrations that are not here: ${strange.join(', ')}.`);
  const open = all.filter((m) => !known.includes(m.version));
  const last = [...known].sort().pop();
  if (last && open.some((m) => m.version < last)) throw new Error('A migration is older than the newest one on the server.');
  return open;
}

module.exports = ({ ref, token, dry }) => {
  const query = async (text) => {
    const answer = await fetch(`https://api.supabase.com/v1/projects/${ref}/database/query`, {
      method: 'POST', headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' }, body: JSON.stringify({ query: text }),
    });
    const words = await answer.text();
    if (!answer.ok) throw new Error(`The database answers ${answer.status}: ${words.slice(0, 600)}`);
    return words ? JSON.parse(words) : [];
  };
  const push = async () => {
    const list = await query("select to_regclass('supabase_migrations.schema_migrations') is not null as there");
    const known = list[0].there ? (await query('select version from supabase_migrations.schema_migrations')).map((r) => r.version) : [];
    const folder = path.join(root, 'supabase/migrations');
    const open = waiting(fs.readdirSync(folder), known);
    if (!open.length) return console.log('  nothing new');
    if (dry) return open.forEach((m) => console.log(`  would apply: ${m.file}`));
    if (!list[0].there) await query('create schema if not exists supabase_migrations; create table supabase_migrations.schema_migrations (version text not null primary key, statements text[], name text);');
    for (const m of open) {
      const text = fs.readFileSync(path.join(folder, m.file), 'utf8');
      // One transaction: a migration is there with its line in the list, or not at all.
      await query(`begin;\n${text}\n;reset all;\ninsert into supabase_migrations.schema_migrations (version, name, statements) values (${quote(m.version)}, ${quote(m.name)}, array[${quote(text)}]);\ncommit;`)
        .catch((problem) => { throw new Error(`${m.file}: ${problem.message}`); });
      console.log(`  applied ${m.file}`);
    }
  };
  return { query, push };
};
module.exports.waiting = waiting;
