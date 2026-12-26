import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/arrivals/domain/spreadsheet.dart';

const _formats = Formats();

List<SheetRow> read(
  String text, {
  bool dayFirst = true,
  Set<String> have = const {},
}) {
  final sheet = Spreadsheet.parse(text);
  return SheetReader(
    formats: _formats,
    currency: 'USD',
    columns: sheet.guess(),
    dayFirst: dayFirst,
    have: have,
  ).read(sheet);
}

void main() {
  test('quotes, line breaks and other marks are read', () {
    expect(Spreadsheet.cells('a;b\r\n"1;""x""\ny";2'), [
      ['a', 'b'],
      ['1;"x"\ny', '2'],
    ]);
    expect(Spreadsheet.cells('a\tb\n1,5\t2\n'), [
      ['a', 'b'],
      ['1,5', '2'],
    ]);
  });

  test('the codings of common programs are read', () {
    String title(List<int> bytes) =>
        Spreadsheet.read(Uint8List.fromList(bytes)).rows.single.first;
    const text = 'Title\nCafé – €';
    expect(title([0xef, 0xbb, 0xbf, ...utf8.encode(text)]), 'Café – €');
    expect(
      title([
        0xff,
        0xfe,
        for (final u in text.codeUnits) ...[u & 255, u >> 8],
      ]),
      'Café – €',
    );
    expect(
      title([...'Title\nCaf'.codeUnits, 0xe9, 32, 0x96, 32, 0x80]),
      'Café – €',
    );
  });

  test('a file that cannot be used says why', () {
    SheetProblem? why(String text) {
      try {
        Spreadsheet.parse(text);
        return null;
      } on SheetRefused catch (refused) {
        return refused.problem;
      }
    }

    expect(why(''), SheetProblem.empty);
    expect(why('Title\n\n'), SheetProblem.noRows);
    expect(why('PK\u0000'), SheetProblem.notText);
    expect(why('Title\n${'x\n' * 2001}'), SheetProblem.tooMany);
    expect(why('Title\n${'x\n' * 2000}'), isNull);
  });

  test('columns are guessed once each', () {
    final sheet = Spreadsheet.parse(
      'Name,E-mail,Deal_Name,Title,Odd\na,b,c,d,e',
    );
    expect(sheet.guess(), [
      LeadColumn.clientName,
      LeadColumn.email,
      LeadColumn.title,
      LeadColumn.skip,
      LeadColumn.skip,
    ]);
  });

  test('a row becomes a lead', () {
    final row = read(
      'Title,Name,Email,Budget,Country,Link,Tags,Due\n'
      'Shop,Dana,Dana@Example.com,"€1.500,00",Germany,shop.example,'
      '"a; b",15/02/2027',
    ).single;
    expect(row.problems, isEmpty);
    expect(row.fields, {
      'title': 'Shop',
      'client_name': 'Dana',
      'client_email': 'dana@example.com',
      'client_country': 'DE',
      'link': 'https://shop.example',
      'value_minor': 150000,
      'value_currency': 'EUR',
      'budget_kind': 'fixed',
      'tags': ['a', 'b'],
      'deadline': '2027-02-15',
    });
  });

  test('amounts are read in either way of writing', () {
    int? minor(String text) =>
        read('Title,Budget\nx,"$text"').single.fields!['value_minor'] as int?;
    expect(minor(r'$1,500'), 150000);
    expect(minor('1.500'), 150000);
    expect(minor('1500.5'), 150050);
    expect(minor('1,234,567.89'), 123456789);
    expect(minor('JPY 1,500'), 1500);
    expect(minor('soon'), isNull);
    expect(minor('-5'), isNull);
  });

  test('bad cells are left out and named', () {
    final rows = read(
      'Title,Email,Budget,Due\n'
      'A,nobody,much,31/02/2027\n'
      ',,5,\n'
      'A,,,\n'
      'B,b@example.com,,',
      have: {SheetReader.mark('b@example.com', 'b')},
    );
    expect(rows[0].problems, {
      RowProblem.email,
      RowProblem.budget,
      RowProblem.deadline,
    });
    expect(rows[0].fields, {'title': 'A'});
    expect(rows[1].problems, {RowProblem.noTitle});
    expect(rows[1].fields, isNull);
    expect(rows[2].problems, {RowProblem.repeated});
    expect(rows[3].problems, {RowProblem.have});
    expect(rows[3].fields, isNotNull);
  });

  test('the order of day and month is chosen', () {
    String? due(String text, {required bool dayFirst}) =>
        read(
              'Title,Due\nx,$text',
              dayFirst: dayFirst,
            ).single.fields!['deadline']
            as String?;
    expect(due('03/04/27', dayFirst: true), '2027-04-03');
    expect(due('03/04/27', dayFirst: false), '2027-03-04');
    expect(due('2027-03-04', dayFirst: true), '2027-03-04');
  });
}
