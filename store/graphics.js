// Draws the icon for Google Play, its feature graphic and the card that is shown when the website is
// shared. node store/graphics.js   (needs Playwright; writes store/graphics and site/card.png)
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const root = path.join(__dirname, '..');
const font = (name) => `data:font/woff2;base64,${fs.readFileSync(path.join(root, `site/fonts/${name}.woff2`)).toString('base64')}`;
const symbol = '<svg viewBox="2.6 3.6 18.8 17.2"><path fill="#14181F" d="M3 8.6 15.2 5.482V10H3zM10.4 10h3.2v10.5h-3.2z"/><path fill="#E2540A" d="M15.2 5.482 21 4V10h-5.8z"/></svg>';
// The parts of the sample lead's score, each bar from where the last one ended.
const parts = [25, 25, 20, 9, 7, 3];
const bars = (width, step) => {
  let at = 0;
  return parts.map((p, n) => {
    const bar = `<i style="left:${(at / 100) * width}px;width:${(p / 100) * width}px;top:${n * step}px"></i>`;
    at += p;
    return bar;
  }).join('') + `<b style="width:${width}px;top:${parts.length * step + 14}px"><u style="width:${at}%"></u></b>`;
};
const sheet = (w, h, inner) => `<style>
@font-face{font-family:F;src:url(${font('Fraunces-VF')});font-weight:100 900}
*{margin:0;box-sizing:border-box}body{width:${w}px;height:${h}px;background:#F0EEE7;color:#14181F;font-family:F;font-variation-settings:"SOFT" 100,"WONK" 0;position:relative;overflow:hidden}
.name{display:flex;align-items:center;gap:.28em}.name svg{height:.8em}
.l{position:absolute}.l i{position:absolute;height:7px;background:#14181F}.l b{position:absolute;height:9px;background:#DCD8CE}.l u{display:block;height:9px;background:#A73500}
.n{color:#9B3100;line-height:.8;position:absolute}
</style>${inner}`;

(async () => {
  const browser = await chromium.launch();
  const out = path.join(__dirname, 'graphics');
  fs.mkdirSync(out, { recursive: true });
  const draw = async (file, w, h, html, scale = 1) => {
    const page = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: scale });
    await page.setContent(html);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: file });
    await page.close();
  };
  const words = (size, top) => `<div style="position:absolute;left:84px;top:${top}px;width:520px"><div class="name" style="font-size:${size * 0.52}px">${symbol}Tapish</div><div style="font-size:${size}px;line-height:1.08;margin-top:${size * 0.5}px">From first message to paid invoice</div></div>`;
  await draw(path.join(out, 'feature-graphic.png'), 1024, 500, sheet(1024, 500, `${words(58, 104)}<div class="l" style="left:640px;top:214px">${bars(300, 22)}</div><div class="n" style="font-size:112px;right:84px;top:98px">89</div>`));
  await draw(path.join(root, 'site/card.png'), 1200, 630, sheet(1200, 630, `${words(70, 140)}<div class="l" style="left:730px;top:280px">${bars(386, 26)}</div><div class="n" style="font-size:140px;right:84px;top:140px">89</div>`));
  const icon = fs.readFileSync(path.join(root, 'docs/design/reference/brand/app-icon.svg'), 'utf8');
  await draw(path.join(out, 'icon-512.png'), 512, 512, `<style>*{margin:0}svg{width:512px;height:512px;display:block}</style>${icon}`);
  await browser.close();
})();
