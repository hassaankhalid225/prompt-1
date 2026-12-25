// Makes every launcher icon and splash picture from docs/design/reference/brand.
// Run from /app: node tool/render_icons.js (needs Playwright with Chromium).
const { chromium } = require('playwright');
const fs = require('fs');
const brand = '../docs/design/reference/brand/';
const svg = (name) => fs.readFileSync(`${brand}${name}.svg`, 'utf8');
const res = 'android/app/src/main/res/';
const ios = 'ios/Runner/Assets.xcassets/';

const jobs = [
  ['web/favicon.png', 32, 'app-icon'],
  ['web/icons/Icon-192.png', 192, 'app-icon'],
  ['web/icons/Icon-512.png', 512, 'app-icon'],
  // The maskable icon keeps the mark inside the safe circle of 80%.
  ['web/icons/Icon-maskable-192.png', 192, 'app-icon', 0.8],
  ['web/icons/Icon-maskable-512.png', 512, 'app-icon', 0.8],
  ...Object.entries({ mdpi: 48, hdpi: 72, xhdpi: 96, xxhdpi: 144, xxxhdpi: 192 })
    .map(([d, px]) => [`${res}mipmap-${d}/ic_launcher.png`, px, 'app-icon']),
  ...[['', 1], ['@2x', 2], ['@3x', 3]]
    .map(([s, n]) => [`${ios}LaunchImage.imageset/LaunchImage${s}.png`, 96 * n, 'symbol']),
];
for (const image of JSON.parse(fs.readFileSync(`${ios}AppIcon.appiconset/Contents.json`)).images) {
  if (!image.filename) continue;
  const px = parseFloat(image.size) * parseFloat(image.scale ?? '1');
  jobs.push([`${ios}AppIcon.appiconset/${image.filename}`, px, 'app-icon']);
}

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  for (const [out, px, name, scale = 1] of jobs) {
    await page.setViewportSize({ width: px, height: px });
    const inner = Math.round(px * scale);
    const bare = name === 'symbol';
    await page.setContent(`<style>*{margin:0}body{background:${bare ? 'transparent' : '#14181F'};color:#14181F;
      width:${px}px;height:${px}px;display:grid;place-items:center;overflow:hidden}svg{width:${inner}px;height:${inner}px;display:block}</style>${svg(name)}`);
    await page.screenshot({ path: out, omitBackground: bare });
  }
  await browser.close();
  console.log(`${jobs.length} pictures`);
})();
