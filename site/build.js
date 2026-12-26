// Builds the public website: the first page, the help articles and, when they are ready, the
// legal pages. No framework and no script in the pages.
//
// node site/build.js            (writes site/dist)
//   SITE_URL   where the website stands; without it search engines are kept away
//   APP_URL    where the app stands (default: the demo)
//   ACCOUNTS   "true" when people can make an account; adds the plans and the button for it
//   DRAFTS     "true" to look at the legal drafts; each page then says that it is one
//
// Terms and privacy are built only when site/company.json is filled in and says "reviewed": true.
const fs = require('fs');
const path = require('path');

const here = __dirname;
const out = path.join(here, 'dist');
const site = (process.env.SITE_URL || '').replace(/\/$/, '');
const app = (process.env.APP_URL || 'https://tapish-one.vercel.app').replace(/\/$/, '');
const accounts = process.env.ACCOUNTS === 'true';
const drafts = process.env.DRAFTS === 'true';
const read = (file) => fs.readFileSync(path.join(here, file), 'utf8');
const company = JSON.parse(read('company.json'));
const legal = company.reviewed === true || drafts;
if (company.reviewed === true && Object.values(company).some((v) => v === '')) throw new Error('site/company.json says reviewed, but a line is empty.');

const esc = (text) => String(text).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');
const year = new Date().getUTCFullYear();
const pages = [];

/** The Markdown that the articles use: headings, lists, tables, bold, code and links. */
function markdown(text) {
  const inline = (t) => t.split('`').map((part, n) => (n % 2 ? `<code>${esc(part)}</code>` : words(part))).join('');
  const words = (t) => esc(t).replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>').replace(/\[(.+?)\]\((.+?)\)/g, '<a href="$2">$1</a>');
  const html = [];
  let list = null;
  let table = false;
  let part = '';
  let tables = 0;
  let code = null;
  const close = () => { if (list) html.push(`</${list}>`); if (table) html.push('</tbody></table></div>'); list = null; table = false; };
  for (const line of text.split('\n')) {
    if (line.startsWith('```')) {
      close();
      if (code) html.push(`<pre tabindex="0"><code>${esc(code.join('\n'))}</code></pre>`);
      code = code ? null : [];
      continue;
    }
    if (code) { code.push(line); continue; }
    const item = /^(-|\d+\.) (.*)$/.exec(line);
    if (item) {
      const kind = item[1] === '-' ? 'ul' : 'ol';
      if (list !== kind) { close(); html.push(`<${kind}>`); list = kind; }
      html.push(`<li>${inline(item[2])}</li>`);
    } else if (line.startsWith('|')) {
      const cells = line.slice(1, -1).split('|').map((c) => inline(c.trim()));
      if (/^[|\s:-]+$/.test(line)) continue;
      if (!table) { close(); tables += 1; html.push(`<div class="wide" tabindex="0" role="region" aria-label="Table ${tables}${part && `: ${esc(part)}`}"><table><thead><tr>${cells.map((c) => `<th scope="col">${c}</th>`).join('')}</tr></thead><tbody>`); table = true; }
      else html.push(`<tr>${cells.map((c) => `<td>${c}</td>`).join('')}</tr>`);
    } else {
      close();
      const head = /^(#{2,3}) (.*)$/.exec(line);
      if (head) part = head[2];
      if (head) html.push(`<h${head[1].length}>${inline(head[2])}</h${head[1].length}>`);
      else if (line.trim()) html.push(`<p>${inline(line)}</p>`);
    }
  }
  close();
  return html.join('\n');
}

const symbol = '<svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="M3 8.6 15.2 5.482V10H3zM10.4 10h3.2v10.5h-3.2z"/><path fill="#E2540A" d="M15.2 5.482 21 4V10h-5.8z"/></svg>';
const start = accounts ? `<a class="button main" href="${app}/create-account">Start free</a>` : `<a class="button main" href="${app}/demo">Try it with sample data</a>`;

function page(at, { title, about, body, name = '' }) {
  const file = path.join(out, at === '/' ? 'index.html' : `${at}/index.html`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  fs.writeFileSync(file, `<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(title)}</title>
<meta name="description" content="${esc(about)}">
${site ? `<link rel="canonical" href="${site}${at}">
<meta property="og:url" content="${site}${at}">
<meta property="og:image" content="${site}/card.png">
<meta name="twitter:card" content="summary_large_image">` : '<meta name="robots" content="noindex">'}
<meta property="og:title" content="${esc(title)}">
<meta property="og:description" content="${esc(about)}">
<meta property="og:type" content="website">
<meta name="theme-color" content="#F7F5EF" media="(prefers-color-scheme: light)">
<meta name="theme-color" content="#121110" media="(prefers-color-scheme: dark)">
<link rel="icon" type="image/png" href="/favicon.png">
<link rel="preload" href="/fonts/Fraunces-VF.woff2" as="font" type="font/woff2" crossorigin>
<link rel="stylesheet" href="/site.css">
</head>
<body class="${name}">
<a class="skip" href="#content">Skip to the content</a>
<header class="top"><div class="in">
<a class="brand" href="/">${symbol}Tapish</a>
<nav aria-label="Main"><a href="/#how">How it works</a>${accounts ? '<a href="/#plans">Plans</a>' : ''}<a href="/help">Help</a>${accounts ? `<a href="${app}/sign-in">Sign in</a>` : `<a href="${app}/demo">Demo</a>`}</nav>
</div></header>
<main id="content">
${body}
</main>
<footer><div class="in">
<a class="brand" href="/">${symbol}Tapish</a>
<nav aria-label="Footer"><a href="/help">Help</a>${legal ? '<a href="/terms">Terms</a><a href="/privacy">Privacy</a><a href="/refunds">Refunds</a><a href="/data-processing">Data processing</a><a href="/delete-account">Delete your account</a>' : ''}</nav>
<p>© ${year} ${esc(company.name || 'Tapish')}</p>
</div></footer>
</body>
</html>
`);
  pages.push(at);
}

fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out, { recursive: true });
for (const folder of ['images', 'fonts']) fs.cpSync(path.join(here, folder), path.join(out, folder), { recursive: true });
fs.copyFileSync(path.join(here, 'site.css'), path.join(out, 'site.css'));
fs.copyFileSync(path.join(here, '../app/web/favicon.png'), path.join(out, 'favicon.png'));
if (fs.existsSync(path.join(here, 'card.png'))) fs.copyFileSync(path.join(here, 'card.png'), path.join(out, 'card.png'));

page('/', { ...require('./home')({ app, accounts, start, esc }), name: 'home' });

// Help: the same articles as in the app.
const texts = JSON.parse(fs.readFileSync(path.join(here, '../supabase/functions/ai/articles.json'), 'utf8'));
const source = (id) => fs.readFileSync(path.join(here, `../app/help/${id}.md`), 'utf8');
const line = (id, key) => new RegExp(`^${key}: (.*)$`, 'm').exec(source(id).split('\n\n')[0])?.[1];
const groups = { start: 'Start here', leads: 'Leads and scoring', proposals: 'Proposals and contracts', followups: 'Follow-ups and email', autopilot: 'Automation', money: 'Projects and money', account: 'Account, team and connections' };
const by = Object.fromEntries(texts.map((t) => [t.id, t]));
page('/help', {
  title: 'Help · Tapish', about: 'How to use Tapish: leads, scores, proposals, follow-ups, contracts, invoices and your account.', name: 'text',
  body: `<div class="in"><h1>Help</h1><div class="groups">${Object.entries(groups).map(([id, name]) => `<section><h2>${name}</h2><ul class="articles">${texts.filter((t) => line(t.id, 'group') === id).map((t) => `<li><a href="/help/${t.id}">${esc(t.title)}</a></li>`).join('')}</ul></section>`).join('')}</div></div>`,
});
for (const t of texts) {
  const related = (line(t.id, 'related') || '').split(', ').filter(Boolean);
  const first = t.text.split('\n').find((l) => l && !l.startsWith('#')).replace(/\*\*/g, '');
  page(`/help/${t.id}`, {
    title: `${t.title} · Tapish help`, about: first.slice(0, 160), name: 'text',
    body: `<article class="in"><p class="back"><a href="/help">Help</a></p><h1>${esc(t.title)}</h1>\n${markdown(t.text)}\n${related.length ? `<h2>Read next</h2><ul class="articles">${related.map((r) => `<li><a href="/help/${r}">${esc(by[r].title)}</a></li>`).join('')}</ul>` : ''}</article>`,
  });
}

if (legal) {
  for (const file of fs.readdirSync(path.join(here, 'legal')).filter((f) => f.endsWith('.md'))) {
    const text = read(`legal/${file}`).replace(/\{\{(\w+)\}\}/g, (_, key) => {
      if (!(key in company)) throw new Error(`${file}: company.json has no "${key}".`);
      return company[key] || `[${key}]`;
    });
    const [head, ...rest] = text.split('\n');
    page(`/${file.replace('.md', '')}`, {
      title: `${head.slice(2)} · Tapish`, about: `${head.slice(2)} of Tapish.`, name: 'text',
      body: `<article class="in">${company.reviewed === true ? '' : '<p class="note"><strong>This is a draft.</strong> A lawyer has not read it yet and it is not in force.</p>'}<h1>${esc(head.slice(2))}</h1>\n${markdown(rest.join('\n'))}</article>`,
    });
  }
}

page('/404', { title: 'Not found · Tapish', about: 'This page does not exist.', name: 'text', body: '<div class="in"><h1>This page does not exist.</h1><p>The address may be mistyped, or the page may have moved.</p><p><a href="/">Go to the first page</a></p></div>' });
fs.copyFileSync(path.join(out, '404/index.html'), path.join(out, '404.html'));
fs.rmSync(path.join(out, '404'), { recursive: true });
const known = pages.filter((p) => p !== '/404');
fs.writeFileSync(path.join(out, 'robots.txt'), site ? `User-agent: *\nAllow: /\nSitemap: ${site}/sitemap.xml\n` : 'User-agent: *\nDisallow: /\n');
if (site) fs.writeFileSync(path.join(out, 'sitemap.xml'), `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${known.map((p) => `<url><loc>${site}${p}</loc></url>`).join('\n')}\n</urlset>\n`);
if (company.security) {
  fs.mkdirSync(path.join(out, '.well-known'));
  fs.writeFileSync(path.join(out, '.well-known/security.txt'), `Contact: mailto:${company.security}\nExpires: ${new Date(Date.now() + 364 * 864e5).toISOString()}\nPreferred-Languages: en\n`);
}
fs.writeFileSync(path.join(out, 'vercel.json'), JSON.stringify({
  cleanUrls: true, trailingSlash: false,
  headers: [
    { source: '/(.*)', headers: [
      { key: 'Content-Security-Policy', value: "default-src 'none'; img-src 'self'; style-src 'self'; font-src 'self'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'" },
      { key: 'X-Content-Type-Options', value: 'nosniff' }, { key: 'Referrer-Policy', value: 'strict-origin-when-cross-origin' },
      ...(site ? [] : [{ key: 'X-Robots-Tag', value: 'noindex' }]),
    ] },
    { source: '/(fonts|images)/(.*)', headers: [{ key: 'Cache-Control', value: 'public, max-age=604800' }] },
  ],
}, null, 2));

// No link inside the site may lead nowhere.
const there = new Set([...known, '/']);
for (const p of known) {
  const html = fs.readFileSync(path.join(out, p === '/' ? 'index.html' : `${p}/index.html`), 'utf8');
  for (const [, to] of html.matchAll(/(?:href|src|srcset)="(\/[^"#]*)/g)) {
    if (!there.has(to) && !fs.existsSync(path.join(out, to))) throw new Error(`${p} links to ${to}, which does not exist.`);
  }
}
console.log(`${known.length} pages in site/dist${site ? '' : ' (hidden from search engines: no SITE_URL)'}`);
