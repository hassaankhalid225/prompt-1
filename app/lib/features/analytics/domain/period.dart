import 'package:flutter/foundation.dart';

/// The choices of ANA-07.
enum RangeKind {
  last7,
  last30,
  last90,
  thisMonth,
  lastMonth,
  thisQuarter,
  thisYear,
  last12Months,
  allTime,
  custom,
}

enum CompareWith { previous, lastYear, none }

/// Days from [from] to [to], both included.
@immutable
class Period {
  const Period(this.from, this.to);

  final DateTime from;
  final DateTime to;

  int get days => dayNumber(to) - dayNumber(from) + 1;
  bool has(DateTime day) => !day.isBefore(from) && !day.isAfter(to);

  @override
  bool operator ==(Object other) =>
      other is Period && other.from == from && other.to == to;
  @override
  int get hashCode => Object.hash(from, to);
  @override
  String toString() => '$from - $to';
}

/// Days have no clock here, so that no change of the clocks moves one.
int dayNumber(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

DateTime plusDays(DateTime day, int days) =>
    DateTime(day.year, day.month, day.day + days);

/// The same date [years] later; the 29th of February becomes the 28th.
DateTime plusYears(DateTime day, int years) {
  final last = DateTime(day.year + years, day.month + 1, 0).day;
  return DateTime(day.year + years, day.month, day.day > last ? last : day.day);
}

/// The longest period that can be chosen.
const maxYears = 5;

/// What [kind] covers on [today]. [first] is the day of the first record;
/// [chosen] are the two days of a period of one's own.
Period periodOf(
  RangeKind kind,
  DateTime today, {
  DateTime? first,
  Period? chosen,
}) {
  final DateTime(:year, :month) = today;
  return switch (kind) {
    RangeKind.last7 => Period(plusDays(today, -6), today),
    RangeKind.last30 => Period(plusDays(today, -29), today),
    RangeKind.last90 => Period(plusDays(today, -89), today),
    RangeKind.thisMonth => Period(DateTime(year, month), today),
    RangeKind.lastMonth => Period(
      DateTime(year, month - 1),
      DateTime(year, month, 0),
    ),
    RangeKind.thisQuarter => Period(
      DateTime(year, (month - 1) ~/ 3 * 3 + 1),
      today,
    ),
    RangeKind.thisYear => Period(DateTime(year), today),
    RangeKind.last12Months => Period(plusDays(plusYears(today, -1), 1), today),
    RangeKind.allTime => Period(
      first == null || first.isAfter(today) ? today : first,
      today,
    ),
    RangeKind.custom => chosen ?? periodOf(RangeKind.last30, today),
  };
}

/// What [period] is compared with. Null: with nothing.
Period? comparedWith(Period period, RangeKind kind, CompareWith compare) {
  if (compare == CompareWith.none || kind == RangeKind.allTime) return null;
  if (compare == CompareWith.lastYear) {
    return Period(plusYears(period.from, -1), plusYears(period.to, -1));
  }
  final from = period.from;
  Period start(int months) {
    final first = DateTime(from.year, from.month - months);
    final end = plusDays(first, period.days - 1);
    final last = plusDays(from, -1);
    return Period(first, end.isAfter(last) ? last : end);
  }

  return switch (kind) {
    RangeKind.thisMonth => start(1),
    RangeKind.thisQuarter => start(3),
    RangeKind.thisYear => start(12),
    RangeKind.lastMonth => Period(
      DateTime(from.year, from.month - 1),
      plusDays(from, -1),
    ),
    _ => Period(plusDays(from, -period.days), plusDays(from, -1)),
  };
}
