// Screenshots for the "Ink & Ember" board.
// Run from any directory: node shoot.js
// Writes board.png (whole page) and one PNG per frame next to index.html.

const path = require('path');
const { chromium } = require('playwright');

const dir = __dirname;
const url = 'file://' + path.join(dir, 'index.html');

const shots = [
  ['#shot-anno', 'annotation.png'],
  ['#shot-1', 'frame-1-inbox-light.png'],
  ['#shot-2', 'frame-2-detail-dark.png'],
  ['#shot-3', 'frame-3-desktop-light.png'],
  ['#shot-4', 'frame-4-invoice-document.png'],
  ['#shot-5', 'frame-5-components.png'],
  ['#shot-6', 'frame-6-inbox-urdu-rtl.png'],
];

(async () => {
  const browser = await chromium.launch();
  const context = await browser.newContext({
    viewport: { width: 1600, height: 1000 },
    deviceScaleFactor: 2,
  });
  const page = await context.newPage();

  const blocked = [];
  page.on('request', (r) => {
    if (!r.url().startsWith('file://') && !r.url().startsWith('data:')) blocked.push(r.url());
  });
  page.on('requestfailed', (r) => console.error('request failed:', r.url()));
  page.on('console', (m) => {
    if (m.type() === 'error') console.error('console error:', m.text());
  });

  await page.goto(url);
  await page.evaluate(() => document.fonts.ready);
  // Make sure every declared face actually loaded (a missing font would silently fall back).
  const faces = await page.evaluate(() =>
    [...document.fonts].map((f) => `${f.family} ${f.status}`)
  );
  console.log('fonts:', faces.join(' | '));
  if (blocked.length) console.error('NON-LOCAL REQUESTS:', blocked);

  await page.screenshot({ path: path.join(dir, 'board.png'), fullPage: true });
  for (const [selector, file] of shots) {
    await page.locator(selector).screenshot({ path: path.join(dir, file) });
    console.log('wrote', file);
  }

  // Layout sanity: report anything inside a device frame that is cut off horizontally
  // or text that is wider than its box (helps catch clipped Urdu and overflowing rows).
  const report = await page.evaluate(() => {
    const out = [];
    for (const root of document.querySelectorAll('.phone, .desktop, .kit')) {
      const rb = root.getBoundingClientRect();
      for (const el of root.querySelectorAll('*')) {
        if (el.closest('svg') && el.tagName !== 'svg') continue;
        const b = el.getBoundingClientRect();
        if (!b.width || !b.height) continue;
        const name = el.className && el.className.baseVal === undefined ? `${el.tagName.toLowerCase()}.${String(el.className).split(' ').join('.')}` : el.tagName.toLowerCase();
        if (b.left < rb.left - 0.5 || b.right > rb.right + 0.5) {
          out.push(`outside frame: ${name} "${(el.textContent || '').trim().slice(0, 40)}"`);
        }
        const cs = getComputedStyle(el);
        if ((cs.overflowX === 'hidden' || cs.textOverflow === 'ellipsis') && el.scrollWidth > el.clientWidth + 1 && el !== root) {
          out.push(`truncated: ${name} "${(el.textContent || '').trim().slice(0, 40)}" (${el.scrollWidth} > ${el.clientWidth})`);
        }
      }
    }
    return out;
  });
  console.log(report.length ? 'layout warnings:\n  ' + report.join('\n  ') : 'layout check: nothing outside frames, nothing truncated');

  const size = await page.evaluate(() => ({ w: document.documentElement.scrollWidth, h: document.documentElement.scrollHeight }));
  console.log('page size (CSS px):', size.w, 'x', size.h);
  await browser.close();
})().catch((e) => {
  console.error(e);
  process.exit(1);
});
