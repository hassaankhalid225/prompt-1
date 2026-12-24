// Screenshots for the Bazaar Signal board.
// Run from any directory: node shoot.js
// Writes board.png (whole page) and one PNG per frame next to index.html.
const path = require('path');
const { chromium } = require('playwright');

const dir = __dirname;
const frames = [
  ['#frame-1', 'frame-1-inbox-light.png'],
  ['#frame-2', 'frame-2-detail-dark.png'],
  ['#frame-3', 'frame-3-desktop-light.png'],
  ['#frame-4', 'frame-4-invoice-portal.png'],
  ['#frame-5', 'frame-5-components.png'],
  ['#frame-6', 'frame-6-inbox-urdu-rtl.png'],
];

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 }, deviceScaleFactor: 2 });
  const failed = [];
  page.on('requestfailed', (r) => failed.push(r.url()));
  page.on('console', (m) => m.type() === 'error' && console.log('console error:', m.text()));
  await page.goto('file://' + path.join(dir, 'index.html'));
  await page.evaluate(() => document.fonts.ready);
  // Freeze the loading spinners so every run renders the same frame.
  await page.addStyleTag({ content: '*{animation-play-state:paused !important}' });
  const fonts = await page.evaluate(() => [...document.fonts].map((f) => `${f.family} ${f.status}`));
  console.log('fonts:', fonts.join(' | '));
  const only = process.argv.slice(2);
  if (!only.length || only.includes('board')) {
    await page.screenshot({ path: path.join(dir, 'board.png'), fullPage: true });
    console.log('board.png');
  }
  for (const [sel, file] of frames) {
    if (only.length && !only.some((o) => file.includes(o))) continue;
    await page.locator(sel).screenshot({ path: path.join(dir, file) });
    console.log(file);
  }
  if (failed.length) console.log('failed requests:', failed);
  await browser.close();
})();
