import 'package:flutter/foundation.dart';
import 'package:tapish/core/format/formats.dart';

enum RefKind { lead, paper, project, time, cost, approval, done, schedule }

/// A record behind a number.
@immutable
class Ref {
  const Ref(
    this.kind,
    this.id,
    this.title, {
    this.day,
    this.money,
    this.time,
    this.target,
  });

  final RefKind kind;
  final String id;
  final String title;

  final DateTime? day;
  final Money? money;
  final Duration? time;

  /// The record that opens, where it is another one: the project of a time.
  final String? target;
}

/// The least that a rate and an average need (section 4.1, "Minimum data").
const rateNeeds = 10;
const averageNeeds = 3;

/// A number of a report, with the records it is made of.
@immutable
sealed class Figure {
  const Figure(this.refs);

  final List<Ref> refs;

  /// Whether there is enough to show it.
  bool get enough => true;
}

class Count extends Figure {
  const Count(super.refs);

  int get n => refs.length;
}

/// [part] of the records.
class Share extends Figure {
  const Share(this.part, super.refs);

  final List<Ref> part;

  int get of => refs.length;
  double get value => of == 0 ? 0 : part.length / of;
  int get percent => (value * 100 + 0.5).floor();
  @override
  bool get enough => of >= rateNeeds;
}

/// The middle of some lengths of time.
class Typical extends Figure {
  Typical(Iterable<(Ref, Duration)> all)
    : this._([...all]..sort((a, b) => a.$2.compareTo(b.$2)));

  Typical._(this._sorted) : super([for (final (ref, _) in _sorted) ref]);

  final List<(Ref, Duration)> _sorted;

  @override
  bool get enough => _sorted.length >= averageNeeds;
  Duration get value {
    final n = _sorted.length;
    if (n == 0) return Duration.zero;
    return n.isOdd
        ? _sorted[n ~/ 2].$2
        : (_sorted[n ~/ 2 - 1].$2 + _sorted[n ~/ 2].$2) ~/ 2;
  }
}

/// Whole days, on average.
class MeanDays extends Figure {
  MeanDays(List<(Ref, int)> all)
    : value = all.isEmpty
          ? 0
          : all.fold(0, (sum, a) => sum + a.$2) / all.length,
      super([for (final (ref, _) in all) ref]);

  final double value;
  @override
  bool get enough => refs.length >= averageNeeds;
}

/// Amounts, never added across currencies. The one with the most records
/// stands first.
class Sums extends Figure {
  Sums(Iterable<(Ref, Money)> all) : this._([...all]);

  Sums._(this.all)
    : money = _add(all),
      super([for (final (ref, _) in all) ref]);

  final List<(Ref, Money)> all;
  final List<Money> money;

  int of(String currency) =>
      money.where((m) => m.currency == currency).firstOrNull?.minor ?? 0;

  static List<Money> _add(List<(Ref, Money)> all) {
    final sums = <String, (int, int)>{};
    for (final (_, money) in all) {
      final (n, sum) = sums[money.currency] ?? (0, 0);
      sums[money.currency] = (n + 1, sum + money.minor);
    }
    final sorted = sums.entries.toList()
      ..sort(
        (a, b) => a.value.$1 != b.value.$1
            ? b.value.$1 - a.value.$1
            : a.key.compareTo(b.key),
      );
    return [for (final e in sorted) Money(e.value.$2, e.key)];
  }
}

/// The average of some amounts, for each currency.
class MeanMoney extends Figure {
  MeanMoney(Iterable<(Ref, Money)> all) : this._(Sums(all));

  MeanMoney._(this._sums) : super(_sums.refs);

  final Sums _sums;

  /// Null where a currency has fewer than three.
  List<(String, Money?)> get value => [
    for (final sum in _sums.money)
      (
        sum.currency,
        switch (_sums.all.where((a) => a.$2.currency == sum.currency).length) {
          final n when n >= averageNeeds => Money(
            (sum.minor / n).round(),
            sum.currency,
          ),
          _ => null,
        },
      ),
  ];
  @override
  bool get enough => value.any((v) => v.$2 != null);
}

class Hours extends Figure {
  Hours(Iterable<(Ref, Duration)> all) : this._([...all]);

  Hours._(List<(Ref, Duration)> all)
    : value = all.fold(Duration.zero, (sum, a) => sum + a.$2),
      super([for (final (ref, _) in all) ref]);

  final Duration value;
}

/// Why a number that divides money cannot be told.
enum NoRate { few, currencies, noCosts, noHours, noInvoice }

/// An amount for one of something: a win, or an hour.
class PerOne extends Figure {
  const PerOne(super.refs, {this.value, this.why});

  final Money? value;
  final NoRate? why;

  @override
  bool get enough => value != null;
}
