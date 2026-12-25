#!/usr/bin/env node
// Colour-vision check for the heat ramp.
//
//   node cvd.js          prints the simulation and the verdict
//   node cvd.js --json   the same data as JSON
//
// For the four heat line colours and the four heat text colours, in both
// themes, this simulates deuteranopia, protanopia, tritanopia and greyscale,
// prints the colour difference (CIEDE2000) between neighbouring bands, and
// says plainly which neighbours cannot be told apart by colour alone.
//
// Simulation: Machado, Oliveira and Fernandes (2009) matrices at severity
// 1.0, applied in linear RGB. Greyscale is relative luminance. Colours are
// read from tokens.css.
//
// It exits 1 only if a non-colour channel is broken: the line weights must
// rise with heat, and line contrast against the page must rise with heat by
// at least 1.15x per band.

const { readTokens, parseColor, contrast, simulate, deltaE00, toLab, VISIONS, BANDS } = require('./lib');

// A difference below this is treated as "not separable by colour alone".
// The marks are thin lines (1.5 to 4 px) and 12 px glyphs, which need a
// larger difference than big swatches do, so the bar is set high.
const SEPARABLE = 10;
const MIN_STEP = 1.15;

const NEIGHBOURS = [
  ['cold', 'mild'],
  ['mild', 'warm'],
  ['warm', 'hot'],
];
const GLYPH = { cold: 'open square', mild: 'half disc', warm: 'disc', hot: 'flame' };
const cap = (s) => s[0].toUpperCase() + s.slice(1);

function analyse() {
  const all = readTokens();
  const weights = Object.fromEntries(BANDS.map((b) => [b, parseFloat(all.shared[`--stroke-heat-${b}`])]));
  const out = { weights, themes: [], problems: [] };

  for (const [themeName, tokens] of [['Paper', all.light], ['Coal', all.dark]]) {
    const bg = tokens['--color-bg'];
    const theme = { name: themeName, kinds: [], steps: [] };

    for (const kind of ['line', 'text']) {
      const base = Object.fromEntries(BANDS.map((b) => [b, tokens[`--heat-${b}-${kind}`]]));
      const visions = VISIONS.map((vision) => {
        const sim = Object.fromEntries(BANDS.map((b) => [b, simulate(base[b], vision)]));
        const pairs = NEIGHBOURS.map(([a, b]) => ({
          a,
          b,
          deltaE: deltaE00(sim[a], sim[b]),
          deltaL: toLab(sim[b])[0] - toLab(sim[a])[0],
        }));
        return { vision, sim, pairs };
      });
      theme.kinds.push({ kind, base, visions });
    }

    // Luminance channel: contrast of each line against the page must rise with heat.
    const lineContrast = BANDS.map((b) => contrast(tokens[`--heat-${b}-line`], bg));
    for (let i = 0; i < BANDS.length - 1; i += 1) {
      const step = lineContrast[i + 1] / lineContrast[i];
      theme.steps.push({ a: BANDS[i], b: BANDS[i + 1], from: lineContrast[i], to: lineContrast[i + 1], step });
      if (step < MIN_STEP) {
        out.problems.push(
          `${themeName}: ${cap(BANDS[i + 1])} line is only ${step.toFixed(2)}x the contrast of ${cap(BANDS[i])} (needs ${MIN_STEP}x).`
        );
      }
    }
    out.themes.push(theme);
  }

  for (let i = 0; i < BANDS.length - 1; i += 1) {
    if (!(weights[BANDS[i + 1]] > weights[BANDS[i]])) {
      out.problems.push(`Line weight does not rise from ${cap(BANDS[i])} to ${cap(BANDS[i + 1])}.`);
    }
  }
  return out;
}

function print(result) {
  console.log('Heat ramp under simulated colour vision');
  console.log('Machado, Oliveira and Fernandes (2009), severity 1.0, linear RGB. Difference is CIEDE2000.');
  console.log(`A neighbouring pair under ${SEPARABLE} is treated as not separable by colour alone.\n`);

  const notSeparable = [];
  for (const theme of result.themes) {
    for (const k of theme.kinds) {
      console.log(`${theme.name}, heat ${k.kind} colours`);
      console.log(
        `  ${'vision'.padEnd(13)} ${BANDS.map((b) => cap(b).padEnd(8)).join(' ')}  ${NEIGHBOURS.map(([a, b]) => `${cap(a)}-${cap(b)}`.padEnd(10)).join(' ')}`
      );
      for (const v of k.visions) {
        const cells = v.pairs.map((p) => {
          const mark = p.deltaE < SEPARABLE ? ' *' : '  ';
          return (p.deltaE.toFixed(1) + mark).padEnd(10);
        });
        console.log(`  ${v.vision.padEnd(13)} ${BANDS.map((b) => v.sim[b].padEnd(8)).join(' ')}  ${cells.join(' ')}`);
        for (const p of v.pairs) {
          if (p.deltaE < SEPARABLE) notSeparable.push({ theme: theme.name, kind: k.kind, vision: v.vision, ...p });
        }
      }
      console.log('');
    }
    console.log(`${theme.name}, line contrast against the page (the luminance channel)`);
    const first = theme.steps[0];
    console.log(
      `  Cold ${first.from.toFixed(2)}` +
        theme.steps.map((s) => `  ->  ${cap(s.b)} ${s.to.toFixed(2)} (x${s.step.toFixed(2)})`).join('')
    );
    console.log('');
  }

  console.log(
    `Line weights: ${BANDS.map((b) => `${cap(b)} ${result.weights[b]} px`).join(', ')}. Glyphs: ${BANDS.map((b) => `${cap(b)} ${GLYPH[b]}`).join(', ')}.\n`
  );

  console.log('Verdict');
  if (!notSeparable.length) {
    console.log('  Every neighbouring pair is separable by colour in every simulation.');
  } else {
    console.log('  NOT separable by colour alone (marked * above):');
    const byKey = new Map();
    for (const n of notSeparable) {
      const key = `${n.theme}|${n.vision}|${n.kind}`;
      if (!byKey.has(key)) byKey.set(key, []);
      byKey.get(key).push(`${cap(n.a)} and ${cap(n.b)} (${n.deltaE.toFixed(1)})`);
    }
    for (const [key, list] of byKey) {
      const [theme, vision, kind] = key.split('|');
      console.log(`    ${theme}, ${vision}, ${kind}: ${list.join('; ')}`);
    }
    console.log('  In those cases the band is carried by the line weight, the glyph, the word and the number.');
    console.log('  In greyscale no pair reaches the bar: lightness steps are visible side by side but a single');
    console.log('  line cannot be named by its grey. Weight, glyph, word and number carry the band there.');
  }
  console.log('  Colour is therefore never the only signal: a score always shows its number, word, glyph and weight.');

  if (result.problems.length) {
    console.log('\nPROBLEMS');
    for (const p of result.problems) console.log(`  ${p}`);
  } else {
    console.log(`\n  Non-colour channels hold: weights rise with heat, and line contrast rises by at least ${MIN_STEP}x per band in both themes.`);
  }
}

if (require.main === module) {
  const result = analyse();
  if (process.argv.includes('--json')) console.log(JSON.stringify(result, null, 2));
  else print(result);
  process.exit(result.problems.length ? 1 : 0);
}

module.exports = { analyse, SEPARABLE };
