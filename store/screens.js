// Takes the pictures of the app for the stores and the website, from the demo of a web build.
//
// Serve app/build/web (built without a server) at DEMO, then: node store/screens.js <folder> [one screen]
// DEVICES=play-phone,play-tablet takes only those.
// Needs Playwright. The pictures are the real app with its sample data; nothing is drawn in.
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const [out, only] = process.argv.slice(2);
const wanted = (process.env.DEVICES || '').split(',').filter(Boolean);
const demo = process.env.DEMO || 'http://localhost:8123';
// `phone` and `desktop` are for the website, the others have the sizes that the stores ask for
// (docs/STORE.md).
const devices = {
  phone: { viewport: { width: 412, height: 824 }, deviceScaleFactor: 1080 / 412 },
  desktop: { viewport: { width: 1280, height: 800 }, deviceScaleFactor: 2 },
  'play-phone': { viewport: { width: 405, height: 720 }, deviceScaleFactor: 1080 / 405 },
  'play-tablet': { viewport: { width: 1280, height: 720 }, deviceScaleFactor: 2 },
  'apple-iphone': { viewport: { width: 402, height: 874 }, deviceScaleFactor: 3 },
  'apple-ipad': { viewport: { width: 1032, height: 1376 }, deviceScaleFactor: 2 },
};
const screens = {
  today: '/today',
  lead: '/leads/lead-1',
  why: ['/leads/lead-1', { phone: 44, desktop: 18, 'play-phone': 50, 'play-tablet': 24, 'apple-iphone': 47 }],
  leads: '/leads',
  proposal: '/documents/proposal/paper-7',
  pipeline: '/pipeline',
  invoice: '/money/invoice/paper-6',
  money: '/money',
  automations: '/automations',
  followups: '/automations/sequences',
  list: ['/leads', { phone: 22 }],
  paste: '/leads/new/paste',
};

(async () => {
  const browser = await chromium.launch();
  for (const [device, size] of Object.entries(devices)) {
    if (wanted.length && !wanted.includes(device)) continue;
    for (const colorScheme of ['light', 'dark']) {
      const context = await browser.newContext({ ...size, colorScheme, locale: 'en-US', timezoneId: 'America/Chicago' });
      const page = await context.newPage();
      // A Tuesday morning, so that the pictures do not change with the hour.
      await page.addInitScript((wanted) => {
        const Real = Date;
        const ahead = wanted - Real.now();
        globalThis.Date = class extends Real {
          constructor(...parts) { parts.length ? super(...parts) : super(Real.now() + ahead); }
          static now() { return Real.now() + ahead; }
        };
      }, new Date('2027-02-09T09:10:00-06:00').getTime());
      await page.goto(`${demo}/demo`);
      await page.waitForSelector('flutter-view');
      await page.waitForTimeout(4000);
      await page.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click());
      await page.waitForTimeout(500);
      await page.getByRole('button', { name: 'Got it' }).click().catch(() => {});
      for (const [name, place] of Object.entries(screens)) {
        if (only && only !== name) continue;
        const [at, down] = [place].flat();
        await page.goto(demo + at);
        await page.waitForTimeout(3500);
        if (down?.[device]) {
          await page.mouse.move(size.viewport.width * 0.9, size.viewport.height / 2);
          // Turns of the wheel. How far one goes depends on the density of the screen.
          for (let n = 0; n < down[device]; n++) {
            await page.mouse.wheel(0, 100);
            await page.waitForTimeout(150);
          }
          await page.mouse.move(size.viewport.width / 2, 1);
          await page.waitForTimeout(2000);
        }
        const file = path.join(out, device, `${name}-${colorScheme}.png`);
        fs.mkdirSync(path.dirname(file), { recursive: true });
        await page.screenshot({ path: file });
      }
      await context.close();
    }
  }
  await browser.close();
})();
