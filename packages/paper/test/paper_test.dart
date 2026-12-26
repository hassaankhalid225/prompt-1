import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:paper/paper.dart';
import 'package:test/test.dart';

ByteData font(String name) => ByteData.sublistView(
  File('../../app/assets/fonts/NotoSans-$name.ttf').readAsBytesSync(),
);

final printer = PaperPrinter(regular: font('Regular'), bold: font('Bold'));

Json paper(Json content, {String kind = 'invoice', Json more = const {}}) => {
  'kind': kind,
  'title': 'Website for the clinic',
  'number': 'INV-0007',
  'version': 1,
  'currency': 'GBP',
  'decimals': 2,
  'issued': '2027-01-07',
  'ends': '2027-01-21',
  'from': {'name': 'Northlight Studio', 'address': '1 Long Street\nLeeds'},
  'to': {'name': 'Zoë Müller', 'company': 'Łódź & Søn'},
  'content': content,
  ...more,
};

void main() {
  group('amounts', () {
    final cases = (jsonDecode(
      File('test/amount_cases.json').readAsStringSync(),
    ) as List).cast<Json>();
    for (final c in cases) {
      test(c['name'], () {
        final got = Amounts.of(c['content']! as Json).toJson();
        expect({
          for (final key in (c['expect']! as Json).keys) key: got[key],
        }, c['expect']);
      });
    }

    test('a discount above the sum, or a due below zero, is not allowed', () {
      Json with_(Json more) => {
        'items': [
          {'name': 'a', 'qty': 1000, 'price': 100},
        ],
        ...more,
      };
      expect(Amounts.of(with_({})).isAllowed, isTrue);
      expect(
        Amounts.of(
          with_({
            'discount': {'minor': 101},
          }),
        ).isAllowed,
        isFalse,
      );
      expect(
        Amounts.of(
          with_({
            'deducts': [
              {'number': 'x', 'minor': 101},
            ],
          }),
        ).isAllowed,
        isFalse,
      );
    });

    test('minutes to bill', () {
      expect(billableMinutes(29), 1);
      expect(billableMinutes(90), 2);
      expect(billableMinutes(901, step: 15), 30);
      expect(billableMinutes(901, step: 15, up: false), 15);
      expect(billableMinutes(10, step: 15, up: false), 15);
    });
  });

  test('numbers and dates', () {
    expect(const Writing().money(150000), 'USD\u00A01,500.00');
    expect(
      const Writing(
        numberStyle: 'pointComma',
        currency: 'KWD',
        decimals: 3,
      ).money(-1234567),
      'KWD\u00A0-1.234,567',
    );
    expect(const Writing(currency: 'JPY', decimals: 0).money(5), 'JPY\u00A05');
    expect(const Writing().rate(17500), '17.5%');
    expect(const Writing().thousandths(2250), '2.25');
    expect(
      const Writing(dateStyle: 'monthDaySlash').day('2027-01-07'),
      'Jan 7, 2027',
    );
    expect(fileName('INV-1', 'Acme, Ltd.'), 'INV-1_Acme-Ltd.pdf');
    expect(fileName('C-1', 'Ωμέγα', version: 2), 'C-1_v2.pdf');
  });

  test('characters that cannot be printed are named', () {
    expect(
      printer.missingIn({
        'a': 'Zoë Ωмя',
        'b': ['日本', '日'],
      }),
      '日本',
    );
  });

  test('the total in the PDF is the total of the calculation', () async {
    if (Process.runSync('which', ['pdftotext']).exitCode != 0) {
      markTestSkipped('pdftotext is not installed');
      return;
    }
    final random = Random(7);
    final folder = Directory.systemTemp.createTempSync('paper');
    addTearDown(() => folder.deleteSync(recursive: true));
    final count = int.parse(Platform.environment['PAPERS'] ?? '60');
    for (var i = 0; i < count; i++) {
      final content = {
        'items': [
          for (var n = 0; n <= random.nextInt(40); n++)
            {
              'name': 'Item $n ${'word ' * random.nextInt(20)}',
              'qty': 1 + random.nextInt(20000),
              'price': random.nextInt(500000),
              if (random.nextInt(3) == 0)
                'discount': {'percent': random.nextInt(10000)},
              'taxable': random.nextBool(),
            },
        ],
        if (random.nextBool()) 'discount': {'percent': random.nextInt(10000)},
        'taxes': [
          if (random.nextBool())
            {'label': 'VAT', 'rate': random.nextInt(30000)},
        ],
        'reverse': random.nextInt(4) == 0,
      };
      final (currency, decimals) = const [
        ('USD', 2), ('JPY', 0), ('KWD', 3), //
      ][random.nextInt(3)];
      final style = const [
        'commaPoint', 'pointComma', 'spaceComma', 'apostrophePoint', //
      ][random.nextInt(4)];
      final file = File('${folder.path}/$i.pdf')
        ..writeAsBytesSync(
          await printer.print(
            paper(
              content,
              more: {
                'currency': currency,
                'decimals': decimals,
                'number_style': style,
                'paper': random.nextBool() ? 'a4' : 'letter',
              },
            ),
          ),
        );
      final text =
          (Process.runSync('pdftotext', ['-layout', file.path, '-']).stdout
                  as String)
              .replaceAll('\u00A0', ' ');
      final due = Writing(
        currency: currency,
        decimals: decimals,
        numberStyle: style,
      ).money(Amounts.of(content).due).replaceAll('\u00A0', ' ');
      final line = text
          .split('\n')
          .firstWhere((l) => l.contains('Amount due'), orElse: () => '');
      expect(line, endsWith(' $due'), reason: jsonEncode(content));
    }
  }, timeout: const Timeout(Duration(minutes: 5)));
}
