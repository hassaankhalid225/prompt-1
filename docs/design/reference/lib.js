// Shared helpers for contrast.js, cvd.js and build.js.
// Reads tokens.css so that no script ever retypes a colour.

const fs = require('fs');
const path = require('path');

const TOKENS_FILE = path.join(__dirname, 'tokens.css');

// ---------------------------------------------------------------------------
// tokens.css -> { light: {name: value}, dark: {name: value} }
// ---------------------------------------------------------------------------
function readTokens(file = TOKENS_FILE) {
  const css = fs.readFileSync(file, 'utf8').replace(/\/\*[\s\S]*?\*\//g, '');
  const blocks = [];
  const re = /([^{}]+)\{([^{}]*)\}/g;
  let m;
  while ((m = re.exec(css))) {
    const selector = m[1].trim();
    if (selector.startsWith('@')) continue;
    const decls = {};
    for (const part of m[2].split(';')) {
      const i = part.indexOf(':');
      if (i < 0) continue;
      const name = part.slice(0, i).trim();
      if (name.startsWith('--')) decls[name] = part.slice(i + 1).trim();
    }
    blocks.push({ selector, decls });
  }
  const has = (sel, piece) => sel.split(',').map((s) => s.trim()).includes(piece);
  const shared = {};
  const light = {};
  const dark = {};
  for (const b of blocks) {
    if (has(b.selector, ':root')) Object.assign(has(b.selector, '[data-theme="light"]') ? light : shared, b.decls);
    else if (has(b.selector, '[data-theme="light"]')) Object.assign(light, b.decls);
    if (has(b.selector, '[data-theme="dark"]')) Object.assign(dark, b.decls);
  }
  const resolveAll = (map) => {
    const out = {};
    const resolve = (v, depth = 0) =>
      depth > 8 ? v : v.replace(/var\((--[\w-]+)\)/g, (_, n) => resolve(map[n] ?? `var(${n})`, depth + 1));
    for (const k of Object.keys(map)) out[k] = resolve(map[k]);
    return out;
  };
  return {
    light: resolveAll({ ...shared, ...light }),
    dark: resolveAll({ ...shared, ...light, ...dark }),
    darkOwn: Object.keys(dark),
    lightOwn: Object.keys(light),
    shared: resolveAll(shared),
  };
}

// ---------------------------------------------------------------------------
// Colour maths
// ---------------------------------------------------------------------------
const clamp01 = (v) => Math.min(1, Math.max(0, v));
const toLinear = (c8) => {
  const s = c8 / 255;
  return s <= 0.04045 ? s / 12.92 : Math.pow((s + 0.055) / 1.055, 2.4);
};
const toGamma8 = (lin) => {
  const v = clamp01(lin);
  const s = v <= 0.0031308 ? v * 12.92 : 1.055 * Math.pow(v, 1 / 2.4) - 0.055;
  return Math.round(clamp01(s) * 255);
};

// "#RRGGBB", "#RGB" or "rgba(r, g, b, a)" -> { r, g, b, a } with r, g, b in 0..255
function parseColor(value) {
  const v = String(value).trim();
  let m = /^#([0-9a-f]{6})$/i.exec(v);
  if (m) {
    const n = parseInt(m[1], 16);
    return { r: (n >> 16) & 255, g: (n >> 8) & 255, b: n & 255, a: 1 };
  }
  m = /^#([0-9a-f]{3})$/i.exec(v);
  if (m) {
    const [r, g, b] = m[1].split('').map((c) => parseInt(c + c, 16));
    return { r, g, b, a: 1 };
  }
  m = /^rgba?\(\s*([\d.]+)\s*,\s*([\d.]+)\s*,\s*([\d.]+)\s*(?:,\s*([\d.]+)\s*)?\)$/i.exec(v);
  if (m) return { r: +m[1], g: +m[2], b: +m[3], a: m[4] === undefined ? 1 : +m[4] };
  throw new Error(`Cannot read colour "${value}"`);
}

const toHex = ({ r, g, b }) =>
  '#' + [r, g, b].map((c) => Math.round(c).toString(16).padStart(2, '0')).join('').toUpperCase();

// Lay a (possibly translucent) colour over an opaque one, in sRGB as a browser does.
function over(top, bottom) {
  const t = typeof top === 'string' ? parseColor(top) : top;
  const b = typeof bottom === 'string' ? parseColor(bottom) : bottom;
  return {
    r: t.r * t.a + b.r * (1 - t.a),
    g: t.g * t.a + b.g * (1 - t.a),
    b: t.b * t.a + b.b * (1 - t.a),
    a: 1,
  };
}

function luminance(color) {
  const c = typeof color === 'string' ? parseColor(color) : color;
  return 0.2126 * toLinear(c.r) + 0.7152 * toLinear(c.g) + 0.0722 * toLinear(c.b);
}

// WCAG 2.x contrast ratio between two opaque colours.
function contrast(a, b) {
  const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
  return (hi + 0.05) / (lo + 0.05);
}

// ---------------------------------------------------------------------------
// Colour-vision simulation.
// Matrices: Machado, Oliveira and Fernandes (2009), "A Physiologically-based
// Model for Simulation of Color Vision Deficiency", severity 1.0 (full
// dichromacy). They are applied to linear RGB.
// Greyscale is relative luminance (Rec. 709 weights) written back as a grey.
// ---------------------------------------------------------------------------
const MACHADO_2009 = {
  protanopia: [
    [0.152286, 1.052583, -0.204868],
    [0.114503, 0.786281, 0.099216],
    [-0.003882, -0.048116, 1.051998],
  ],
  deuteranopia: [
    [0.367322, 0.860646, -0.227968],
    [0.280085, 0.672501, 0.047413],
    [-0.01182, 0.04294, 0.968881],
  ],
  tritanopia: [
    [1.255528, -0.076749, -0.178779],
    [-0.078411, 0.930809, 0.147602],
    [0.004733, 0.691367, 0.3039],
  ],
};
const VISIONS = ['normal', 'deuteranopia', 'protanopia', 'tritanopia', 'greyscale'];

function simulate(color, vision) {
  const c = typeof color === 'string' ? parseColor(color) : color;
  if (vision === 'normal') return toHex(c);
  const lin = [toLinear(c.r), toLinear(c.g), toLinear(c.b)];
  if (vision === 'greyscale') {
    const y = toGamma8(0.2126 * lin[0] + 0.7152 * lin[1] + 0.0722 * lin[2]);
    return toHex({ r: y, g: y, b: y });
  }
  const m = MACHADO_2009[vision];
  if (!m) throw new Error(`Unknown vision "${vision}"`);
  const [r, g, b] = m.map((row) => toGamma8(row[0] * lin[0] + row[1] * lin[1] + row[2] * lin[2]));
  return toHex({ r, g, b });
}

// sRGB -> CIE L*a*b* (D65)
function toLab(color) {
  const c = typeof color === 'string' ? parseColor(color) : color;
  const [r, g, b] = [toLinear(c.r), toLinear(c.g), toLinear(c.b)];
  const X = (0.4124564 * r + 0.3575761 * g + 0.1804375 * b) / 0.95047;
  const Y = 0.2126729 * r + 0.7151522 * g + 0.072175 * b;
  const Z = (0.0193339 * r + 0.119192 * g + 0.9503041 * b) / 1.08883;
  const f = (t) => (t > 216 / 24389 ? Math.cbrt(t) : ((24389 / 27) * t + 16) / 116);
  const [fx, fy, fz] = [f(X), f(Y), f(Z)];
  return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)];
}

// CIEDE2000 colour difference
function deltaE00(c1, c2) {
  const [L1, a1, b1] = toLab(c1);
  const [L2, a2, b2] = toLab(c2);
  const rad = Math.PI / 180;
  const deg = 180 / Math.PI;
  const C1 = Math.hypot(a1, b1);
  const C2 = Math.hypot(a2, b2);
  const Cb = (C1 + C2) / 2;
  const G = 0.5 * (1 - Math.sqrt(Cb ** 7 / (Cb ** 7 + 25 ** 7)));
  const a1p = (1 + G) * a1;
  const a2p = (1 + G) * a2;
  const C1p = Math.hypot(a1p, b1);
  const C2p = Math.hypot(a2p, b2);
  const h1p = (Math.atan2(b1, a1p) * deg + 360) % 360;
  const h2p = (Math.atan2(b2, a2p) * deg + 360) % 360;
  const dLp = L2 - L1;
  const dCp = C2p - C1p;
  let dhp = 0;
  if (C1p * C2p !== 0) {
    dhp = h2p - h1p;
    if (dhp > 180) dhp -= 360;
    else if (dhp < -180) dhp += 360;
  }
  const dHp = 2 * Math.sqrt(C1p * C2p) * Math.sin((dhp / 2) * rad);
  const Lbp = (L1 + L2) / 2;
  const Cbp = (C1p + C2p) / 2;
  let hbp = h1p + h2p;
  if (C1p * C2p !== 0) {
    if (Math.abs(h1p - h2p) <= 180) hbp = (h1p + h2p) / 2;
    else hbp = (h1p + h2p + (h1p + h2p < 360 ? 360 : -360)) / 2;
  }
  const T =
    1 -
    0.17 * Math.cos((hbp - 30) * rad) +
    0.24 * Math.cos(2 * hbp * rad) +
    0.32 * Math.cos((3 * hbp + 6) * rad) -
    0.2 * Math.cos((4 * hbp - 63) * rad);
  const dTheta = 30 * Math.exp(-(((hbp - 275) / 25) ** 2));
  const Rc = 2 * Math.sqrt(Cbp ** 7 / (Cbp ** 7 + 25 ** 7));
  const Sl = 1 + (0.015 * (Lbp - 50) ** 2) / Math.sqrt(20 + (Lbp - 50) ** 2);
  const Sc = 1 + 0.045 * Cbp;
  const Sh = 1 + 0.015 * Cbp * T;
  const Rt = -Math.sin(2 * dTheta * rad) * Rc;
  return Math.sqrt(
    (dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh)
  );
}

const BANDS = ['cold', 'mild', 'warm', 'hot'];

module.exports = {
  TOKENS_FILE,
  readTokens,
  parseColor,
  toHex,
  over,
  luminance,
  contrast,
  simulate,
  toLab,
  deltaE00,
  MACHADO_2009,
  VISIONS,
  BANDS,
};
