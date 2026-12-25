#!/usr/bin/env node
// Screenshots every [data-frame] element of the reference board and checks it.
//
//   node shoot.js                      all pages: system, phone, desktop, client
//   node shoot.js phone.html           one page (or several)
//   node shoot.js --frame brand        only frames whose name contains "brand"
//   node shoot.js --check              run the checks, write no PNG
//
// Output: frames/<name>.png at device scale factor 2, taken with
// locator.screenshot(), so each PNG is exactly its frame.
//
// It exits with code 1, naming the page and the frame, when:
//   1. an element reaches outside its frame;
//   2. text is cut off by overflow hidden, clip, auto or scroll, and the
//      clipping element does not carry an ellipsis class
//      (.truncate, .clamp-2, .clamp-3);
//   3. a font fails to load, or text falls back to a font that is not one of
//      the @font-face families of the board;
//   4. the page asks for anything that is not a local file;
//   5. text is smaller than 12 CSS px (SVG text is measured at its drawn size);
//   6. a frame name is used twice, a frame has no size, or an inline
//      <use href="#id"> points at a symbol that is not in the page;
//   7. the CSS of the board uses a physical left or right property, or a
//      four-value padding / margin / inset / border-width whose second and
//      fourth values differ (a hidden left and right);
//   8. something a person presses is smaller than the target size: 48 x 48
//      CSS px in a frame 768 wide or less (touch), 24 x 24 in a wider frame
//      (pointer, WCAG 2.2 SC 2.5.8). The transparent ::before / ::after hit
//      area of a control counts. A link inside a sentence is exempt, as in
//      the success criterion.
//
// Two explicit opt-outs, both visible in the markup and counted in the report:
//   data-scroll   on a scroll container whose content is meant to continue
//                 past its edge (a list under the phone bar). Inside it the
//                 overflow check is off, and text is checked for cuts only
//                 where its box lies fully inside the visible part of the
//                 container. Text size, font and target size ARE checked
//                 inside it, on every node, visible or scrolled away.
//   data-bleed    on a decorative element that is meant to run off the frame.
//
// A missing page is skipped, with a note. PNGs are written even when a check
// fails, so the problem can be looked at; the exit code still says it failed.

const fs = require('fs');
const path = require('path');
const { pathToFileURL } = require('url');
const { chromium } = require('playwright');

const DIR = __dirname;
const OUT = path.join(DIR, 'frames');
const PAGES = ['system.html', 'phone.html', 'desktop.html', 'client.html'];
const SCALE = 2;
const MIN_TEXT_PX = 12;
const TOUCH_FRAME_MAX = 768; // a frame this wide or narrower is a touch layout
const TARGET_TOUCH = 48;
const TARGET_POINTER = 24;
const MAX_DEVICE_PX = 16000; // Chromium cannot capture a taller image in one piece

const args = process.argv.slice(2);
const checkOnly = args.includes('--check');
const frameFilter = args.includes('--frame') ? args[args.indexOf('--frame') + 1] : null;
const pagesAsked = args.filter((a, i) => a.endsWith('.html') && args[i - 1] !== '--frame');

// ---------------------------------------------------------------------------
// Static lint: physical left / right in CSS (run on the source text, because
// the browser's own model expands `inset` into top, right, bottom and left).
// ---------------------------------------------------------------------------
const PHYSICAL = [
  /(?:^|[;{\s])(?:margin|padding|border)-(?:left|right)(?:-[a-z]+)*\s*:/g,
  /(?:^|[;{\s])(?:left|right)\s*:/g,
  /(?:^|[;{\s])border-(?:top|bottom)-(?:left|right)-radius\s*:/g,
  /(?:^|[;{\s])(?:text-align|float|clear)\s*:\s*(?:left|right)\b/g,
  /(?:^|[;{\s])(?:scroll-)?(?:margin|padding)-(?:left|right)\s*:/g,
];

// Splits a CSS value at top-level spaces: "var(--a) calc(1px + 2px) 0" -> 3 parts.
function splitValue(value) {
  const parts = [];
  let depth = 0;
  let cur = '';
  for (const ch of value.trim()) {
    if (ch === '(') depth += 1;
    if (ch === ')') depth -= 1;
    if (/\s/.test(ch) && depth === 0) {
      if (cur) parts.push(cur);
      cur = '';
    } else cur += ch;
  }
  if (cur) parts.push(cur);
  return parts;
}
const FOUR_SIDED = /(?:^|[;{\s])((?:scroll-)?(?:padding|margin)|inset|border-width|border-style|border-color)\s*:\s*([^;{}]+)/g;

function lintCss(text, where) {
  const problems = [];
  const clean = text.replace(/\/\*[\s\S]*?\*\//g, (m) => m.replace(/[^\n]/g, ' '));
  FOUR_SIDED.lastIndex = 0;
  let f;
  while ((f = FOUR_SIDED.exec(clean))) {
    const parts = splitValue(f[2].replace(/!important/, ''));
    if (parts.length === 4 && parts[1] !== parts[3]) {
      const line = clean.slice(0, f.index).split('\n').length;
      problems.push(`${where}:${line} uses a four-value shorthand with different second and fourth values: "${f[1]}: ${parts.join(' ')}" (write ${f[1].replace(/-(width|style|color)$/, '')}-block and -inline)`);
    }
  }
  for (const re of PHYSICAL) {
    re.lastIndex = 0;
    let m;
    while ((m = re.exec(clean))) {
      const line = clean.slice(0, m.index).split('\n').length;
      problems.push(`${where}:${line} uses a physical property: "${m[0].trim().replace(/^[;{]\s*/, '')}" (use the logical one: inline-start / inline-end)`);
    }
  }
  return [...new Set(problems)];
}

function lintPage(file) {
  const problems = [];
  const html = fs.readFileSync(path.join(DIR, file), 'utf8');
  const seen = new Set();
  const lintFile = (cssFile) => {
    const full = path.join(DIR, cssFile);
    if (seen.has(full) || !fs.existsSync(full)) return;
    seen.add(full);
    const css = fs.readFileSync(full, 'utf8');
    if (!/^\/\* Generated by build\.js/.test(css)) problems.push(...lintCss(css, cssFile));
    for (const m of css.matchAll(/@import\s+(?:url\()?["']?([^"')]+)["']?\)?/g)) lintFile(path.join(path.dirname(cssFile), m[1]));
  };
  for (const m of html.matchAll(/<link[^>]+href="([^"]+\.css)"/g)) lintFile(m[1]);
  for (const m of html.matchAll(/<style[^>]*>([\s\S]*?)<\/style>/g)) {
    const line = html.slice(0, m.index).split('\n').length - 1;
    problems.push(...lintCss('\n'.repeat(line) + m[1], `${file} <style>`));
  }
  for (const m of html.matchAll(/\sstyle="([^"]*)"/g)) {
    const line = html.slice(0, m.index).split('\n').length;
    problems.push(...lintCss(m[1], `${file}:${line} style attribute`).map((p) => p.replace(/:1 uses/, ' uses')));
  }
  return problems;
}

// ---------------------------------------------------------------------------
// In-page checks. Runs in the browser; returns plain data.
// ---------------------------------------------------------------------------
function inspectPage({ minText, touchMax, targetTouch, targetPointer }) {
  const ELLIPSIS = ['truncate', 'clamp-2', 'clamp-3'];
  const EPS = 1;
  const clips = (v) => v === 'hidden' || v === 'clip' || v === 'auto' || v === 'scroll';
  const describe = (el) => {
    const cls = typeof el.className === 'string' && el.className.trim() ? '.' + el.className.trim().split(/\s+/).slice(0, 3).join('.') : '';
    return `<${el.tagName.toLowerCase()}${el.id ? '#' + el.id : ''}${cls}>`;
  };
  const snippet = (s) => {
    const t = s.replace(/\s+/g, ' ').trim();
    return t.length > 48 ? t.slice(0, 45) + '...' : t;
  };
  const paddingBox = (el, cs) => {
    const r = el.getBoundingClientRect();
    return {
      left: r.left + parseFloat(cs.borderLeftWidth),
      right: r.right - parseFloat(cs.borderRightWidth),
      top: r.top + parseFloat(cs.borderTopWidth),
      bottom: r.bottom - parseFloat(cs.borderBottomWidth),
    };
  };

  const declared = new Set([...document.fonts].map((f) => f.family.replace(/^["']|["']$/g, '')));
  const fontErrors = [...document.fonts].filter((f) => f.status === 'error').map((f) => `${f.family} ${f.weight} ${f.style}`);
  const frames = [...document.querySelectorAll('[data-frame]')];
  const names = frames.map((f) => f.getAttribute('data-frame'));
  const result = { fontErrors, declared: [...declared], frames: [], pageProblems: [] };

  for (const name of new Set(names)) {
    if (names.filter((n) => n === name).length > 1) result.pageProblems.push(`frame name "${name}" is used more than once`);
    if (!/^[a-z0-9][a-z0-9-]*$/.test(name)) result.pageProblems.push(`frame name "${name}" must be lower case letters, digits and hyphens`);
  }
  for (const use of document.querySelectorAll('use')) {
    const href = use.getAttribute('href') || use.getAttribute('xlink:href') || '';
    if (!href.startsWith('#')) result.pageProblems.push(`<use href="${href}"> points outside the page; paste the sprite inline or use the .icon classes`);
    else if (!document.getElementById(href.slice(1))) result.pageProblems.push(`<use href="${href}"> has no matching symbol in the page`);
  }

  for (const frame of frames) {
    const name = frame.getAttribute('data-frame');
    const fr = frame.getBoundingClientRect();
    const problems = [];
    const add = (p) => { if (!problems.includes(p) && problems.length < 40) problems.push(p); };
    let checkedText = 0;
    let checkedInScroll = 0;
    let checkedTargets = 0;
    let exempt = frame.querySelectorAll('[data-scroll], [data-bleed]').length;
    if (fr.width < 1 || fr.height < 1) add('the frame has no size');

    // The clip boxes that apply to a node: every clipping ancestor up to the frame.
    const clipChain = (el) => {
      const chain = [];
      for (let a = el; a && a !== frame.parentElement; a = a.parentElement) {
        const cs = getComputedStyle(a);
        const x = clips(cs.overflowX);
        const y = clips(cs.overflowY);
        if (x || y) chain.push({ el: a, x, y, box: paddingBox(a, cs) });
        if (a === frame) break;
      }
      return chain;
    };

    // 1. Elements that reach outside the frame.
    const walker = document.createTreeWalker(frame, NodeFilter.SHOW_ELEMENT, {
      acceptNode(el) {
        if (el.hasAttribute('data-scroll') || el.hasAttribute('data-bleed')) return NodeFilter.FILTER_REJECT;
        if (el.namespaceURI === 'http://www.w3.org/2000/svg' && el.tagName.toLowerCase() !== 'svg') return NodeFilter.FILTER_REJECT;
        return NodeFilter.FILTER_ACCEPT;
      },
    });
    for (let el = walker.nextNode(); el; el = walker.nextNode()) {
      const cs = getComputedStyle(el);
      if (cs.display === 'none' || cs.visibility === 'hidden' || cs.display === 'contents') continue;
      const r = el.getBoundingClientRect();
      if (r.width === 0 && r.height === 0) continue;
      if (el.classList.contains('vh')) continue;
      // Clip the element's box by the ancestors that clip, but not by the frame itself.
      const v = { left: r.left, right: r.right, top: r.top, bottom: r.bottom };
      for (const c of clipChain(el.parentElement || frame)) {
        if (c.el === frame) continue;
        if (c.x) { v.left = Math.max(v.left, c.box.left); v.right = Math.min(v.right, c.box.right); }
        if (c.y) { v.top = Math.max(v.top, c.box.top); v.bottom = Math.min(v.bottom, c.box.bottom); }
      }
      if (v.right <= v.left || v.bottom <= v.top) continue;
      const over = [];
      if (v.left < fr.left - EPS) over.push(`${Math.round(fr.left - v.left)} px past the start edge`);
      if (v.right > fr.right + EPS) over.push(`${Math.round(v.right - fr.right)} px past the end edge`);
      if (v.top < fr.top - EPS) over.push(`${Math.round(fr.top - v.top)} px above the top`);
      if (v.bottom > fr.bottom + EPS) over.push(`${Math.round(v.bottom - fr.bottom)} px below the bottom`);
      if (over.length) add(`overflow: ${describe(el)} is ${over.join(', ')}`);
    }

    // 2. Text that is cut, 3. text in an undeclared font, 5. text under the minimum size.
    const texts = document.createTreeWalker(frame, NodeFilter.SHOW_TEXT);
    const range = document.createRange();
    for (let node = texts.nextNode(); node; node = texts.nextNode()) {
      if (!node.nodeValue.trim()) continue;
      const parent = node.parentElement;
      if (!parent || parent.closest('.vh, script, style, template, title, desc')) continue;
      const cs = getComputedStyle(parent);
      if (cs.display === 'none' || cs.visibility === 'hidden') continue;
      range.selectNodeContents(node);
      const rects = [...range.getClientRects()].filter((q) => q.width > 0.5 && q.height > 0.5);
      if (!rects.length) continue;

      // Size and font are checked on EVERY text node: inside data-scroll,
      // inside data-bleed and inside SVG too. SVG text is drawn in user units,
      // so its size is scaled by how large the SVG is drawn.
      let size = parseFloat(cs.fontSize);
      const svg = parent.closest('svg');
      if (svg && parent.getScreenCTM) {
        const m = parent.getScreenCTM();
        if (m) size *= Math.sqrt(Math.abs(m.a * m.d - m.b * m.c));
      }
      checkedText += 1;
      if (size < minText - 0.01) add(`small text: "${snippet(node.nodeValue)}" in ${describe(parent)} is ${Math.round(size * 100) / 100} px (minimum ${minText})`);

      const family = cs.fontFamily.split(',')[0].trim().replace(/^["']|["']$/g, '');
      if (!declared.has(family)) add(`font: "${snippet(node.nodeValue)}" in ${describe(parent)} is set in "${family}", which is not a font of the board`);

      // Cut text. Not judged in SVG or in a data-bleed element. Inside a
      // data-scroll container it is judged only for text that lies fully
      // inside the visible part of that container: the text that the
      // container's own edge cuts is the scrolling, not a mistake.
      if (svg || parent.closest('[data-bleed]')) continue;
      const scroller = parent.closest('[data-scroll]');
      let scrollBox = null;
      if (scroller) {
        scrollBox = paddingBox(scroller, getComputedStyle(scroller));
        scrollBox.top = Math.max(scrollBox.top, fr.top);
        scrollBox.bottom = Math.min(scrollBox.bottom, fr.bottom);
        scrollBox.left = Math.max(scrollBox.left, fr.left);
        scrollBox.right = Math.min(scrollBox.right, fr.right);
        const inside = rects.every((q) => q.top >= scrollBox.top - EPS && q.bottom <= scrollBox.bottom + EPS && q.left >= scrollBox.left - EPS && q.right <= scrollBox.right + EPS);
        if (!inside) continue;
        checkedInScroll += 1;
      }

      // Judge the part of each line that holds the letters, not the whole line
      // box: a tall line box inside a short control is not cut text.
      const half = size * 0.36;
      for (const c of clipChain(parent)) {
        // An ellipsis class says the cut is meant; nothing further out can cut this text more.
        if (ELLIPSIS.some((k) => c.el.classList.contains(k))) break;
        // The scroll container and what is outside it cannot cut text that is fully inside its visible part.
        if (scroller && (c.el === scroller || c.el.contains(scroller))) break;
        let cut = null;
        for (const q of rects) {
          const mid = (q.top + q.bottom) / 2;
          if (c.x && (q.left < c.box.left - EPS || q.right > c.box.right + EPS)) cut = 'sideways';
          else if (c.y && (mid - half < c.box.top - EPS || mid + half > c.box.bottom + EPS)) cut = 'vertically';
          if (cut) break;
        }
        if (cut) {
          const by = c.el === frame ? 'the frame' : describe(c.el);
          add(`cut text: "${snippet(node.nodeValue)}" in ${describe(parent)} is cut ${cut} by ${by}; make it fit, or give that element .truncate or .clamp-2`);
          break;
        }
      }
    }

    // 8. Target size. The hit area of a control is its border box joined with
    // the boxes of its absolutely positioned ::before and ::after.
    const minTarget = fr.width <= touchMax + 0.5 ? targetTouch : targetPointer;
    const PRESSABLE = 'button, a[href], input:not([type="hidden"]), select, textarea, summary, [role="button"], [role="tab"], [role="switch"], [role="checkbox"], [role="radio"], [role="menuitem"], [role="menuitemradio"], [role="option"], [role="link"], [tabindex]:not([tabindex="-1"]), label.check, .switch';
    const hitBox = (el) => {
      const r = el.getBoundingClientRect();
      const cs = getComputedStyle(el);
      const pad = { left: r.left + parseFloat(cs.borderLeftWidth), right: r.right - parseFloat(cs.borderRightWidth), top: r.top + parseFloat(cs.borderTopWidth), bottom: r.bottom - parseFloat(cs.borderBottomWidth) };
      const box = { left: r.left, right: r.right, top: r.top, bottom: r.bottom };
      if (cs.position === 'static') return box; // its pseudo-elements are positioned against another box
      for (const pseudo of ['::before', '::after']) {
        const ps = getComputedStyle(el, pseudo);
        if (ps.content === 'none' || ps.position !== 'absolute' || ps.display === 'none' || ps.pointerEvents === 'none') continue;
        const t = parseFloat(ps.top), b = parseFloat(ps.bottom), l = parseFloat(ps.left), ri = parseFloat(ps.right);
        if ([t, b, l, ri].some(Number.isNaN)) continue;
        box.left = Math.min(box.left, pad.left + l);
        box.right = Math.max(box.right, pad.right - ri);
        box.top = Math.min(box.top, pad.top + t);
        box.bottom = Math.max(box.bottom, pad.bottom - b);
      }
      return box;
    };
    for (const el of frame.querySelectorAll(PRESSABLE)) {
      if (el.closest('.vh, [data-bleed], [aria-hidden="true"], svg')) continue;
      if (el.disabled || el.classList.contains('is-disabled') || el.getAttribute('aria-disabled') === 'true') continue;
      // A pressable thing inside another one (a switch inside its row button, a
      // radio inside its label) is reached through the outer one.
      const outer = el.parentElement && el.parentElement.closest(PRESSABLE);
      if (outer && frame.contains(outer)) continue;
      const cs = getComputedStyle(el);
      if (cs.display === 'none' || cs.visibility === 'hidden' || cs.pointerEvents === 'none') continue;
      const r = el.getBoundingClientRect();
      if (r.width === 0 && r.height === 0) continue;
      // WCAG 2.5.8 "inline" exception: a link in a sentence.
      if (cs.display === 'inline' && el.tagName === 'A' && [...el.parentElement.childNodes].some((n) => n.nodeType === 3 && n.nodeValue.trim().length > 1) && !el.classList.contains('link')) continue;
      const b = hitBox(el);
      const w = b.right - b.left;
      const h = b.bottom - b.top;
      checkedTargets += 1;
      if (w < minTarget - 0.5 || h < minTarget - 0.5) {
        const label = snippet(el.getAttribute('aria-label') || el.textContent || '');
        add(`target size: ${describe(el)} "${label}" is ${Math.round(w * 10) / 10} x ${Math.round(h * 10) / 10} px (minimum ${minTarget} x ${minTarget})`);
      }
    }

    result.frames.push({ name, width: fr.width, height: fr.height, problems, exempt, checkedText, checkedInScroll, checkedTargets, minTarget });
  }
  return result;
}

// ---------------------------------------------------------------------------
// A frame taller than Chromium can capture in one piece is shot in bands and
// joined in a canvas, in a separate blank page.
// ---------------------------------------------------------------------------
async function shootTall(page, browser, locator, file) {
  const box = await locator.boundingBox();
  const scroll = await page.evaluate(() => ({ x: window.scrollX, y: window.scrollY }));
  const band = Math.floor(MAX_DEVICE_PX / SCALE / 2);
  const parts = [];
  for (let y = 0; y < box.height; y += band) {
    const h = Math.min(band, box.height - y);
    const buf = await page.screenshot({
      animations: 'disabled',
      fullPage: true,
      clip: { x: box.x + scroll.x, y: box.y + scroll.y + y, width: box.width, height: h },
    });
    parts.push({ y: Math.round(y * SCALE), data: buf.toString('base64') });
  }
  const joiner = await browser.newPage();
  const dataUrl = await joiner.evaluate(async ({ parts, width, height }) => {
    const canvas = document.createElement('canvas');
    canvas.width = width;
    canvas.height = height;
    const ctx = canvas.getContext('2d');
    for (const p of parts) {
      const img = new Image();
      img.src = 'data:image/png;base64,' + p.data;
      await img.decode();
      ctx.drawImage(img, 0, p.y);
    }
    return canvas.toDataURL('image/png');
  }, { parts, width: Math.round(box.width * SCALE), height: Math.round(box.height * SCALE) });
  await joiner.close();
  fs.writeFileSync(file, Buffer.from(dataUrl.split(',')[1], 'base64'));
}

// ---------------------------------------------------------------------------
async function main() {
  const pages = (pagesAsked.length ? pagesAsked : PAGES).map((p) => path.basename(p));
  const failures = [];
  const written = [];
  const allNames = new Map();
  if (!checkOnly) fs.mkdirSync(OUT, { recursive: true });

  const browser = await chromium.launch();
  const context = await browser.newContext({ deviceScaleFactor: SCALE, viewport: { width: 1600, height: 1000 }, reducedMotion: 'no-preference' });
  // Nothing but local files may load. Anything else is refused and reported.
  await context.route('**/*', (route) => {
    const url = route.request().url();
    return url.startsWith('file:') ? route.continue() : route.abort('blockedbyclient');
  });

  for (const file of pages) {
    const full = path.join(DIR, file);
    if (!fs.existsSync(full)) {
      console.log(`skip  ${file} (not there yet)`);
      continue;
    }
    const fail = (frame, text) => {
      failures.push(frame ? `${file}  frame "${frame}"  ${text}` : `${file}  ${text}`);
    };
    for (const p of lintPage(file)) fail(null, p);

    const page = await context.newPage();
    const requests = [];
    page.on('request', (r) => {
      const url = r.url();
      if (!url.startsWith('file:') && !url.startsWith('data:') && !url.startsWith('blob:') && !url.startsWith('about:')) requests.push(url);
    });
    page.on('requestfailed', (r) => {
      if (r.url().startsWith('file:')) fail(null, `could not load ${decodeURI(r.url().replace(/^file:\/\//, ''))} (${r.failure() ? r.failure().errorText : 'failed'})`);
    });
    page.on('pageerror', (e) => fail(null, `script error: ${e.message}`));

    await page.goto(pathToFileURL(full).href, { waitUntil: 'load' });
    // Make the window as wide as the board, so no frame is squeezed.
    const wide = await page.evaluate(() => document.documentElement.scrollWidth);
    if (wide > 1600) await page.setViewportSize({ width: wide, height: 1000 });
    // Ask for every declared face, so one that cannot load is an error rather than a silent fallback.
    await page.evaluate(async () => {
      await Promise.all([...document.fonts].map((f) => f.load().catch(() => {})));
      await document.fonts.ready;
    });

    const report = await page.evaluate(inspectPage, { minText: MIN_TEXT_PX, touchMax: TOUCH_FRAME_MAX, targetTouch: TARGET_TOUCH, targetPointer: TARGET_POINTER });
    for (const url of [...new Set(requests)]) fail(null, `network request: ${url} (pages must load local files only)`);
    for (const f of report.fontErrors) fail(null, `font failed to load: ${f}`);
    if (!report.declared.length) fail(null, 'no @font-face font is declared; link tokens.css');
    for (const p of report.pageProblems) fail(null, p);
    if (!report.frames.length) fail(null, 'has no [data-frame] element');

    for (const frame of report.frames) {
      if (frameFilter && !frame.name.includes(frameFilter)) continue;
      if (allNames.has(frame.name) && allNames.get(frame.name) !== file) fail(frame.name, `this name is also used in ${allNames.get(frame.name)}; the PNG would be overwritten`);
      allNames.set(frame.name, file);
      for (const p of frame.problems) fail(frame.name, p);
      const size = `${Math.round(frame.width)} x ${Math.round(frame.height)}`;
      const counts = `${frame.checkedText} text nodes, ${frame.checkedTargets} targets at ${frame.minTarget}`;
      const note = `  (${counts}${frame.exempt ? `; ${frame.exempt} data-scroll / data-bleed opt-out${frame.exempt > 1 ? 's' : ''}, ${frame.checkedInScroll} text nodes checked for cuts inside` : ''})`;
      const status = frame.problems.length ? 'FAIL' : 'ok  ';
      if (checkOnly || frame.width < 1 || frame.height < 1) {
        console.log(`${status}  ${frame.name.padEnd(28)} ${size.padStart(12)}${note}`);
        continue;
      }
      const out = path.join(OUT, `${frame.name}.png`);
      const locator = page.locator(`[data-frame="${frame.name}"]`).first();
      if (frame.height * SCALE > MAX_DEVICE_PX) await shootTall(page, browser, locator, out);
      else await locator.screenshot({ path: out, animations: 'disabled', caret: 'hide', scale: 'device' });
      written.push(out);
      console.log(`${status}  ${frame.name.padEnd(28)} ${size.padStart(12)}  frames/${frame.name}.png${note}`);
    }
    await page.close();
  }
  await browser.close();

  console.log('');
  if (failures.length) {
    console.error(`FAILED: ${failures.length} problem${failures.length > 1 ? 's' : ''}`);
    for (const f of failures) console.error(`  ${f}`);
    process.exit(1);
  }
  console.log(checkOnly ? 'All checks passed. No PNG written (--check).' : `All checks passed. ${written.length} frame${written.length === 1 ? '' : 's'} written to frames/ at ${SCALE}x.`);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
