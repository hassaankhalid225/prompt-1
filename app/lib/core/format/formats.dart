import 'package:flutter/widgets.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// An amount in the smallest unit of its currency, so no sum is ever rounded.
@immutable
class Money {
  const Money(this.minor, this.currency);

  final int minor;
  final String currency;

  /// Digits after the point that are normal for the currency.
  int get decimals => switch (currency) {
    'JPY' || 'KRW' || 'VND' || 'CLP' => 0,
    'BHD' || 'KWD' || 'JOD' || 'OMR' || 'TND' => 3,
    _ => 2,
  };

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);
}

const _nbsp = '\u00A0';

enum NumberStyle {
  commaPoint(',', '.'),
  pointComma('.', ','),
  spaceComma(_nbsp, ','),
  apostrophePoint("'", '.');

  const NumberStyle(this.group, this.point);

  final String group;
  final String point;
}

enum DateStyle {
  dayMonthName,
  monthNameDay,
  dayMonthSlash,
  monthDaySlash,
  dayMonthPoint,
  iso,
}

/// How one person reads dates, times, numbers and amounts. Every screen writes
/// them through this class and nothing else does. The defaults are the ones for
/// a person whose region is not known (SET-14).
@immutable
class Formats {
  const Formats({
    this.date = DateStyle.dayMonthName,
    this.number = NumberStyle.commaPoint,
    this.clock24 = true,
  });

  final DateStyle date;
  final NumberStyle number;
  final bool clock24;

  /// The formats of the person looking at the screen.
  // A constructor could not return the shared value.
  // ignore: prefer_constructors_over_static_methods
  static Formats of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormatsScope>()?.formats ??
      const Formats();

  String integer(int value) => _digits(value.abs(), negative: value < 0);

  String _digits(int value, {required bool negative}) {
    final digits = '$value';
    final out = StringBuffer(negative ? '−' : '');
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(number.group);
      out.write(digits[i]);
    }
    return out.toString();
  }

  /// "USD 1,200.00": the code, a space that never breaks, the number.
  String money(Money money) {
    var unit = 1;
    for (var i = 0; i < money.decimals; i++) {
      unit *= 10;
    }
    final value = money.minor.abs();
    final whole = _digits(value ~/ unit, negative: money.minor < 0);
    if (money.decimals == 0) return '${money.currency}$_nbsp$whole';
    final rest = '${value % unit}'.padLeft(money.decimals, '0');
    return '${money.currency}$_nbsp$whole${number.point}$rest';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String day(DateTime d) {
    String two(int n) => '$n'.padLeft(2, '0');
    final month = _months[d.month - 1];
    return switch (date) {
      DateStyle.dayMonthName => '${d.day} $month ${d.year}',
      DateStyle.monthNameDay => '$month ${d.day}, ${d.year}',
      DateStyle.dayMonthSlash => '${two(d.day)}/${two(d.month)}/${d.year}',
      DateStyle.monthDaySlash => '${two(d.month)}/${two(d.day)}/${d.year}',
      DateStyle.dayMonthPoint => '${two(d.day)}.${two(d.month)}.${d.year}',
      DateStyle.iso => '${d.year}-${two(d.month)}-${two(d.day)}',
    };
  }

  String time(DateTime d) {
    final minute = '${d.minute}'.padLeft(2, '0');
    if (clock24) return '${'${d.hour}'.padLeft(2, '0')}:$minute';
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '$hour:$minute$_nbsp${d.hour < 12 ? 'am' : 'pm'}';
  }

  /// How long ago, in words.
  String age(Strings s, Duration age) => switch (age) {
    Duration(inHours: < 1) => s.agoMinutes(age.inMinutes),
    Duration(inDays: < 1) => s.agoHours(age.inHours),
    _ => s.agoDays(age.inDays),
  };
}

/// Gives the screens under it a person's formats.
class FormatsScope extends InheritedWidget {
  const FormatsScope({required this.formats, required super.child, super.key});

  final Formats formats;

  @override
  bool updateShouldNotify(FormatsScope oldWidget) =>
      oldWidget.formats != formats;
}
