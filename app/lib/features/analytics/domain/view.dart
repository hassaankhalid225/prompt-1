import 'package:flutter/foundation.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/crm/domain/task.dart' show dayText;

enum Report {
  overview,
  leads,
  proposals,
  money,
  forecast,
  time,
  done,
  team,
  week,
}

/// What a report shows. All of it is in the address, so that a view can be
/// kept or sent to somebody.
@immutable
class ReportView {
  const ReportView({
    this.report = Report.overview,
    this.kind = RangeKind.last30,
    this.chosen,
    this.compare = CompareWith.previous,
    this.filters = const Filters(),
    this.group = LeadGroup.source,
    this.currency,
    this.days = 30,
    this.rulesOfToday = false,
    this.week,
  });

  factory ReportView.of(String? report, Uri uri) {
    final q = uri.queryParameters;
    Set<String> many(String name) =>
        uri.queryParametersAll[name]?.toSet() ?? const {};
    DateTime? day(String name) => DateTime.tryParse(q[name] ?? '');
    final (from, to) = (day('from'), day('to'));
    final kind = RangeKind.values.asNameMap()[q['period']] ?? RangeKind.last30;
    return ReportView(
      report: Report.values.asNameMap()[report] ?? Report.overview,
      kind: kind == RangeKind.custom && (from == null || to == null)
          ? RangeKind.last30
          : kind,
      chosen: from == null || to == null ? null : inOrder(from, to),
      compare:
          CompareWith.values.asNameMap()[q['with']] ?? CompareWith.previous,
      filters: Filters(
        sources: many('source'),
        origins: many('origin'),
        bands: many('band'),
        skills: many('skill'),
        clients: many('client'),
        members: many('person'),
      ),
      group: LeadGroup.values.asNameMap()[q['by']] ?? LeadGroup.source,
      currency: q['currency'],
      days: switch (q['days']) {
        '60' => 60,
        '90' => 90,
        _ => 30,
      },
      rulesOfToday: q['rules'] == 'today',
      week: day('week'),
    );
  }

  final Report report;
  final RangeKind kind;

  /// The two days of a period of one's own.
  final Period? chosen;
  final CompareWith compare;
  final Filters filters;
  final LeadGroup group;
  final String? currency;

  /// How far the forecast looks.
  final int days;
  final bool rulesOfToday;

  /// Its Monday.
  final DateTime? week;

  static Period inOrder(DateTime a, DateTime b) =>
      b.isBefore(a) ? Period(b, a) : Period(a, b);

  String get path {
    final base = report == Report.overview
        ? '/analytics'
        : '/analytics/${report.name}';
    final query = <String, List<String>>{
      if (kind != RangeKind.last30) 'period': [kind.name],
      if (kind == RangeKind.custom && chosen != null) ...{
        'from': [dayText(chosen!.from)],
        'to': [dayText(chosen!.to)],
      },
      if (compare != CompareWith.previous) 'with': [compare.name],
      'source': [...filters.sources],
      'origin': [...filters.origins],
      'band': [...filters.bands],
      'skill': [...filters.skills],
      'client': [...filters.clients],
      'person': [...filters.members],
      if (group != LeadGroup.source) 'by': [group.name],
      'currency': [?currency],
      if (days != 30) 'days': ['$days'],
      if (rulesOfToday) 'rules': ['today'],
      if (week != null) 'week': [dayText(week!)],
    }..removeWhere((_, values) => values.isEmpty);
    return query.isEmpty ? base : '$base?${Uri(queryParameters: query).query}';
  }

  ReportView but({
    Report? report,
    RangeKind? kind,
    Period? chosen,
    CompareWith? compare,
    Filters? filters,
    LeadGroup? group,
    String? currency,
    int? days,
    bool? rulesOfToday,
    DateTime? week,
  }) => ReportView(
    report: report ?? this.report,
    kind: kind ?? this.kind,
    chosen: chosen ?? this.chosen,
    compare: compare ?? this.compare,
    filters: filters ?? this.filters,
    group: group ?? this.group,
    currency: currency ?? this.currency,
    days: days ?? this.days,
    rulesOfToday: rulesOfToday ?? this.rulesOfToday,
    week: week ?? this.week,
  );
}
