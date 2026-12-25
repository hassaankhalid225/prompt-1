#!/usr/bin/env node
// WCAG 2.x contrast for every text-on-surface, icon-on-surface and
// control-boundary pair the system uses, in both themes.
//
//   node contrast.js          prints the table, exits 1 if any pair fails
//   node contrast.js --json   the same rows as JSON
//
// Colours are read from tokens.css (see lib.js). Nothing is retyped here:
// a pair is written as token names, and a translucent state layer is laid
// over its base surface before measuring ("layer>base").
//
// Targets
//   4.5  text under 24 px regular or under 18.66 px bold
//   3    large text, control boundaries, focus rings, meaningful graphics
//   info reported but not judged: decoration and disabled text

const { readTokens, parseColor, toHex, over, contrast } = require('./lib');

const TEXT = 4.5;
const GRAPHIC = 3;
const INFO = 0;

// Surfaces a row, a card or a control can sit on.
const BG = '--color-bg';
const BG2 = '--color-bg-2';
const RAISED = '--color-surface-raised';
const PRESSED = '--color-surface-pressed';
const DESK = '--color-desk';
const SEL_BG = '--color-selected-wash>--color-bg';
const SEL_RAISED = '--color-selected-wash>--color-surface-raised';
const HOV_BG = '--state-hover>--color-bg';
const HOV_RAISED = '--state-hover>--color-surface-raised';
const PRS_BG = '--state-pressed>--color-bg';
const PRS_RAISED = '--state-pressed>--color-surface-raised';
const GLASS_BG = '--glass-fill>--color-bg';
const GLASS_RAISED = '--glass-fill>--color-surface-raised';
// Worst case for text on glass: the darkest (Paper) or lightest (Coal) thing that
// can scroll behind the layer is a primary button, so the fill is laid over it.
const GLASS_WORST = '--glass-fill>--color-action';
const GLASS_INK = '--glass-fill>--color-ink';

const ALL_SURFACES = [BG, BG2, RAISED, PRESSED, SEL_BG, SEL_RAISED, HOV_BG, HOV_RAISED, PRS_BG, PRS_RAISED];
const ROW_SURFACES = [BG, BG2, RAISED, SEL_BG, SEL_RAISED, HOV_BG, HOV_RAISED];

// [group, what it is, foreground token, [background specs], target]
const PAIRS = [
  ['Text', 'Primary text', '--color-ink', [...ALL_SURFACES, DESK], TEXT],
  ['Text', 'Secondary text', '--color-ink-2', [...ALL_SURFACES, DESK], TEXT],
  ['Text', 'Tertiary text, placeholder, caption', '--color-ink-3', [...ALL_SURFACES, DESK], TEXT],
  ['Text', 'Label on primary button', '--color-on-action', ['--color-action', '--color-action-hover', '--color-action-pressed'], TEXT],
  ['Text', 'Label on destructive button and overdue flag', '--color-on-crimson', ['--color-crimson-fill', '--color-crimson-fill-hover', '--color-crimson-fill-pressed'], TEXT],
  ['Text', 'Error and overdue text', '--color-crimson', [BG, BG2, RAISED, '--color-crimson-wash', SEL_BG, SEL_RAISED, HOV_BG], TEXT],
  ['Text', 'Text on a filled stamp, a chip that is on', '--color-on-ink', ['--color-ink'], TEXT],
  ['Text', 'Snackbar and tooltip text', '--color-on-inverse', ['--color-inverse'], TEXT],
  ['Text', 'Snackbar secondary text', '--color-on-inverse-2', ['--color-inverse'], TEXT],
  ['Text', 'Label on the glass bar (page behind)', '--color-ink', [GLASS_BG, GLASS_RAISED, '--glass-fill-opaque'], TEXT],
  ['Text', 'Quiet label on the glass bar (page behind)', '--color-ink-2', [GLASS_BG, GLASS_RAISED, '--glass-fill-opaque'], TEXT],
  ['Text', 'Label on glass, worst case (primary button or ink behind, unblurred)', '--color-ink', [GLASS_WORST, GLASS_INK], TEXT],
  ['Text', 'Quiet label, hint and placeholder on glass, worst case', '--color-ink-2', [GLASS_WORST, GLASS_INK], TEXT],
  ['Not judged', 'Tertiary ink on glass, worst case (not used: text on glass is ink or ink-2)', '--color-ink-3', [GLASS_WORST], INFO],

  ['Heat text', 'Cold numeral and word', '--heat-cold-text', ALL_SURFACES, TEXT],
  ['Heat text', 'Mild numeral and word', '--heat-mild-text', ALL_SURFACES, TEXT],
  ['Heat text', 'Warm numeral and word', '--heat-warm-text', ALL_SURFACES, TEXT],
  ['Heat text', 'Hot numeral and word', '--heat-hot-text', ALL_SURFACES, TEXT],

  ['Heat line', 'Cold score line and glyph', '--heat-cold-line', ROW_SURFACES, GRAPHIC],
  ['Heat line', 'Mild score line and glyph', '--heat-mild-line', ROW_SURFACES, GRAPHIC],
  ['Heat line', 'Warm score line and glyph', '--heat-warm-line', ROW_SURFACES, GRAPHIC],
  ['Heat line', 'Hot score line and glyph', '--heat-hot-line', ROW_SURFACES, GRAPHIC],

  ['Boundary', 'Control boundary (field, secondary button, checkbox, chip)', '--color-rule-strong', [BG, BG2, RAISED, SEL_BG, SEL_RAISED, HOV_BG, HOV_RAISED], GRAPHIC],
  ['Boundary', 'Focus ring', '--color-focus', [BG, BG2, RAISED, DESK, SEL_BG, SEL_RAISED], GRAPHIC],
  ['Boundary', 'Selection bar', '--color-selected-bar', [BG, SEL_BG, RAISED, SEL_RAISED, BG2], GRAPHIC],
  ['Boundary', 'Filled control (checked box, switch that is on, primary button) against the page', '--color-action', [BG, BG2, RAISED], GRAPHIC],
  ['Boundary', 'Error field border and error icon', '--color-crimson', [BG, BG2, RAISED, '--color-crimson-wash'], GRAPHIC],
  ['Boundary', 'Destructive button against the page', '--color-crimson-fill', [BG, BG2, RAISED], GRAPHIC],

  ['Graphic', 'Ledger bar that adds, progress line, time-left line', '--color-ink', [BG, BG2, RAISED, SEL_BG], GRAPHIC],
  ['Graphic', 'Ledger hatch that subtracts (stripe colour)', '--color-crimson', [BG, BG2, RAISED], GRAPHIC],
  ['Graphic', 'Time-left line on the snackbar', '--color-on-inverse', ['--color-inverse'], GRAPHIC],
  ['Graphic', 'Icons in secondary ink', '--color-ink-2', [BG, BG2, RAISED], GRAPHIC],
  ['Graphic', 'Icons in tertiary ink', '--color-ink-3', [BG, BG2, RAISED], GRAPHIC],

  ['Brand', 'Ember mark on the ink icon tile', '--brand-ember', ['--brand-ink', '--brand-coal'], GRAPHIC],
  ['Brand', 'Ember mark on paper', '--brand-ember', ['--brand-paper'], GRAPHIC],
  ['Brand', 'Paper mark on the ink icon tile', '--brand-paper', ['--brand-ink'], GRAPHIC],
  ['Brand', 'Ink mark on paper', '--brand-ink', ['--brand-paper'], GRAPHIC],

  ['Not judged', 'Hairline rule (structure only, never the only cue)', '--color-rule', [BG, RAISED], INFO],
  ['Not judged', 'Skeleton block', '--color-skeleton', [BG, RAISED], INFO],
  ['Not judged', 'Disabled text (exempt under WCAG 1.4.3)', '--color-ink-disabled', [BG, '--color-disabled-fill'], INFO],
  ['Not judged', 'Selection wash against the page (the bar carries the 3:1)', SEL_BG, [BG], INFO],
];

function resolveSpec(tokens, spec) {
  const layers = spec.split('>').map((name) => {
    if (!(name in tokens)) throw new Error(`Token ${name} is not defined in tokens.css`);
    return parseColor(tokens[name]);
  });
  let base = layers[layers.length - 1];
  if (base.a !== 1) throw new Error(`Base surface in "${spec}" must be opaque`);
  for (let i = layers.length - 2; i >= 0; i -= 1) base = over(layers[i], base);
  return base;
}

function label(spec) {
  return spec
    .split('>')
    .map((s) => s.replace(/^--(color-|state-)?/, ''))
    .join(' over ');
}

function run() {
  const all = readTokens();
  const rows = [];
  for (const [themeName, tokens] of [['Paper', all.light], ['Coal', all.dark]]) {
    for (const [group, what, fgSpec, bgSpecs, target] of PAIRS) {
      for (const bgSpec of bgSpecs) {
        const bg = resolveSpec(tokens, bgSpec);
        const fgRaw = resolveSpec(tokens, fgSpec.includes('>') ? fgSpec : `${fgSpec}`);
        const fg = fgRaw.a === 1 ? fgRaw : over(fgRaw, bg);
        const ratio = contrast(fg, bg);
        rows.push({
          theme: themeName,
          group,
          what,
          fg: label(fgSpec),
          bg: label(bgSpec),
          fgHex: toHex(fg),
          bgHex: toHex(bg),
          ratio: Math.floor(ratio * 100) / 100, // round down, never up
          target,
          pass: target === INFO ? null : ratio >= target,
        });
      }
    }
  }
  return rows;
}

function print(rows) {
  const w = { theme: 5, what: 44, fg: 18, bg: 34, hex: 17 };
  const cut = (s, n) => (s.length > n ? s.slice(0, n - 1) + '…' : s.padEnd(n));
  let lastKey = '';
  for (const r of rows) {
    const key = `${r.theme} / ${r.group}`;
    if (key !== lastKey) {
      console.log(`\n${key}`);
      console.log(
        `  ${'what'.padEnd(w.what)} ${'foreground'.padEnd(w.fg)} ${'on'.padEnd(w.bg)} ${'fg / bg'.padEnd(w.hex)} ratio   need  result`
      );
      lastKey = key;
    }
    const result = r.pass === null ? 'info' : r.pass ? 'pass' : 'FAIL';
    console.log(
      `  ${cut(r.what, w.what)} ${cut(r.fg, w.fg)} ${cut(r.bg, w.bg)} ${(r.fgHex + ' ' + r.bgHex).padEnd(w.hex)} ${r.ratio
        .toFixed(2)
        .padStart(5)}  ${r.target ? r.target.toFixed(1).padStart(5) : '    -'}  ${result}`
    );
  }
}

function summary(rows) {
  const judged = rows.filter((r) => r.pass !== null);
  const failed = judged.filter((r) => !r.pass);
  const lowest = (theme, target) =>
    judged
      .filter((r) => r.theme === theme && r.target === target)
      .reduce((min, r) => (min === null || r.ratio < min.ratio ? r : min), null);
  console.log('\nSummary');
  console.log(`  ${judged.length} pairs judged, ${rows.length - judged.length} reported for information.`);
  for (const theme of ['Paper', 'Coal']) {
    const t = lowest(theme, TEXT);
    const g = lowest(theme, GRAPHIC);
    console.log(`  ${theme}: lowest text pair ${t.ratio.toFixed(2)} (${t.fg} on ${t.bg}); lowest 3:1 pair ${g.ratio.toFixed(2)} (${g.fg} on ${g.bg}).`);
  }
  if (failed.length) {
    console.log(`\n  ${failed.length} PAIR(S) FAIL:`);
    for (const r of failed) console.log(`    ${r.theme}: ${r.fg} on ${r.bg} = ${r.ratio.toFixed(2)}, needs ${r.target}`);
  } else {
    console.log('  Every judged pair meets its target.');
  }
  console.log(
    '  Glass: the worst case is computed (the fill laid over the primary button colour, no blur).' +
      '\n  Not measured: rendered pixels of text on glass over real content; .no-glass makes it opaque.'
  );
  return failed.length;
}

if (require.main === module) {
  const rows = run();
  if (process.argv.includes('--json')) {
    console.log(JSON.stringify(rows, null, 2));
    process.exit(rows.some((r) => r.pass === false) ? 1 : 0);
  }
  print(rows);
  process.exit(summary(rows) ? 1 : 0);
}

module.exports = { run, resolveSpec };
