// The parts that the walks share: a small web server, a browser with a new account, and
// ways to press and fill.
const { chromium } = require('playwright');
const { execSync } = require('child_process');
const fs = require('fs');
const http = require('http');
const path = require('path');

const [root, pictures] = process.argv.slice(2);
const mailbox = 'http://127.0.0.1:54324';
const types = {
  '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.mjs': 'text/javascript', '.wasm': 'application/wasm',
  '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf',
};

fs.writeFileSync(path.join(root, 'public/server.js'),
  `window.tapishServer = { url: "${process.env.URL}", key: "${process.env.KEY}" };\n`);
// The rules of the real host: which page answers an address, and the headers, so that a page that
// they would break fails here first.
const host = JSON.parse(fs.readFileSync(path.join(root, 'vercel.json'), 'utf8'));
const rule = (source) => new RegExp(`^${source.replace(/:\w+\*/g, '.*').replace(/:\w+/g, '[^/]+')}$`);
const server = http.createServer((ask, answer) => {
  const at = decodeURIComponent(ask.url.split('?')[0]);
  let file = path.join(root, at);
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    const to = host.rewrites.find((r) => r.destination.startsWith('/') && rule(r.source).test(at));
    if (!to) return answer.writeHead(404).end();
    file = path.join(root, to.destination);
  }
  const headers = { 'content-type': types[path.extname(file)] || 'application/octet-stream' };
  for (const h of host.headers.filter((r) => rule(r.source).test(at))) {
    for (const { key, value } of h.headers) headers[key] = value.replace("connect-src 'self'", `connect-src 'self' ${process.env.URL} ${process.env.URL.replace('http', 'ws')}`);
  }
  answer.writeHead(200, headers);
  fs.createReadStream(file).pipe(answer);
});

const sql = (query) => execSync('docker exec -i supabase_db_tapish psql -U postgres -At', { input: query }).toString().trim();

async function code(to) {
  for (let i = 0; i < 40; i++) {
    const found = await (await fetch(`${mailbox}/api/v1/search?query=to:${to}`)).json();
    // The mailbox also finds longer addresses that end with this one.
    const own = found.messages.find((m) => m.To.some((x) => x.Address === to));
    if (own) return own.Subject.match(/\d{6}/)[0];
    await new Promise((done) => setTimeout(done, 300));
  }
  throw new Error('no email with a code');
}

/** Makes an account for a new person and hands a browser with it to [steps]. [options] are for starting the browser. */
module.exports = async (steps, options = {}) => {
  await new Promise((done) => server.listen(Number(process.env.PORT || 0), done));
  const site = `http://localhost:${server.address().port}`;
  const browser = await chromium.launch(options);
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 2, locale: 'en-GB', timezoneId: 'Europe/London' });
  const page = await context.newPage();
  const client = await context.newPage();
  await page.bringToFront();
  let step = '';
  let n = 0;
  const errors = [];
  const listen = (p) => {
    p.on('pageerror', (e) => errors.push(e.stack || e.message));
    p.on('console', (m) => { if (/Content Security Policy/.test(m.text())) errors.push(m.text()); });
  };
  [page, client].forEach(listen);

  // What a person can do on a page.
  // With AXE=<file of axe-core> the public pages are checked for people who use other ways to see and press.
  const look = async (page, name) => {
    if (!process.env.AXE || await page.locator('flt-glass-pane, flutter-view').count()) return;
    if (!await page.evaluate(() => !!window.axe)) await page.evaluate(require('fs').readFileSync(process.env.AXE, 'utf8'));
    const { violations } = await page.evaluate(() => window.axe.run({ runOnly: ['wcag2a', 'wcag2aa', 'wcag21a', 'wcag21aa', 'wcag22aa', 'best-practice'] }));
    console.log(`axe ${name}: ${violations.length} found`);
    for (const v of violations) console.log(`  AXE ${name} ${v.impact} ${v.id}: ${v.nodes.map((x) => x.target.join(' ')).slice(0, 4).join(' | ')}`);
  };
  const hands = (page) => {
    const shot = async (name, of = page) => { if (of === page) await look(page, name); if (pictures) await of.screenshot({ path: path.join(pictures, `${++n}-${name}.png`) }); };
    const button = (name) => page.getByRole('button', { name, exact: typeof name === 'string' }).last();
    const click = async (name, wait = 900) => {
      step = `press ${name}`;
      await button(name).click({ timeout: 9000 });
      await page.waitForTimeout(wait);
    };
    const fill = async (name, text) => {
      step = `fill ${name}`;
      await page.getByRole('textbox', { name, exact: typeof name === 'string' }).first().click({ timeout: 9000 });
      await page.waitForTimeout(350);
      await page.keyboard.press('Control+A');
      await page.keyboard.type(text);
      await page.waitForTimeout(200);
    };
    const open = async (at) => {
      step = `open ${at}`;
      await page.goto(site + at);
      await page.waitForTimeout(3000);
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await page.waitForTimeout(500);
    };
    return { page, shot, button, click, fill, open };
  };
  const { shot, button, click, fill, open } = hands(page);
  const same = (got, wanted, what) => {
    if (got !== wanted) throw new Error(`${what}: ${got}, not ${wanted}`);
    console.log(`ok: ${what}`);
  };

  /** Makes an account, from the page to create one or from a page that leads there. */
  const join = async ({ page, open, fill, click }, from, email) => {
    await open(from);
    if (from !== '/create-account') await click(/^Create an account/, 1500);
    await fill('Email', email);
    await fill('Password', 'a long password 1');
    await click('Create account', 1500);
    await fill('Code', await code(email));
    await page.waitForTimeout(3000);
  };
  /** Another person, in a browser of their own. */
  const another = async (options = {}) => {
    const theirs = await browser.newContext({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 2, locale: 'en-GB', timezoneId: 'Europe/London', ...options });
    const page = await theirs.newPage();
    listen(page);
    return hands(page);
  };

  try {
    const me = `mia${Date.now()}@example.com`;
    await join(hands(page), '/create-account', me);
    await fill('Your name', 'Mia Novak');
    await click('Skip setup', 2500);
    const workspace = sql(`select m.workspace_id from memberships m join auth.users u on u.id = m.account_id where u.email = '${me}'`);
    const at = (name) => { step = name; };
    await steps({ page, look, client, me, workspace, site, sql, open, click, fill, same, shot, button, at, join, another, code });
    if (errors.length) throw new Error(errors.join('\n'));
  } catch (e) {
    console.log(`FAILED at "${step}": ${e.message.slice(0, 600)}`);
    if (pictures) await page.screenshot({ path: path.join(pictures, 'failed.png') });
    process.exitCode = 1;
  }
  await browser.close();
  server.close();
};
