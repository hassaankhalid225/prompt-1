// Screenshots for the "Quiet Instrument" exploration board.
// Run: node shoot.js            (writes board.png and one PNG per frame next to this file)
// Needs: playwright (chromium). No network: the page loads only local files.
const { chromium } = require('playwright');
const path = require('path');

const dir = __dirname;
const frames = {
  'frame-1-inbox-light': '#f1',
  'frame-2-detail-dark': '#f2',
  'frame-3-desktop-light': '#f3',
  'frame-4-invoice': '#f4',
  'frame-5-components': '#f5',
  'frame-6-inbox-urdu-rtl': '#f6',
};

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 1600, height: 1000 }, deviceScaleFactor: 2 });

  const remote = [];
  page.on('request', (r) => { if (!r.url().startsWith('file://') && !r.url().startsWith('data:')) remote.push(r.url()); });
  const failed = [];
  page.on('requestfailed', (r) => failed.push(r.url()));

  await page.goto('file://' + path.join(dir, 'index.html'));
  await page.evaluate(() => document.fonts.ready);
  await page.waitForTimeout(250);
  // Freeze the loading spinners so every run produces the same pixels.
  await page.addStyleTag({ content: '.spinner{animation:none!important;transform:rotate(40deg)}' });

  // Sanity report: fonts really loaded, device sizes exact, nothing clipped or overflowing.
  const report = await page.evaluate(() => {
    const out = { fonts: [], sizes: {}, truncated: [], overflow: [], slashedZero: [] };
    document.fonts.forEach((f) => out.fonts.push(`${f.family} ${f.status}`));
    for (const id of ['f1', 'f2', 'f3', 'f4', 'f6']) {
      const r = document.getElementById(id).getBoundingClientRect();
      out.sizes[id] = `${r.width}x${r.height}`;
    }
    const label = (el) => `${el.closest('.device, .strip')?.id || 'board'} .${el.getAttribute('class')} "${el.textContent.trim().slice(0, 40)}"`;
    document.querySelectorAll('.board *').forEach((el) => {
      const cs = getComputedStyle(el);
      if (cs.fontFamily.startsWith('"Geist Mono"') && /\d/.test([...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.data).join('')) &&
        !cs.fontFeatureSettings.includes('ss09')) out.slashedZero.push(label(el));
      if (cs.textOverflow === 'ellipsis' && el.scrollWidth > el.clientWidth + 0.5) out.truncated.push(label(el));
      else if ((cs.overflowX === 'hidden' || cs.overflowY === 'hidden') && !el.classList.contains('device') &&
        (el.scrollWidth > el.clientWidth + 1 || el.scrollHeight > el.clientHeight + 1)) out.overflow.push(label(el));
    });
    // Anything that pokes outside its device frame.
    document.querySelectorAll('.device').forEach((d) => {
      const dr = d.getBoundingClientRect();
      d.querySelectorAll('*').forEach((el) => {
        if (el.closest('svg') && el.tagName !== 'svg') return;
        const r = el.getBoundingClientRect();
        if (r.width && (r.right > dr.right + 0.5 || r.left < dr.left - 0.5 || r.bottom > dr.bottom + 0.5)) out.overflow.push('outside frame: ' + label(el));
      });
    });
    return out;
  });
  console.log(JSON.stringify(report, null, 2));
  console.log('remote requests:', remote.length ? remote : 'none');
  console.log('failed requests:', failed.length ? failed : 'none');

  await page.screenshot({ path: path.join(dir, 'board.png'), fullPage: true });
  for (const [name, sel] of Object.entries(frames)) {
    await page.locator(sel).screenshot({ path: path.join(dir, `${name}.png`) });
  }
  await browser.close();
})();
