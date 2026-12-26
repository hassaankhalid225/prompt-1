// Walks from a new account to a paid invoice in a browser, on the running local Supabase:
// the app for the freelancer, the public pages for the client.
//
//   cd app && flutter build web --release --no-web-resources-cdn \
//     --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=... -o /tmp/tapish-web
//   URL=... KEY=... node supabase/e2e/journey.js /tmp/tapish-web [folder for pictures]
//
// Needs Playwright with Chromium. The emails with codes come from the local mailbox.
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
    file = path.join(root, /^\/(p|c|i|portal)\//.test(at) ? 'paper.html' : 'index.html');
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

(async () => {
  await new Promise((done) => server.listen(0, done));
  const site = `http://localhost:${server.address().port}`;
  const browser = await chromium.launch();
  const context = await browser.newContext({ viewport: { width: 1280, height: 900 }, deviceScaleFactor: 2, locale: 'en-GB', timezoneId: 'Europe/London' });
  const page = await context.newPage();
  const client = await context.newPage();
  let step = '';
  let n = 0;
  const errors = [];
  for (const p of [page, client]) p.on('pageerror', (e) => errors.push(e.message));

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
  const same = (got, wanted, what) => {
    if (got !== wanted) throw new Error(`${what}: ${got}, not ${wanted}`);
    console.log(`ok: ${what}`);
  };

  try {
    const me = `mia${Date.now()}@example.com`;
    await open('/create-account');
    await fill('Email', me);
    await fill('Password', 'a long password 1');
    await click('Create account', 1500);
    await fill('Code', await code(me));
    await page.waitForTimeout(3000);
    await fill('Your name', 'Mia Novak');
    await click('Skip setup', 2500);
    const workspace = sql(`select m.workspace_id from memberships m join auth.users u on u.id = m.account_id where u.email = '${me}'`);
    const paper = (kind, field) => sql(`select ${field} from papers where workspace_id = '${workspace}' and kind = '${kind}'`);
    const key = (kind) => sql(`select key from private.paper_links where paper_id = '${paper(kind, 'id')}'`);
    const send = async () => {
      await click('Send', 1500);
      const why = page.getByRole('checkbox', { name: /^They asked me/ });
      if (await why.count()) {
        await why.click();
        await page.waitForTimeout(400);
      }
      if (await button('Send this email').count()) await click('Send this email', 2500);
    };

    await open('/settings/documents');
    await fill('Legal name', 'Novak Studio');
    await fill('Postal address', '1 Long Street, Leeds');
    await page.keyboard.press('Tab');
    await page.waitForTimeout(1200);
    await click('Add payment details');
    await fill('Name', 'Bank transfer');
    await fill('Details', 'IBAN: GB00 1234');
    await click('Save', 1500);

    await open('/leads/new/type');
    await fill('Title', 'A site for the clinic');
    await fill(/^Client name/, 'Sara Holt');
    await click('More details');
    await fill('Email', 'sara@holt.example');
    await click('Add lead', 2500);
    await shot('lead');

    await click('New proposal', 2000);
    await click('Add a line');
    await fill('What it is', 'The site');
    await fill(/^Price in/, '2000');
    await click('Add a line');
    await fill('Text', 'We build a site where patients book on their own.');
    await shot('proposal-writing');
    await click('Check and send', 2500);
    await shot('proposal-sending');
    await send();
    same(paper('proposal', "number || ' ' || status || ' ' || total_minor"), 'P-0001 sent 200000', 'the proposal is sent');

    step = 'the client accepts';
    await client.goto(`${site}/p/${key('proposal')}`);
    await client.click('button:text-is("Accept")');
    await client.check('#agree');
    await client.fill('#name', 'Sara Holt');
    await client.click('button:text-is("Accept")');
    await client.waitForSelector('.note.good');
    await page.waitForTimeout(2500);
    await shot('proposal-accepted');
    same(paper('proposal', 'status'), 'accepted', 'the client accepts it');

    await open(`/documents/contract/${paper('contract', 'id')}`);
    await click('Check and send', 2500);
    await shot('contract-writing');
    await click('Check and send', 2500);
    await send();
    same(paper('contract', "number || ' ' || status"), 'C-0001 sent', 'the contract is signed by us and sent');

    step = 'the client signs';
    await client.goto(`${site}/c/${key('contract')}`);
    await client.waitForSelector('#typed');
    await client.fill('#name', 'Sara Holt');
    await client.fill('#email', 'sara@holt.example');
    await client.fill('#typed', 'Sara Holt');
    await client.check('#read');
    await client.check('#agree');
    await client.click('text="Sign the contract"');
    await client.waitForSelector('.note.good');
    await page.waitForTimeout(2500);
    await shot('contract-signed');
    same(paper('contract', 'status'), 'complete', 'the client signs it');
    same(sql(`select l.stage || ' ' || p.status from leads l join projects p on p.lead_id = l.id where l.workspace_id = '${workspace}'`), 'won active', 'the lead is won and the project runs');

    await open(`/money/invoice/${paper('invoice', 'id')}`);
    await click('Check and send', 2500);
    await send();
    same(paper('invoice', "number || ' ' || status"), 'INV-0001 sent', 'the invoice is sent');
    await click('Record a payment');
    await click('Save', 2500);
    await shot('invoice-paid');
    same(paper('invoice', "status || ' ' || paid_minor"), 'paid 200000', 'the invoice is paid');
    if (errors.length) throw new Error(errors.join('\n'));
    console.log('the whole way works');
  } catch (e) {
    console.log(`FAILED at "${step}": ${e.message.slice(0, 600)}`);
    if (pictures) await page.screenshot({ path: path.join(pictures, 'failed.png') });
    process.exitCode = 1;
  }
  await browser.close();
  server.close();
})();
