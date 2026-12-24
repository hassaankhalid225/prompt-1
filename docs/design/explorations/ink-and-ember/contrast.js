// Ink & Ember: WCAG 2.x contrast check for every palette pair used on the board.
// Run: node contrast.js   (prints a table; add --json for machine-readable output)
// The numbers printed here are the ones quoted in index.html's annotation panel.

const lin = (c) => {
  const s = c / 255;
  return s <= 0.04045 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
};
const rgb = (hex) => {
  const h = hex.replace('#', '');
  return [0, 2, 4].map((i) => parseInt(h.slice(i, i + 2), 16));
};
const lum = (hex) => {
  const [r, g, b] = rgb(hex).map(lin);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const ratio = (a, b) => {
  const [hi, lo] = [lum(a), lum(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
};

const paper = {
  bg: '#F7F5EF', bg2: '#F0EEE7', surface: '#FDFCF9', pressed: '#ECE9E1', desk: '#E3E0D8',
  ink: '#14181F', ink2: '#474E59', ink3: '#5E646E',
  rule: '#DCD8CE', ruleStrong: '#808388',
  cold: '#6C7887', coldText: '#4B5664',
  mild: '#8F8056', mildText: '#695C33',
  warm: '#B87400', warmText: '#845400',
  hot: '#E2540A', hotText: '#B03D06',
  crimson: '#9B1B30', dangerHover: '#84152A', dangerPressed: '#6E1022',
  btnHover: '#2B313C', btnPressed: '#05070A',
};
const coal = {
  bg: '#121110', surface: '#1B1A18', surface2: '#252320',
  ink: '#EDEAE3', ink2: '#ADA89E', ink3: '#918C83',
  rule: '#2F2D29', ruleStrong: '#6F6B63',
  cold: '#8E9BAA', mild: '#C6B283', warm: '#F2AC3D', hot: '#FF6A1F',
  crimson: '#F2707F', dangerBg: '#C02942', dangerHover: '#CE334D', dangerPressed: '#A41F36',
  onDanger: '#FFF6F3', btnInk: '#14181F', btnHover: '#FFFFFF', btnPressed: '#CFCBC2',
};

// [label, foreground, background, minimum required]
const checks = [
  // Paper (light): text
  ['Paper  ink / bg', paper.ink, paper.bg, 4.5],
  ['Paper  ink / surface', paper.ink, paper.surface, 4.5],
  ['Paper  ink-2 / bg', paper.ink2, paper.bg, 4.5],
  ['Paper  ink-2 / bg-2 (sidebar)', paper.ink2, paper.bg2, 4.5],
  ['Paper  ink-3 / bg', paper.ink3, paper.bg, 4.5],
  ['Paper  ink-3 / bg-2 (sidebar)', paper.ink3, paper.bg2, 4.5],
  ['Paper  ink-3 / pressed', paper.ink3, paper.pressed, 4.5],
  ['Paper  ink-3 / desk', paper.ink3, paper.desk, 4.5],
  ['Paper  primary button: paper text / ink', paper.bg, paper.ink, 4.5],
  // Paper: boundaries and lines (3:1)
  ['Paper  rule-strong / bg (UI boundary)', paper.ruleStrong, paper.bg, 3],
  ['Paper  rule-strong / bg-2', paper.ruleStrong, paper.bg2, 3],
  ['Paper  rule-strong / surface', paper.ruleStrong, paper.surface, 3],
  ['Paper  focus ring ink / bg', paper.ink, paper.bg, 3],
  ['Paper  cold line / bg', paper.cold, paper.bg, 3],
  ['Paper  mild line / bg', paper.mild, paper.bg, 3],
  ['Paper  warm line / bg', paper.warm, paper.bg, 3],
  ['Paper  hot line / bg', paper.hot, paper.bg, 3],
  ['Paper  cold line / pressed', paper.cold, paper.pressed, 3],
  ['Paper  mild line / pressed', paper.mild, paper.pressed, 3],
  ['Paper  warm line / pressed', paper.warm, paper.pressed, 3],
  ['Paper  hot line / pressed', paper.hot, paper.pressed, 3],
  // Paper: heat words and numerals (text, 4.5:1)
  ['Paper  cold text / bg', paper.coldText, paper.bg, 4.5],
  ['Paper  mild text / bg', paper.mildText, paper.bg, 4.5],
  ['Paper  warm text / bg', paper.warmText, paper.bg, 4.5],
  ['Paper  hot text / bg', paper.hotText, paper.bg, 4.5],
  ['Paper  cold text / pressed', paper.coldText, paper.pressed, 4.5],
  ['Paper  mild text / pressed', paper.mildText, paper.pressed, 4.5],
  ['Paper  warm text / pressed', paper.warmText, paper.pressed, 4.5],
  ['Paper  hot text / pressed', paper.hotText, paper.pressed, 4.5],
  // Paper: error
  ['Paper  crimson / bg', paper.crimson, paper.bg, 4.5],
  ['Paper  crimson / surface', paper.crimson, paper.surface, 4.5],
  ['Paper  paper text / crimson (destructive)', paper.surface, paper.crimson, 4.5],
  // Coal (dark): text
  ['Coal   ink / bg', coal.ink, coal.bg, 4.5],
  ['Coal   ink / surface', coal.ink, coal.surface, 4.5],
  ['Coal   ink / surface-2', coal.ink, coal.surface2, 4.5],
  ['Coal   ink-2 / bg', coal.ink2, coal.bg, 4.5],
  ['Coal   ink-2 / surface', coal.ink2, coal.surface, 4.5],
  ['Coal   ink-2 / surface-2', coal.ink2, coal.surface2, 4.5],
  ['Coal   ink-3 / bg', coal.ink3, coal.bg, 4.5],
  ['Coal   ink-3 / surface', coal.ink3, coal.surface, 4.5],
  ['Coal   ink-3 / surface-2', coal.ink3, coal.surface2, 4.5],
  ['Coal   primary button: ink text / paper', coal.btnInk, coal.ink, 4.5],
  // Coal: boundaries
  ['Coal   rule-strong / bg (UI boundary)', coal.ruleStrong, coal.bg, 3],
  ['Coal   rule-strong / surface', coal.ruleStrong, coal.surface, 3],
  ['Coal   focus ring paper / bg', coal.ink, coal.bg, 3],
  // Coal: heat (same value used for line and text)
  ['Coal   cold / bg', coal.cold, coal.bg, 4.5],
  ['Coal   mild / bg', coal.mild, coal.bg, 4.5],
  ['Coal   warm / bg', coal.warm, coal.bg, 4.5],
  ['Coal   hot / bg', coal.hot, coal.bg, 4.5],
  ['Coal   cold / surface-2', coal.cold, coal.surface2, 4.5],
  ['Coal   hot / surface-2', coal.hot, coal.surface2, 4.5],
  // Coal: error
  ['Coal   crimson / bg', coal.crimson, coal.bg, 4.5],
  ['Coal   crimson / surface', coal.crimson, coal.surface, 4.5],
  ['Coal   destructive button: text / fill', coal.onDanger, coal.dangerBg, 4.5],
  ['Coal   destructive fill / bg (edge)', coal.dangerBg, coal.bg, 3],
  ['Coal   destructive fill / surface (edge)', coal.dangerBg, coal.surface, 3],
  // Large numerals (24px and up) use the line colour on Paper: 3:1
  ['Paper  cold numeral / surface (selected card)', paper.cold, paper.surface, 3],
  ['Paper  mild numeral / surface (selected card)', paper.mild, paper.surface, 3],
  ['Paper  warm numeral / surface (selected card)', paper.warm, paper.surface, 3],
  ['Paper  hot numeral / surface (selected card)', paper.hot, paper.surface, 3],
  ['Paper  ink-2 / surface (glass nav over paper)', paper.ink2, paper.surface, 4.5],
  ['Paper  ink-3 / surface', paper.ink3, paper.surface, 4.5],
  ['Paper  hot small text / surface', paper.hotText, paper.surface, 4.5],
  // Button hover and pressed fills keep their label contrast
  ['Paper  primary hover: paper text / fill', paper.bg, paper.btnHover, 4.5],
  ['Paper  primary pressed: paper text / fill', paper.bg, paper.btnPressed, 4.5],
  ['Paper  secondary hover: ink / bg-2', paper.ink, paper.bg2, 4.5],
  ['Paper  secondary pressed: ink / pressed', paper.ink, paper.pressed, 4.5],
  ['Paper  destructive hover: text / fill', paper.surface, paper.dangerHover, 4.5],
  ['Paper  destructive pressed: text / fill', paper.surface, paper.dangerPressed, 4.5],
  ['Coal   primary hover: ink text / fill', coal.btnInk, coal.btnHover, 4.5],
  ['Coal   primary pressed: ink text / fill', coal.btnInk, coal.btnPressed, 4.5],
  ['Coal   destructive hover: text / fill', coal.onDanger, coal.dangerHover, 4.5],
  ['Coal   destructive pressed: text / fill', coal.onDanger, coal.dangerPressed, 4.5],
];

const rows = checks.map(([label, fg, bg, min]) => {
  const r = ratio(fg, bg);
  return { label, fg, bg, ratio: Math.floor(r * 100) / 100, min, pass: r >= min };
});

if (process.argv.includes('--json')) {
  console.log(JSON.stringify({ paper, coal, rows }, null, 2));
} else {
  for (const r of rows) {
    console.log(
      `${r.pass ? 'PASS' : 'FAIL'}  ${r.ratio.toFixed(2).padStart(5)}:1  (min ${r.min})  ${r.label.padEnd(48)} ${r.fg} on ${r.bg}`
    );
  }
  const fails = rows.filter((r) => !r.pass);
  console.log(fails.length ? `\n${fails.length} FAILING PAIR(S)` : '\nAll pairs pass.');
}
