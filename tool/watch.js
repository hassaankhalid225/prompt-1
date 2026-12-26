// Looks from outside whether everything answers. GitHub runs it every 15 minutes
// (.github/workflows/watch.yml) and writes an email when it fails.
//
// WATCH_SITE, WATCH_SERVER, WATCH_KEY: addresses and the publishable key. WATCH_WAIT: seconds to go on
// trying, for the minutes after a deployment. WATCH_WEBSITE: the public website, if there is one.
const { WATCH_SITE: site, WATCH_SERVER: server, WATCH_KEY: key, WATCH_WEBSITE: website, WATCH_WAIT: wait = '20' } = process.env;
const functions = ['ai', 'mail', 'papers', 'billing', 'leads', 'api', 'alerts', 'calendar'];

const ask = async (url, more = {}) => fetch(url, { signal: AbortSignal.timeout(15000), cache: 'no-store', ...more });
async function look() {
  const bad = [];
  const need = async (what, question) => {
    try { const wrong = await question(); if (wrong) bad.push(`${what}: ${wrong}`); } catch (e) { bad.push(`${what}: ${e.name === 'TimeoutError' ? 'no answer in 15 seconds' : e.cause?.code || e.message}`); }
  };
  const page = (what, url, part) => need(what, async () => {
    const a = await ask(url);
    return a.status !== 200 ? `answers ${a.status}` : (await a.text()).includes(part) ? null : 'shows something else';
  });
  if (site) await page('web app', `${site}/`, 'flutter_bootstrap.js');
  if (site) await page('pages for clients', `${site}/p/watch`, 'paper.js');
  if (website) await page('website', `${website}/`, 'Tapish');
  if (server) {
    await need('sign-in', async () => { const a = await ask(`${server}/auth/v1/health`, { headers: { apikey: key } }); return a.status === 200 ? null : `answers ${a.status}`; });
    await need('database', async () => {
      const a = await ask(`${server}/rest/v1/rpc/service_state`, { method: 'POST', headers: { apikey: key, 'content-type': 'application/json' }, body: '{}' });
      if (a.status !== 200) return `answers ${a.status}`;
      const state = await a.json();
      return state.ok ? null : `behind with ${state.late.join(', ')}`;
    });
    await Promise.all(functions.map((name) => need(`function ${name}`, async () => {
      // Without a key each of them says no. What matters is that it says something.
      const a = await ask(`${server}/functions/v1/${name}`, { method: 'POST', body: '{}' });
      return a.status >= 500 ? `answers ${a.status}` : null;
    })));
  }
  return bad;
}

(async () => {
  if (!site && !server) return console.log('Nothing to watch yet: WATCH_SITE and WATCH_SERVER are empty.');
  const until = Date.now() + Number(wait) * 1000;
  let bad = await look();
  while (bad.length && Date.now() < until) {
    await new Promise((r) => setTimeout(r, 10000));
    bad = await look();
  }
  console.log(bad.length ? `Problems:\n- ${bad.join('\n- ')}` : 'Everything answers.');
  process.exitCode = bad.length ? 1 : 0;
})();
