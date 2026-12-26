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
  '.html': 'text/html', '.css': 'text/css', '.js': 'text/javascript', '.wasm': 'application/wasm',
  '.json': 'application/json', '.svg': 'image/svg+xml', '.png': 'image/png', '.ttf': 'font/ttf', '.otf': 'font/otf',
};

fs.writeFileSync(path.join(root, 'public/server.js'),
  `window.tapishServer = { url: "${process.env.URL}", key: "${process.env.KEY}" };\n`);
const server = http.createServer((ask, answer) => {
  const at = decodeURIComponent(ask.url.split('?')[0]);
  let file = path.join(root, at);
  if (!file.startsWith(root) || !fs.existsSync(file) || fs.statSync(file).isDirectory()) {
    file = path.join(root, /^\/(p|c|i|portal)\//.test(at) ? 'paper.html' : /^\/admin(\/|$)/.test(at) ? 'admin.html' : at.startsWith('/f/') ? 'form.html' : at.startsWith('/emails/') ? 'emails.html' : 'index.html');
  }
  answer.writeHead(200, { 'content-type': types[path.extname(file)] || 'application/octet-stream' });
  fs.createReadStream(file).pipe(answer);
});

const sql = (query) => execSync('docker exec -i supabase_db_tapish psql -U postgres -At', { input: query }).toString().trim();

async function code(to) {
  for (let i = 0; i < 40; i++) {
    const found = await (await fetch(`${mailbox}/api/v1/search?query=to:${to}`)).json();
    if (found.messages.length) return found.messages[0].Subject.match(/\d{6}/)[0];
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
  for (const p of [page, client]) p.on('pageerror', (e) => errors.push(e.stack || e.message));

  // What a person can do on a page.
  const hands = (page) => {
    const shot = (name) => pictures && page.screenshot({ path: path.join(pictures, `${++n}-${name}.png`) });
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
    page.on('pageerror', (e) => errors.push(e.stack || e.message));
    return hands(page);
  };

  try {
    const me = `mia${Date.now()}@example.com`;
    await join(hands(page), '/create-account', me);
    await fill('Your name', 'Mia Novak');
    await click('Skip setup', 2500);
    const workspace = sql(`select m.workspace_id from memberships m join auth.users u on u.id = m.account_id where u.email = '${me}'`);
    const at = (name) => { step = name; };
    await steps({ page, client, me, workspace, site, sql, open, click, fill, same, shot, button, at, join, another, code });
    if (errors.length) throw new Error(errors.join('\n'));
  } catch (e) {
    console.log(`FAILED at "${step}": ${e.message.slice(0, 600)}`);
    if (pictures) await page.screenshot({ path: path.join(pictures, 'failed.png') });
    process.exitCode = 1;
  }
  await browser.close();
  server.close();
};
