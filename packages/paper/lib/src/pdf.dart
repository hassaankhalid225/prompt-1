import 'dart:typed_data';

import 'package:paper/src/amounts.dart';
import 'package:paper/src/writing.dart';
import 'package:pdf/pdf.dart';
// The only way to set the language of a document.
// ignore: implementation_imports
import 'package:pdf/src/pdf/format/string.dart';
import 'package:pdf/widgets.dart';

/// Draws papers. One layout for the app, the web and the server.
class PaperPrinter {
  PaperPrinter({required ByteData regular, required ByteData bold})
    : _regular = TtfFont(regular),
      _bold = TtfFont(bold),
      _known = TtfParser(regular).charToGlyphIndexMap.keys.toSet();

  final Font _regular;
  final Font _bold;
  final Set<int> _known;

  /// The characters of [text] that the typeface does not have.
  String missing(String text) => String.fromCharCodes({
    for (final rune in text.runes)
      if (rune > 32 && !_known.contains(rune)) rune,
  });

  /// The same for every text in a paper.
  String missingIn(Object? json) {
    final all = StringBuffer();
    void walk(Object? value) {
      if (value is String) all.write(value);
      if (value is List) value.forEach(walk);
      if (value is Map) value.values.forEach(walk);
    }

    walk(json);
    return missing('$all');
  }

  /// [paper] is what the server froze when it was sent, or a draft in the same
  /// shape. With [record] the page "Signatures and record" follows.
  Future<Uint8List> print(Json paper, {Json? record}) =>
      _Sheet(paper, record, _regular, _bold).save();
}

const _ink = PdfColor.fromInt(0xff14181f);
const _soft = PdfColor.fromInt(0xff4d5158);
const _rule = PdfColor.fromInt(0xffdcd8ce);

class _Sheet {
  _Sheet(this.paper, this.record, this.regular, this.bold)
    : write = Writing(
        dateStyle: _s(paper['date_style'], 'dayMonthName'),
        numberStyle: _s(paper['number_style'], 'commaPoint'),
        currency: _s(paper['currency'], 'USD'),
        decimals: (paper['decimals'] as num? ?? 2).toInt(),
      ),
      content = paper['content'] as Json? ?? const {},
      amounts = Amounts.of(paper['content'] as Json? ?? const {});

  final Json paper;
  final Json? record;
  final Font regular;
  final Font bold;
  final Writing write;
  final Json content;
  final Amounts amounts;

  static String _s(Object? value, [String none = '']) =>
      value is String && value.trim().isNotEmpty ? value.trim() : none;

  static List<Json> _list(Object? value) =>
      (value as List? ?? const []).cast<Json>();

  String get kind => _s(paper['kind'], 'invoice');
  String get number => _s(paper['number']);
  Json get from => paper['from'] as Json? ?? const {};
  Json get to => paper['to'] as Json? ?? const {};
  int get version => (paper['version'] as num? ?? 1).toInt();

  String get word => switch (kind) {
    'proposal' => 'Proposal',
    'contract' => 'Contract',
    _ => _s(content['heading'], 'Invoice'),
  };

  PdfColor get accent {
    final hex = _s(paper['accent']);
    return hex.length == 6
        ? PdfColor.fromInt(0xff000000 | int.parse(hex, radix: 16))
        : _ink;
  }

  TextStyle get strong =>
      TextStyle(fontWeight: FontWeight.bold, fontBold: bold);
  TextStyle get soft => const TextStyle(color: _soft);
  TextStyle get small => const TextStyle(color: _soft, fontSize: 8.5);

  Future<Uint8List> save() async {
    final document = Document(
      title: [word, number].where((t) => t.isNotEmpty).join(' '),
      author: _s(from['name']),
      theme: ThemeData.withFont(base: regular, bold: bold).copyWith(
        defaultTextStyle: TextStyle(
          font: regular,
          fontNormal: regular,
          fontBold: bold,
          fontSize: 10,
          lineSpacing: 2.5,
          color: _ink,
        ),
      ),
    );
    document.document.catalog.params['/Lang'] = PdfString.fromString('en');
    const edge = 18 * PdfPageFormat.mm;
    final mark = _s(paper['mark']);
    document.addPage(
      MultiPage(
        maxPages: 200,
        pageTheme: PageTheme(
          pageFormat: paper['paper'] == 'letter'
              ? PdfPageFormat.letter
              : PdfPageFormat.a4,
          margin: const EdgeInsets.all(edge),
          buildBackground: mark.isEmpty
              ? null
              : (_) => FullPage(
                  ignoreMargins: true,
                  child: Center(
                    child: Transform.rotateBox(
                      angle: 0.8,
                      child: Text(
                        mark.toUpperCase(),
                        style: strong.copyWith(
                          fontSize: 110,
                          color: const PdfColor.fromInt(0xffeeece6),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
        footer: _footer,
        build: (_) => [
          ..._header(),
          ..._people(),
          if (kind == 'proposal') ...[
            ..._sections(),
            ..._money('Price'),
            ..._ending(),
          ] else if (kind == 'contract') ...[
            ..._sections(),
            if (_list(content['items']).isNotEmpty)
              ..._money('Price and payment'),
            ..._ending(),
          ] else ...[
            ..._money(null),
            ..._pay(),
            ..._ending(),
          ],
          if (record != null) ..._record(record!),
        ],
      ),
    );
    return await document.save();
  }

  Widget _footer(Context context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            [
              _s(from['name']),
              [
                word,
                number,
                if (version > 1) 'version $version',
              ].where((t) => t.isNotEmpty).join(' '),
              if (paper['free'] == true) 'Sent with Tapish',
            ].where((t) => t.isNotEmpty).join('  |  '),
            style: const TextStyle(color: _soft, fontSize: 8),
          ),
        ),
        Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const TextStyle(color: _soft, fontSize: 8),
        ),
      ],
    ),
  );

  List<Widget> _header() => [
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(_s(from['name']), style: strong.copyWith(fontSize: 16)),
        ),
        SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(word, style: strong.copyWith(fontSize: 18)),
            if (number.isNotEmpty) Text(number, style: soft),
          ],
        ),
      ],
    ),
    Container(
      height: 2,
      margin: const EdgeInsets.only(top: 10, bottom: 14),
      color: accent,
    ),
    if (kind != 'invoice' && _s(paper['title']).isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          _s(paper['title']),
          style: strong.copyWith(fontSize: 20, lineSpacing: 1),
        ),
      ),
  ];

  List<String> _lines(Json side, {required bool ours}) => [
    _s(side['name']),
    if (!ours && _s(side['company']) != _s(side['name'])) _s(side['company']),
    ..._s(side['address']).split('\n'),
    if (_s(side['tax_id']).isNotEmpty)
      '${_s(side['tax_label'], 'Tax ID')} ${_s(side['tax_id'])}',
    _s(side['email']),
    _s(side['phone']),
  ].map((l) => l.trim()).where((l) => l.isNotEmpty).toList();

  List<Widget> _people() {
    Widget block(String label, List<String> lines) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: small),
        for (final (i, line) in lines.indexed)
          Text(line, style: i == 0 ? strong : null),
      ],
    );
    final dates = [
      if (_s(paper['issued']).isNotEmpty)
        ('Date', write.day(_s(paper['issued']))),
      if (_s(paper['ends']).isNotEmpty)
        (
          switch (kind) {
            'proposal' => 'Valid until',
            'contract' => 'Sign by',
            _ => 'Due',
          },
          write.day(_s(paper['ends'])),
        ),
      if (_s(content['reference']).isNotEmpty)
        ('Reference', _s(content['reference'])),
    ];
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: block('From', _lines(from, ours: true))),
          SizedBox(width: 16),
          Expanded(
            child: block(
              kind == 'invoice' ? 'Bill to' : 'For',
              _lines(to, ours: false),
            ),
          ),
          SizedBox(width: 16),
          SizedBox(
            width: 120,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in dates) ...[
                  Text(label, style: small),
                  Text(value, style: strong),
                  SizedBox(height: 4),
                ],
              ],
            ),
          ),
        ],
      ),
      SizedBox(height: 18),
    ];
  }

  /// Plain text: an empty line starts a paragraph, "- " a point of a list.
  List<Widget> _text(String text) => [
    for (final line in text.split('\n'))
      if (line.trim().isEmpty)
        SizedBox(height: 6)
      else if (line.trimLeft().startsWith('- '))
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 12, child: Text('•')),
              Expanded(child: Text(line.trimLeft().substring(2))),
            ],
          ),
        )
      else
        Text(line),
  ];

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 4),
    child: Text(text, style: strong.copyWith(fontSize: 12)),
  );

  List<Widget> _titled(String title, String text) {
    if (text.isEmpty) return const [];
    final [first, ...rest] = _text(text);
    return [
      // A heading never stands alone at the end of a page.
      if (title.isEmpty)
        first
      else
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_heading(title), first],
        ),
      ...rest,
    ];
  }

  List<Widget> _sections() => [
    for (final (i, section) in _list(content['sections']).indexed)
      ..._titled(
        [
          if (kind == 'contract') '${i + 1}.',
          _s(section['title']),
        ].join(' ').trim(),
        _s(section['body']),
      ),
  ];

  List<Widget> _money(String? title) {
    final items = _list(content['items']);
    if (items.isEmpty) return const [];
    final discounts = items.any((i) => i['discount'] != null);
    Widget cell(String text, {bool end = false, TextStyle? style}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 4),
      child: Text(
        text,
        textAlign: end ? TextAlign.right : TextAlign.left,
        style: style,
      ),
    );
    final head = strong.copyWith(fontSize: 8.5);
    String cut(Json item, int minor) {
      final discount = item['discount'];
      if (discount is! Map) return '';
      final percent = discount['percent'];
      return percent == null
          ? write.amount(minor)
          : write.percent((percent as num).toInt());
    }

    String name(Json item) => [
      _s(item['name']),
      if (item['optional'] == true)
        if (item['picked'] == true)
          '(option, chosen)'
        else
          '(option, not included)',
    ].join(' ');

    return [
      if (title != null) ...[NewPage(freeSpace: 120), _heading(title)],
      Table(
        columnWidths: {
          0: const FlexColumnWidth(5),
          1: const FixedColumnWidth(66),
          2: const FixedColumnWidth(76),
          if (discounts) 3: const FixedColumnWidth(54),
          if (discounts)
            4: const FixedColumnWidth(84)
          else
            3: const FixedColumnWidth(84),
        },
        border: const TableBorder(
          bottom: BorderSide(color: _rule),
          horizontalInside: BorderSide(color: _rule),
        ),
        children: [
          TableRow(
            repeat: true,
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: accent, width: 1.5)),
            ),
            children: [
              cell('Description', style: head),
              cell('Quantity', end: true, style: head),
              cell('Unit price', end: true, style: head),
              if (discounts) cell('Discount', end: true, style: head),
              cell('Amount (${write.currency})', end: true, style: head),
            ],
          ),
          for (final (i, item) in items.indexed)
            TableRow(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 5,
                    horizontal: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name(item)),
                      if (_s(item['details']).isNotEmpty)
                        Text(_s(item['details']), style: small),
                    ],
                  ),
                ),
                cell(
                  item['minutes'] == null
                      ? [
                          write.thousandths(
                            (item['qty'] as num? ?? 1000).toInt(),
                          ),
                          _s(item['unit']),
                        ].join(' ').trim()
                      : '${write.hours((item['minutes']! as num).toInt())} h',
                  end: true,
                ),
                cell(
                  write.amount((item['price'] as num? ?? 0).toInt()),
                  end: true,
                ),
                if (discounts)
                  cell(cut(item, amounts.lines[i].discount), end: true),
                cell(write.amount(amounts.lines[i].net), end: true),
              ],
            ),
        ],
      ),
      SizedBox(height: 8),
      _totals(),
    ];
  }

  Widget _totals() {
    Widget row(String label, String value, {bool heavy = false}) => Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 4),
      decoration: heavy
          ? BoxDecoration(
              border: Border(top: BorderSide(color: accent, width: 1.5)),
            )
          : null,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: heavy ? strong.copyWith(fontSize: 13) : null,
            ),
          ),
          SizedBox(width: 8),
          Text(value, style: heavy ? strong.copyWith(fontSize: 13) : null),
        ],
      ),
    );
    final a = amounts;
    final invoice = kind == 'invoice';
    final plain =
        a.discount == 0 &&
        a.taxes.isEmpty &&
        a.deducted == 0 &&
        a.subtotal == a.total;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: SizedBox()),
        SizedBox(
          width: 270,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!plain) row('Subtotal', write.money(a.subtotal)),
              if (a.discount != 0) row('Discount', write.money(-a.discount)),
              for (final tax in a.taxes.where((t) => !t.withheld))
                row(
                  '${tax.label} ${write.rate(tax.rate)}',
                  write.money(tax.minor),
                ),
              row('Total', write.money(a.total), heavy: !invoice),
              for (final tax in a.taxes.where((t) => t.withheld))
                row(
                  '${tax.label} ${write.rate(tax.rate)}, withheld by you',
                  write.money(-tax.minor),
                ),
              for (final d in _list(content['deducts']))
                row(
                  'Less deposit paid (${_s(d['number'])})',
                  write.money(-(d['minor']! as num).toInt()),
                ),
              if (invoice) row('Amount due', write.money(a.due), heavy: true),
              if (a.deposit > 0)
                row('Deposit to start', write.money(a.deposit)),
              if (content['reverse'] == true)
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    _s(content['reverse_note'], 'Reverse charge'),
                    style: small,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _pay() {
    final pay = content['pay'];
    if (pay is! Map) return const [];
    final lines = _list(pay['lines']);
    final link = _s(pay['link']);
    return [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('How to pay'),
          for (final line in lines)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Text(_s(line['label']), style: soft),
                ),
                Expanded(child: Text(_s(line['value']))),
              ],
            ),
          if (_s(pay['note']).isNotEmpty) Text(_s(pay['note'])),
          if (link.isNotEmpty)
            UrlLink(
              destination: link,
              child: Text(
                link,
                style: const TextStyle(decoration: TextDecoration.underline),
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _ending() => [
    ..._titled('Notes', _s(content['notes'])),
    ..._titled('Terms', _s(content['terms'])),
  ];

  List<Widget> _record(Json record) => [
    NewPage(),
    Text('Signatures and record', style: strong.copyWith(fontSize: 16)),
    SizedBox(height: 4),
    Text(
      'These are simple electronic signatures: a typed or drawn name, with a '
      'record of who signed and when.',
      style: small,
    ),
    SizedBox(height: 12),
    for (final signature in _list(record['signatures']))
      Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(border: Border.all(color: _rule)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 190, height: 70, child: _signature(signature)),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_s(signature['name']), style: strong),
                  Text('for ${_s(signature['party'])}'),
                  Text(_s(signature['email']), style: small),
                  Text(_s(signature['checked']), style: small),
                  Text(write.moment(_s(signature['at'])), style: small),
                ],
              ),
            ),
          ],
        ),
      ),
    _heading('What happened'),
    Table(
      columnWidths: const {0: FixedColumnWidth(140), 1: FlexColumnWidth()},
      border: const TableBorder(horizontalInside: BorderSide(color: _rule)),
      children: [
        for (final event in _list(record['events']))
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(write.moment(_s(event['at'])), style: small),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  _s(event['words']),
                  style: const TextStyle(fontSize: 8.5),
                ),
              ),
            ],
          ),
      ],
    ),
    SizedBox(height: 10),
    Text('Mark of the text that was signed (SHA-256)', style: small),
    Text(_s(record['hash']), style: const TextStyle(fontSize: 8)),
    SizedBox(height: 4),
    Text('Mark of this record (SHA-256)', style: small),
    Text(_s(record['seal']), style: const TextStyle(fontSize: 8)),
  ];

  /// Drawn: lines of points, from 0 to 1000 in width, with the height the
  /// same scale. Typed: the name in larger letters.
  Widget _signature(Json signature) {
    final strokes = signature['strokes'];
    if (strokes is! List || strokes.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          _s(signature['typed'], _s(signature['name'])),
          style: strong.copyWith(fontSize: 18),
        ),
      );
    }
    return CustomPaint(
      size: const PdfPoint(190, 70),
      painter: (canvas, size) {
        final lines = [for (final s in strokes) (s as List).cast<num>()];
        var right = 1.0;
        var low = 1.0;
        for (final line in lines) {
          for (var i = 0; i + 1 < line.length; i += 2) {
            if (line[i] > right) right = line[i].toDouble();
            if (line[i + 1] > low) low = line[i + 1].toDouble();
          }
        }
        final scale = [
          size.x / right,
          size.y / low,
        ].reduce((a, b) => a < b ? a : b);
        canvas
          ..setStrokeColor(_ink)
          ..setLineWidth(1.4)
          ..setLineCap(PdfLineCap.round)
          ..setLineJoin(PdfLineJoin.round);
        for (final line in lines) {
          for (var i = 0; i + 1 < line.length; i += 2) {
            final x = line[i] * scale;
            final y = size.y - line[i + 1] * scale;
            i == 0 ? canvas.moveTo(x, y) : canvas.lineTo(x, y);
          }
          canvas.strokePath();
        }
      },
    );
  }
}
