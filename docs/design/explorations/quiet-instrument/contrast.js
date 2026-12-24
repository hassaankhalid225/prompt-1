// WCAG 2.x contrast check for the "Quiet Instrument" palette.
// Run: node contrast.js   (prints every pair used on the board, with its target)
const lin = (c) => { c /= 255; return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); };
const lum = (hex) => { const n = parseInt(hex.slice(1), 16); return 0.2126 * lin(n >> 16) + 0.7152 * lin((n >> 8) & 255) + 0.0722 * lin(n & 255); };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };

const light = {
  bg: '#F8FAFC', raised: '#FFFFFF', sunken: '#EEF2F5', line: '#DCE2E7', edge: '#77838A',
  text: '#12191F', muted: '#565F65', accent: '#116F81', onAccent: '#FFFFFF', wash: '#E1EFF2',
  amber: '#F4A437', onAmber: '#12191F', amberEdge: '#A9650A', amberWash: '#FDF2DD',
  danger: '#B3261E', onDanger: '#FFFFFF', meterOff: '#C5CDD3', paper: '#FFFFFF',
  accentH: '#0D5E6E', accentP: '#094D5A', dangerWash: '#FBECEA', side: '#F2F5F8', press: '#E2E7EB',
};
const dark = {
  bg: '#0A0E10', raised: '#12181B', sunken: '#060809', line: '#222B30', edge: '#66757D',
  text: '#E8ECEE', muted: '#9AA5AB', accent: '#43D5DC', onAccent: '#04262A', wash: '#0F2B30',
  amber: '#F9B64F', onAmber: '#1B1203', amberEdge: '#F9B64F', amberWash: '#2B200D',
  danger: '#FF8F80', onDanger: '#2B0703', meterOff: '#333F45', paper: '#F3F5F6',
  accentH: '#74E2E7', accentP: '#2CB9C0', dangerWash: '#34130F', side: '#080B0D', press: '#1D262A',
};

// [foreground, background, minimum, what it is used for]
const pairs = (p) => [
  ['text', 'bg', 4.5, 'body text on surface'],
  ['text', 'raised', 4.5, 'body text on raised'],
  ['text', 'sunken', 4.5, 'body text on sunken'],
  ['text', 'wash', 4.5, 'text on selected row'],
  ['muted', 'bg', 4.5, 'muted text on surface'],
  ['muted', 'raised', 4.5, 'muted text on raised'],
  ['muted', 'sunken', 4.5, 'muted text on sunken'],
  ['muted', 'wash', 4.5, 'muted text on selected row'],
  ['accent', 'bg', 4.5, 'accent text / focus ring on surface'],
  ['accent', 'raised', 4.5, 'accent text on raised'],
  ['accent', 'wash', 4.5, 'accent text on selected row'],
  ['onAccent', 'accent', 4.5, 'label on primary button'],
  ['onAmber', 'amber', 4.5, 'text on amber fill'],
  ['text', 'amberWash', 4.5, 'text on attention banner'],
  ['amberEdge', 'bg', 3, 'amber marks (hot segment edge, icons)'],
  ['amberEdge', 'amberWash', 3, 'amber icon / border on banner'],
  ['danger', 'bg', 4.5, 'destructive / error text'],
  ['danger', 'raised', 4.5, 'destructive / error text on raised'],
  ['onDanger', 'danger', 4.5, 'label on destructive button'],
  ['onAccent', 'accentH', 4.5, 'label on primary button, hover'],
  ['onAccent', 'accentP', 4.5, 'label on primary button, pressed'],
  ['danger', 'dangerWash', 4.5, 'destructive label, hover'],
  ['text', 'press', 4.5, 'label on pressed secondary / ghost button'],
  ['text', 'side', 4.5, 'text on desktop sidebar'],
  ['muted', 'side', 4.5, 'muted text on desktop sidebar'],
  ['edge', 'bg', 3, 'control border on surface'],
  ['edge', 'raised', 3, 'control border on raised'],
  ['text', 'meterOff', 3, 'meter: lit vs unlit segment'],
  ['line', 'bg', 0, 'hairline (decorative, no minimum)'],
  ['meterOff', 'bg', 0, 'unlit meter segment (decorative track)'],
];

let fail = 0;
for (const [name, p] of [['LIGHT', light], ['DARK', dark]]) {
  console.log(`\n${name}`);
  for (const [f, b, min, use] of pairs(p)) {
    const r = ratio(p[f], p[b]);
    const ok = r >= min;
    if (!ok) fail++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} ${r.toFixed(2).padStart(5)}:1  ${f} ${p[f]} on ${b} ${p[b]}  (min ${min || '-'})  ${use}`);
  }
}
// Swatch table printed on the board: [role, "on surface" ratio, label colour, "label on it" ratio]
for (const [name, p, onA, onD] of [['LIGHT', light, light.onAccent, light.onDanger], ['DARK', dark, dark.onAccent, dark.onDanger]]) {
  console.log(`\n${name} swatch table (colour on surface | label on colour)`);
  const row = (role, hex, label) => console.log(
    `${role.padEnd(15)} ${hex}  on surface ${ratio(hex, p.bg).toFixed(2).padStart(5)}:1` +
    (label ? `  | ${label} on it ${ratio(label, hex).toFixed(2).padStart(5)}:1` : ''));
  row('Surface', p.bg, p.text); row('Raised', p.raised, p.text); row('Sunken', p.sunken, p.text);
  row('Text', p.text); row('Muted', p.muted); row('Petrol accent', p.accent, onA);
  row('Selection wash', p.wash, p.text); row('Amber', p.amber, p.onAmber); row('Amber edge', p.amberEdge);
  row('Amber wash', p.amberWash, p.text); row('Danger', p.danger, onD); row('Edge', p.edge); row('Hairline', p.line);
  console.log(`Muted on wash ${ratio(p.muted, p.wash).toFixed(2)}:1, muted on raised ${ratio(p.muted, p.raised).toFixed(2)}:1, edge on raised ${ratio(p.edge, p.raised).toFixed(2)}:1`);
}

// The invoice sheet keeps light "paper" ink in both themes.
console.log('\nPAPER (frame 4, dark chrome)');
for (const [f, b, min, use] of [
  [light.text, dark.paper, 4.5, 'ink on paper'],
  [light.muted, dark.paper, 4.5, 'muted ink on paper'],
  [light.accent, dark.paper, 4.5, 'accent on paper'],
  [dark.paper, dark.bg, 3, 'paper edge against dark chrome'],
]) {
  const r = ratio(f, b); if (r < min) fail++;
  console.log(`${r >= min ? 'ok  ' : 'FAIL'} ${r.toFixed(2).padStart(5)}:1  ${f} on ${b}  (min ${min})  ${use}`);
}
console.log(fail ? `\n${fail} pair(s) below target` : '\nAll pairs meet their target.');
process.exit(fail ? 1 : 0);
