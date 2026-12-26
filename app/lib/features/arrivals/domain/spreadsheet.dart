import 'dart:convert';
import 'dart:typed_data';

import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/format/currencies.g.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/format/regions.g.dart';

/// Where a column of a spreadsheet goes.
enum LeadColumn {
  skip,
  title,
  description,
  clientName,
  company,
  email,
  phone,
  country,
  link,
  budget,
  currency,
  skills,
  tags,
  deadline,
}

enum SheetProblem { empty, noRows, tooMany, tooLarge, notText }

class SheetRefused implements Exception {
  const SheetRefused(this.problem);

  final SheetProblem problem;
}

/// A CSV file: the names of its columns and its rows, each as long as the
/// names.
class Spreadsheet {
  const Spreadsheet(this.names, this.rows);

  /// Throws [SheetRefused].
  factory Spreadsheet.read(Uint8List bytes) {
    if (bytes.length > 5 * 1024 * 1024) {
      throw const SheetRefused(SheetProblem.tooLarge);
    }
    return Spreadsheet.parse(_text(bytes));
  }

  factory Spreadsheet.parse(String text) {
    if (text.contains('\u0000')) {
      throw const SheetRefused(SheetProblem.notText);
    }
    final all = [
      for (final row in cells(text))
        if (row.any((cell) => cell.trim().isNotEmpty)) row,
    ];
    if (all.isEmpty) throw const SheetRefused(SheetProblem.empty);
    if (all.length == 1) throw const SheetRefused(SheetProblem.noRows);
    if (all.length > maxRows + 1) {
      throw const SheetRefused(SheetProblem.tooMany);
    }
    final width = all.first.length.clamp(1, 60);
    return Spreadsheet(
      [for (final name in all.first.take(width)) name.trim()],
      [
        for (final row in all.skip(1))
          [
            for (var i = 0; i < width; i++)
              if (i < row.length) row[i].trim() else '',
          ],
      ],
    );
  }

  static const maxRows = 2000;

  final List<String> names;
  final List<List<String>> rows;

  /// UTF-8, UTF-16 with its mark, or the old coding of Windows.
  static String _text(Uint8List bytes) {
    if (bytes.length > 1 && bytes[0] == 0xff && bytes[1] == 0xfe) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          bytes[i] | bytes[i + 1] << 8,
      ]);
    }
    try {
      final text = utf8.decode(bytes);
      return text.startsWith('\ufeff') ? text.substring(1) : text;
    } on FormatException {
      return String.fromCharCodes([
        for (final byte in bytes)
          if (byte >= 0x80 && byte < 0xa0) _windows[byte - 0x80] else byte,
      ]);
    }
  }

  static const _windows = [
    0x20ac, 0x81, 0x201a, 0x192, 0x201e, 0x2026, 0x2020, 0x2021, //
    0x2c6, 0x2030, 0x160, 0x2039, 0x152, 0x8d, 0x17d, 0x8f,
    0x90, 0x2018, 0x2019, 0x201c, 0x201d, 0x2022, 0x2013, 0x2014,
    0x2dc, 0x2122, 0x161, 0x203a, 0x153, 0x9d, 0x17e, 0x178,
  ];

  /// RFC 4180, with the mark between cells that the first line uses most.
  static List<List<String>> cells(String text) {
    final first = text.split(RegExp('[\r\n]')).first;
    var mark = ',';
    for (final other in [';', '\t']) {
      if (other.allMatches(first).length > mark.allMatches(first).length) {
        mark = other;
      }
    }
    final rows = <List<String>>[];
    var row = <String>[];
    final cell = StringBuffer();
    var quoted = false;
    void endCell() {
      row.add('$cell');
      cell.clear();
    }

    void endRow() {
      endCell();
      rows.add(row);
      row = [];
    }

    for (var i = 0; i < text.length; i++) {
      final sign = text[i];
      if (quoted) {
        if (sign != '"') {
          cell.write(sign);
        } else if (i + 1 < text.length && text[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
        }
      } else if (sign == '"' && '$cell'.trim().isEmpty) {
        cell.clear();
        quoted = true;
      } else if (sign == mark) {
        endCell();
      } else if (sign == '\n' || sign == '\r') {
        if (sign == '\r' && i + 1 < text.length && text[i + 1] == '\n') i++;
        endRow();
      } else {
        cell.write(sign);
      }
    }
    if (cell.isNotEmpty || row.isNotEmpty) endRow();
    return rows;
  }

  static const Map<LeadColumn, List<String>> _known = {
    LeadColumn.title: [
      'title', 'lead', 'lead name', 'project', 'project name', 'job', //
      'job title', 'subject', 'deal', 'deal name', 'opportunity',
    ],
    LeadColumn.description: [
      'description', 'details', 'message', 'notes', 'note', 'about', //
      'comment', 'comments', 'brief',
    ],
    LeadColumn.clientName: [
      'name', 'client', 'client name', 'contact', 'contact name', //
      'full name', 'customer', 'customer name', 'person',
    ],
    LeadColumn.company: [
      'company', 'company name', 'organisation', 'organization', //
      'business', 'account', 'account name',
    ],
    LeadColumn.email: [
      'email', 'e-mail', 'email address', 'mail', 'client email', //
      'contact email',
    ],
    LeadColumn.phone: [
      'phone', 'phone number', 'mobile', 'telephone', 'tel', 'whatsapp', //
    ],
    LeadColumn.country: ['country', 'location', 'client country'],
    LeadColumn.link: ['link', 'url', 'website', 'web site', 'job link'],
    LeadColumn.budget: [
      'budget', 'value', 'amount', 'price', 'deal value', 'estimate', //
      'expected revenue',
    ],
    LeadColumn.currency: ['currency', 'currency code'],
    LeadColumn.skills: ['skills', 'skill', 'services', 'service'],
    LeadColumn.tags: ['tags', 'tag', 'labels', 'label'],
    LeadColumn.deadline: [
      'deadline', 'due', 'due date', 'close date', 'needed by', //
    ],
  };

  /// A guess from the names. Each target is used once.
  List<LeadColumn> guess() {
    final used = <LeadColumn>{};
    return [
      for (final name in names)
        _known.entries
                .where(
                  (e) =>
                      e.value.contains(
                        name.toLowerCase().replaceAll('_', ' '),
                      ) &&
                      used.add(e.key),
                )
                .firstOrNull
                ?.key ??
            LeadColumn.skip,
    ];
  }
}

enum RowProblem { noTitle, email, budget, deadline, repeated, have }

/// One row as a lead. It has no fields when it cannot be one.
typedef SheetRow = ({
  int number,
  Map<String, Object?>? fields,
  Set<RowProblem> problems,
});

/// Turns rows into leads. A cell that cannot be read is left out and named;
/// the row still comes in, unless nothing names the lead.
class SheetReader {
  SheetReader({
    required this.formats,
    required this.currency,
    required this.columns,
    this.dayFirst = true,
    this.have = const {},
  });

  final Formats formats;

  /// For amounts without a currency.
  final String currency;
  final List<LeadColumn> columns;

  /// How "03/04/2027" is read.
  final bool dayFirst;

  /// Addresses with the title of leads that are here already, as [mark].
  final Set<String> have;

  static final Map<String, String> _codes = {
    for (final MapEntry(key: code, value: (name, _)) in regions.entries)
      name.toLowerCase(): code,
  };
  static final _address = RegExp(
    r'^[^@\s<>,;:"]+@[^@\s<>,;:"]+\.[^@\s<>,;:".]+$',
  );

  static String mark(String? email, String title) =>
      '${(email ?? '').toLowerCase()}\n${title.toLowerCase().trim()}';

  List<SheetRow> read(Spreadsheet sheet) {
    final seen = <String>{};
    return [for (final (i, row) in sheet.rows.indexed) _row(i + 1, row, seen)];
  }

  static String _cut(String text, int most) =>
      text.length > most ? text.substring(0, most) : text;

  SheetRow _row(int number, List<String> row, Set<String> seen) {
    final problems = <RowProblem>{};
    String? cell(LeadColumn column, int most) {
      final at = columns.indexOf(column);
      final text = at < 0 ? '' : row[at];
      return text.isEmpty
          ? null
          : text.length > most
          ? text.substring(0, most)
          : text;
    }

    final name = cell(LeadColumn.clientName, 120);
    final company = cell(LeadColumn.company, 120);
    final description = cell(LeadColumn.description, 20000);
    final title =
        cell(LeadColumn.title, 200) ??
        name ??
        company ??
        description?.split('\n').first.trim();
    var email = cell(LeadColumn.email, 254)?.toLowerCase();
    if (email != null && !_address.hasMatch(email)) {
      problems.add(RowProblem.email);
      email = null;
    }
    if (title == null || title.isEmpty) {
      return (number: number, fields: null, problems: {RowProblem.noTitle});
    }
    final same = mark(email, title);
    if (!seen.add(same)) {
      return (number: number, fields: null, problems: {RowProblem.repeated});
    }
    if (have.contains(same)) problems.add(RowProblem.have);

    Money? budget;
    if (cell(LeadColumn.budget, 60) case final text?) {
      budget = _money(text, cell(LeadColumn.currency, 10));
      if (budget == null) problems.add(RowProblem.budget);
    }
    String? deadline;
    if (cell(LeadColumn.deadline, 40) case final text?) {
      deadline = _day(text);
      if (deadline == null) problems.add(RowProblem.deadline);
    }
    final country = cell(LeadColumn.country, 80);
    final code = country == null
        ? null
        : regions.containsKey(country.toUpperCase())
        ? country.toUpperCase()
        : _codes[country.toLowerCase()];
    final link = cell(LeadColumn.link, 2000);
    List<String> list(LeadColumn column, int most) => [
      for (final word in (cell(column, 2000) ?? '').split(RegExp('[,;|]')))
        if (word.trim().isNotEmpty) _cut(word.trim(), most),
    ];
    final skills = list(LeadColumn.skills, 50);
    final tags = list(LeadColumn.tags, 30);
    return (
      number: number,
      problems: problems,
      fields: {
        'title': title,
        'description': ?description,
        'client_name': ?name,
        'client_company': ?company,
        'client_email': ?email,
        'client_phone': ?cell(LeadColumn.phone, 40),
        'client_country': ?code,
        if (link != null) 'link': link.contains('://') ? link : 'https://$link',
        if (budget != null) ...{
          'value_minor': budget.minor,
          'value_currency': budget.currency,
          'budget_kind': BudgetKind.fixed.name,
        },
        if (skills.isNotEmpty) 'skills': skills.take(30).toList(),
        if (tags.isNotEmpty) 'tags': tags.take(19).toList(),
        'deadline': ?deadline,
      },
    );
  }

  static const _signs = {'€': 'EUR', '£': 'GBP', '₹': 'INR', '¥': 'JPY'};

  Money? _money(String text, String? column) {
    final code = (column ?? RegExp(r'\b[A-Za-z]{3}\b').firstMatch(text)?[0])
        ?.toUpperCase();
    final known = currencies.containsKey(code)
        ? code!
        : _signs.entries
                  .where((s) => text.contains(s.key))
                  .firstOrNull
                  ?.value ??
              currency;
    var number = text.replaceAll(RegExp('[^0-9.,-]'), '');
    if (number.isEmpty || number.startsWith('-')) return null;
    final last = number.lastIndexOf(RegExp('[.,]'));
    final after = last < 0 ? 0 : number.length - last - 1;
    final signs = number.replaceAll(RegExp('[^.,]'), '');
    final point = formats.number.point;
    if (after == 1 || after == 2) {
      // The last mark stands before the cents, whatever the format is.
      number =
          number.substring(0, last).replaceAll(RegExp('[.,]'), '') +
          point +
          number.substring(last + 1);
    } else if (after == 3 && Money(0, known).decimals < 3 ||
        signs.length > 1 ||
        (signs.isNotEmpty && signs != point)) {
      number = number.replaceAll(RegExp('[.,]'), '');
    }
    try {
      return formats.parseMoney(number, known);
    } on AmountProblem {
      return null;
    }
  }

  /// "2027-02-15", or a day in the order of [dayFirst].
  String? _day(String text) {
    final parts = RegExp(r'^(\d{1,4})[-/. ](\d{1,2})[-/. ](\d{1,4})')
        .firstMatch(text);
    if (parts == null) return null;
    final [a, b, c] = [for (var i = 1; i < 4; i++) int.parse(parts[i]!)];
    var (year, month, day) = parts[1]!.length == 4
        ? (a, b, c)
        : dayFirst
        ? (c, b, a)
        : (c, a, b);
    if (year < 100) year += 2000;
    final found = DateTime.utc(year, month, day);
    return found.year == year && found.month == month && found.day == day
        ? found.toIso8601String().split('T').first
        : null;
  }
}
