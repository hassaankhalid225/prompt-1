import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/l10n/gen/app_localizations_en.dart';

void main() {
  String plain(String s) => s.replaceAll('\u00A0', ' ');

  test('amounts use the code, the normal decimals and the number format', () {
    for (final (style, usd, jpy) in [
      (NumberStyle.commaPoint, 'USD 1,200.00', 'JPY 120,000'),
      (NumberStyle.pointComma, 'USD 1.200,00', 'JPY 120.000'),
      (NumberStyle.spaceComma, 'USD 1 200,00', 'JPY 120 000'),
      (NumberStyle.apostrophePoint, "USD 1'200.00", "JPY 120'000"),
    ]) {
      final f = Formats(number: style);
      expect(plain(f.money(const Money(120000, 'USD'))), usd);
      expect(plain(f.money(const Money(120000, 'JPY'))), jpy);
    }
    const f = Formats();
    expect(plain(f.money(const Money(1234567, 'KWD'))), 'KWD 1,234.567');
    expect(plain(f.money(const Money(-5, 'EUR'))), 'EUR −0.05');
    expect(plain(f.money(const Money(0, 'USD'))), 'USD 0.00');
  });

  test('the six date formats', () {
    final day = DateTime(2026, 2, 4);
    expect(
      [for (final d in DateStyle.values) Formats(date: d).day(day)],
      [
        '4 Feb 2026',
        'Feb 4, 2026',
        '04/02/2026',
        '02/04/2026',
        '04.02.2026',
        '2026-02-04',
      ],
    );
  });

  test('both clocks, midnight and noon included', () {
    String t(int hour, {required bool clock24}) =>
        plain(Formats(clock24: clock24).time(DateTime(2026, 1, 1, hour, 5)));
    expect(t(0, clock24: true), '00:05');
    expect(t(14, clock24: true), '14:05');
    expect(t(0, clock24: false), '12:05 am');
    expect(t(12, clock24: false), '12:05 pm');
    expect(t(14, clock24: false), '2:05 pm');
  });

  test('ages in words', () {
    const f = Formats();
    final s = StringsEn();
    expect(f.age(s, Duration.zero), 'Just now');
    expect(f.age(s, const Duration(minutes: 59)), '59 min ago');
    expect(f.age(s, const Duration(hours: 23)), '23 h ago');
    expect(f.age(s, const Duration(days: 1)), 'Yesterday');
    expect(f.age(s, const Duration(days: 9)), '9 days ago');
  });
}
