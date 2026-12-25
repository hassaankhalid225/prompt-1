// Writes currencies.g.dart and regions.g.dart from ISO 4217, Unicode CLDR and
// the time zones of this Node. Run: npm install && npm run build
const fs = require('fs');
const path = require('path');
const iso = require('currency-codes/data');
const data = (f) => require(`cldr-core/supplemental/${f}.json`).supplemental;
const out = path.join(__dirname, '../../lib/core/format');
const quote = (s) => (s.includes("'") ? `"${s}"` : `'${s}'`);

const tender = data('currencyData').currencyData.region;
const currencyNames = new Intl.DisplayNames('en', { type: 'currency' });
const home = {};
const all = new Set();
for (const [region, list] of Object.entries(tender)) {
  for (const entry of list) {
    for (const [code, use] of Object.entries(entry)) {
      if (use._to || use._tender === 'false') continue;
      all.add(code);
      if (region.length === 2) home[region] ??= code;
    }
  }
}
let text = `// Generated from ISO 4217 (npm currency-codes 2.2.0, MIT) and CLDR 49.1
// (npm cldr-core 49.1.0). Not edited by hand.

/// Every currency in use: its name and its digits after the point.
const Map<String, (String, int)> currencies = {
`;
for (const code of [...all].sort()) {
  const known = iso.find((x) => x.code === code);
  const name = currencyNames.of(code);
  text += `  '${code}': (${quote(name === code ? 'Caribbean guilder' : name)}, ${known ? known.digits : 2}),\n`;
}
text += `};

/// The currency of each country.
const Map<String, String> homeCurrency = {
`;
for (const region of Object.keys(home).sort()) text += `  '${region}': '${home[region]}',\n`;
fs.writeFileSync(path.join(out, 'currencies.g.dart'), `${text}};\n`);

// Regions: the countries and territories that have a currency of their own or
// use one. Formats are the usual ones of the region's main language.
const regionNames = new Intl.DisplayNames('en', { type: 'region' });
const weekStart = data('weekData').weekData.firstDay;
const sample = new Date(Date.UTC(2026, 11, 24, 14, 30));
let regions = `// Generated from CLDR 49.1 (npm cldr-core 49.1.0) and the ICU data of Node.
// Not edited by hand.

import 'package:tapish/core/format/formats.dart';

/// Every country and territory: its name and its usual formats.
const Map<String, (String, Formats)> regions = {
`;
for (const region of Object.keys(home).sort((a, b) => regionNames.of(a).localeCompare(regionNames.of(b), 'en'))) {
  // Without the script: ICU does not find "en-Latn-GB" and would use "en".
  const { language } = new Intl.Locale(`und-${region}`).maximize();
  const locale = `${language}-${region}`;
  const order = new Intl.DateTimeFormat(locale, { dateStyle: 'short', calendar: 'gregory', numberingSystem: 'latn', timeZone: 'UTC' })
    .formatToParts(sample).map((p) => p.type).filter((t) => ['day', 'month', 'year'].includes(t));
  // A month in letters cannot be misread, so it comes before numbers only.
  const date = order[0] === 'year' ? 'iso' : order[0] === 'month' ? 'monthNameDay' : 'dayMonthName';
  const parts = new Intl.NumberFormat(locale, { numberingSystem: 'latn' }).formatToParts(1234567.5);
  const group = parts.find((p) => p.type === 'group')?.value ?? ',';
  const point = parts.find((p) => p.type === 'decimal').value;
  const number = point === ',' ? (group === '.' ? 'pointComma' : 'spaceComma') : /['’]/.test(group) ? 'apostrophePoint' : 'commaPoint';
  const clock24 = /^h2/.test(new Intl.DateTimeFormat(locale, { hour: 'numeric' }).resolvedOptions().hourCycle);
  const day = weekStart[region] ?? weekStart['001'];
  const week = { mon: 1, sun: 7 }[day] ?? 6;
  const set = [
    date === 'dayMonthName' ? '' : `date: DateStyle.${date}`,
    number === 'commaPoint' ? '' : `number: NumberStyle.${number}`,
    clock24 ? '' : 'clock24: false',
    week === 1 ? '' : `weekStart: ${week}`,
  ].filter(Boolean).join(', ');
  regions += `  '${region}': (${quote(regionNames.of(region))}, Formats(${set})),\n`;
}
regions += `};

/// The time zones of the world by their names.
const List<String> timeZones = [
  'UTC',
${Intl.supportedValuesOf('timeZone').filter((z) => z !== 'UTC').map((z) => `  '${z}',`).join('\n')}
];
`;
fs.writeFileSync(path.join(out, 'regions.g.dart'), regions);
