import 'package:flutter/widgets.dart';
import 'package:tapish/core/format/currencies.g.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// An amount in the smallest unit of its currency, so no sum is ever rounded.
@immutable
class Money {
  const Money(this.minor, this.currency);

  final int minor;
  final String currency;

  /// Digits after the point that are normal for the currency.
  int get decimals => currencies[currency]?.$2 ?? 2;

  @override
  bool operator ==(Object other) =>
      other is Money && other.minor == minor && other.currency == currency;

  @override
  int get hashCode => Object.hash(minor, currency);
}

/// Why a typed amount was not taken.
enum AmountProblem implements Exception {
  notNumber,
  decimals,
  notPositive,
  tooLarge,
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
    this.weekStart = DateTime.monday,
  });

  /// The formats in a row of an account or a workspace.
  factory Formats.fromRow(Map<String, Object?> row) => Formats(
    date:
        DateStyle.values.asNameMap()[row['date_style']] ??
        DateStyle.dayMonthName,
    number:
        NumberStyle.values.asNameMap()[row['number_style']] ??
        NumberStyle.commaPoint,
    clock24: row['clock24'] as bool? ?? true,
    weekStart: row['week_starts_on'] as int? ?? DateTime.monday,
  );

  /// As the fields of an account.
  Map<String, Object?> toRow() => {
    'date_style': date.name,
    'number_style': number.name,
    'clock24': clock24,
    'week_starts_on': weekStart,
  };

  @override
  bool operator ==(Object other) =>
      other is Formats &&
      other.date == date &&
      other.number == number &&
      other.clock24 == clock24 &&
      other.weekStart == weekStart;

  @override
  int get hashCode => Object.hash(date, number, clock24, weekStart);

  final DateStyle date;
  final NumberStyle number;
  final bool clock24;

  /// The first day of the week, as in [DateTime.weekday].
  final int weekStart;

  /// The formats of the person looking at the screen.
  // A constructor could not return the shared value.
  // ignore: prefer_constructors_over_static_methods
  static Formats of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FormatsScope>()?.formats ??
      const Formats();

  /// "1,234.56", to show what a number looks like.
  String get decimalSample => '${integer(1234)}${number.point}56';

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

  /// Reads an amount as a person types it in their number format. Throws an
  /// [AmountProblem]; a doubtful amount such as "1,5" is refused, not guessed.
  Money parseMoney(String typed, String currency) {
    final text = typed.replaceAll(RegExp(r'\s'), '');
    final parts = text.split(number.point);
    final group = RegExp.escape(number.group.trim());
    final whole = RegExp(
      group.isEmpty ? r'^\d+$' : '^(\\d+|\\d{1,3}($group\\d{3})+)\$',
    );
    if (parts.length > 2 ||
        !whole.hasMatch(parts.first) ||
        (parts.length == 2 && !RegExp(r'^\d+$').hasMatch(parts.last))) {
      throw AmountProblem.notNumber;
    }
    final decimals = Money(0, currency).decimals;
    final rest = parts.length == 2 ? parts.last : '';
    if (rest.length > decimals) throw AmountProblem.decimals;
    final digits = parts.first.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 12) throw AmountProblem.tooLarge;
    final major = int.parse(digits);
    if (major > 999999999) throw AmountProblem.tooLarge;
    var minor = major;
    for (var i = 0; i < decimals; i++) {
      minor = minor * 10 + (i < rest.length ? int.parse(rest[i]) : 0);
    }
    if (minor == 0) throw AmountProblem.notPositive;
    return Money(minor, currency);
  }

  /// The number of an amount for a text field: no code, and no empty decimals.
  String editable(Money money) {
    final number = this.money(money).substring(money.currency.length + 1);
    final point = this.number.point;
    return money.decimals == 0
        ? number
        : number.replaceFirst(
            RegExp('${RegExp.escape(point)}0{${money.decimals}}\$'),
            '',
          );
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

  static const _weekdays = [
    'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun', //
  ];

  /// The days in the order of this person's week.
  List<String> get weekdays => [
    for (var i = 0; i < 7; i++) _weekdays[(weekStart - 1 + i) % 7],
  ];

  /// "Dec 2026".
  String month(DateTime d) => '${_months[d.month - 1]} ${d.year}';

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
