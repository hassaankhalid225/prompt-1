// Bazaar Signal palette: WCAG 2.x contrast ratios, measured with the standard
// relative-luminance formula. Run: node contrast.js
// The numbers printed here are the ones shown in the annotation panel of index.html.

const lum = (hex) => {
  const n = parseInt(hex.slice(1), 16);
  const [r, g, b] = [(n >> 16) & 255, (n >> 8) & 255, n & 255].map((v) => {
    v /= 255;
    return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const ratio = (a, b) => {
  const [x, y] = [lum(a), lum(b)];
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05);
};
// Alpha-composite `fg` at opacity `a` over `bg` (used for the glass navigation).
const over = (fg, bg, a) => {
  const f = parseInt(fg.slice(1), 16);
  const b = parseInt(bg.slice(1), 16);
  return (
    '#' +
    [16, 8, 0]
      .map((s) => Math.round(((f >> s) & 255) * a + ((b >> s) & 255) * (1 - a)).toString(16).padStart(2, '0'))
      .join('')
      .toUpperCase()
  );
};

const light = {
  surface: '#F8FAFD', raised: '#FFFFFF', sunken: '#EDF1F6',
  ink: '#11161F', ink2: '#465062', ink3: '#5A6575', edge: '#7C8798',
  vermilion: '#CB380D', teal: '#0E585B', tealTint: '#DDEDED', lime: '#CFEF54',
  danger: '#A8123C', dangerTint: '#FBE4EA',
};
const dark = {
  surface: '#0D1014', raised: '#161B22', sunken: '#1E242D',
  ink: '#E9EBEE', ink2: '#A8B0BC', ink3: '#8791A0', edge: '#64707F',
  vermilion: '#FD8358', teal: '#5ECBCB', tealTint: '#103638', tealBlock: '#0F4245', lime: '#CAE758',
  danger: '#FF8FAB', dangerTint: '#3B1420',
};

// [label, foreground, background, minimum required]
const pairs = {
  light: [
    ['Ink on Surface', light.ink, light.surface, 4.5],
    ['Ink on Raised', light.ink, light.raised, 4.5],
    ['Ink 2 on Surface', light.ink2, light.surface, 4.5],
    ['Ink 2 on Sunken', light.ink2, light.sunken, 4.5],
    ['Ink 3 on Surface', light.ink3, light.surface, 4.5],
    ['Ink 3 on Sunken', light.ink3, light.sunken, 4.5],
    ['Edge (UI boundary) on Surface', light.edge, light.surface, 3],
    ['Edge (UI boundary) on Raised', light.edge, light.raised, 3],
    ['White on Vermilion', '#FFFFFF', light.vermilion, 4.5],
    ['Vermilion text on Surface', light.vermilion, light.surface, 4.5],
    ['Vermilion text on Raised', light.vermilion, light.raised, 4.5],
    ['White on Teal', '#FFFFFF', light.teal, 4.5],
    ['Teal text on Surface', light.teal, light.surface, 4.5],
    ['Teal on Teal tint (Mild score)', light.teal, light.tealTint, 4.5],
    ['Ink on Lime', light.ink, light.lime, 4.5],
    ['Danger text on Surface', light.danger, light.surface, 4.5],
    ['Danger text on Danger tint', light.danger, light.dangerTint, 4.5],
    ['White on Danger', '#FFFFFF', light.danger, 4.5],
    ['Focus ring (Ink) on Surface', light.ink, light.surface, 3],
    ['Ink 2 on glass nav (72% white over Surface)', light.ink2, over('#FFFFFF', light.surface, 0.72), 4.5],
    ['Sidebar secondary #C9E4E4 on Teal', '#C9E4E4', light.teal, 4.5],
    ['Sidebar key outline #7FB9BA on Teal', '#7FB9BA', light.teal, 3],
    ['Ink on Lime (active nav item)', light.ink, light.lime, 4.5],
  ],
  dark: [
    ['Ink on Surface', dark.ink, dark.surface, 4.5],
    ['Ink on Raised', dark.ink, dark.raised, 4.5],
    ['Ink 2 on Surface', dark.ink2, dark.surface, 4.5],
    ['Ink 2 on Raised', dark.ink2, dark.raised, 4.5],
    ['Ink 3 on Surface', dark.ink3, dark.surface, 4.5],
    ['Ink 3 on Raised', dark.ink3, dark.raised, 4.5],
    ['Edge (UI boundary) on Surface', dark.edge, dark.surface, 3],
    ['Edge (UI boundary) on Raised', dark.edge, dark.raised, 3],
    ['Dark text on Vermilion', dark.surface, dark.vermilion, 4.5],
    ['Vermilion text on Surface', dark.vermilion, dark.surface, 4.5],
    ['Vermilion text on Raised', dark.vermilion, dark.raised, 4.5],
    ['Dark text on Teal', dark.surface, dark.teal, 4.5],
    ['Teal text on Surface', dark.teal, dark.surface, 4.5],
    ['Teal on Teal tint (Mild score)', dark.teal, dark.tealTint, 4.5],
    ['Ink on Teal block (rules banner)', dark.ink, dark.tealBlock, 4.5],
    ['Dark text on Lime', dark.surface, dark.lime, 4.5],
    ['Danger text on Surface', dark.danger, dark.surface, 4.5],
    ['Danger text on Danger tint', dark.danger, dark.dangerTint, 4.5],
    ['Dark text on Danger', dark.surface, dark.danger, 4.5],
    ['Focus ring (Lime) on Surface', dark.lime, dark.surface, 3],
  ],
};

const measure = () => {
  const out = {};
  for (const theme of Object.keys(pairs)) {
    out[theme] = pairs[theme].map(([label, fg, bg, min]) => {
      const r = ratio(fg, bg);
      return { label, fg, bg, min, ratio: r, text: r.toFixed(2), pass: r >= min };
    });
  }
  return out;
};

module.exports = { lum, ratio, over, light, dark, pairs, measure };

if (require.main === module) {
  const m = measure();
  for (const theme of Object.keys(m)) {
    console.log(`\n${theme.toUpperCase()}`);
    for (const p of m[theme]) {
      console.log(
        `${p.pass ? 'PASS' : 'FAIL'}  ${p.text.padStart(5)}:1  (min ${p.min})  ${p.label}  ${p.fg} on ${p.bg}`
      );
    }
  }
}
