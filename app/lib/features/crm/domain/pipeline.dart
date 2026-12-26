import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:tapish/core/design/components/status.dart' show LeadStage;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';

/// Built-in reasons for a lost lead. A workspace adds its own words.
enum LostReason {
  price,
  someoneElse,
  noReply,
  timing,
  notAFit,
  cancelled,
  declinedByMe,
  other,
}

enum PipelineSort { nextStep, value, score, inStage, activity }

/// One lead with what the pipeline knows of it.
@immutable
class Deal {
  const Deal({
    required this.lead,
    required this.score,
    required this.activeAt,
    this.nextStep,
  });

  final MyLead lead;
  final int score;
  final Task? nextStep;

  /// When something last happened on it (Rule P5).
  final DateTime activeAt;

  int daysInStage(DateTime now) => max(0, now.difference(lead.stageAt).inDays);

  bool isSnoozed(DateTime now) => lead.snoozedUntil?.isAfter(now) ?? false;
  bool isOverdue(DateTime now) => nextStep?.isOverdue(now) ?? false;

  /// Days without anything, once they are too many. Null for a lead that is
  /// not quiet.
  int? quietDays(DateTime now, int limit) {
    if (!lead.stage.isOpen || isSnoozed(now)) return null;
    final due = nextStep?.due;
    if (due != null && !nextStep!.isOverdue(now)) return null;
    final days = now.difference(activeAt).inDays;
    return days >= limit ? days : null;
  }
}

extension OpenStage on LeadStage {
  /// From the first contact to the end.
  bool get isOpen => switch (this) {
    LeadStage.contacted ||
    LeadStage.proposalSent ||
    LeadStage.negotiating => true,
    _ => false,
  };
}

/// Which leads need a look.
enum Attention { noNextStep, overdue, quiet }

bool needsAttention(Deal deal, Attention what, DateTime now, int quietLimit) {
  if (!deal.lead.stage.isOpen || deal.isSnoozed(now)) return false;
  return switch (what) {
    Attention.noNextStep => deal.nextStep == null,
    Attention.overdue => deal.isOverdue(now),
    Attention.quiet => deal.quietDays(now, quietLimit) != null,
  };
}

/// When something last happened on a lead: a stage, a note, a task, or a new
/// title, value or contact.
DateTime activityOf(
  MyLead lead,
  Iterable<Task> tasks,
  Iterable<LeadNote> notes,
) => [
  lead.addedAt,
  lead.stageAt,
  ?lead.editedAt,
  for (final note in notes) note.addedAt,
  for (final task in tasks) ...[task.addedAt, ?task.doneAt],
].reduce((a, b) => a.isAfter(b) ? a : b);

/// Sums for each currency, the one with the most leads first (Rule P4).
/// Amounts in different currencies are never added together.
List<Money> totals(Iterable<Money?> values) {
  final sums = <String, (int, int)>{};
  for (final value in values.nonNulls) {
    final (count, sum) = sums[value.currency] ?? (0, 0);
    sums[value.currency] = (count + 1, sum + value.minor);
  }
  final sorted = sums.entries.toList()
    ..sort(
      (a, b) => a.value.$1 != b.value.$1
          ? b.value.$1 - a.value.$1
          : a.key.compareTo(b.key),
    );
  return [for (final e in sorted) Money(e.value.$2, e.key)];
}

/// `sum x chance / 100`, half a unit up (Rule P8).
Money weighted(Money sum, int chance) =>
    Money((sum.minor * chance + 50) ~/ 100, sum.currency);

/// Leads won in the month of [month], by their final value.
List<Money> wonIn(Iterable<MyLead> leads, DateTime month) => totals([
  for (final lead in leads)
    if (lead.stage == LeadStage.won)
      if (lead.closedAt?.toLocal() case final at?
          when at.year == month.year && at.month == month.month)
        lead.wonValue ?? lead.value,
]);

List<Deal> sortDeals(List<Deal> deals, PipelineSort sort, DateTime now) {
  int byAge(Deal a, Deal b) => b.lead.addedAt.compareTo(a.lead.addedAt);
  int byStep(Deal a, Deal b) => switch ((a.nextStep, b.nextStep)) {
    (null, null) => 0,
    (null, _) => -1,
    (_, null) => 1,
    (final x?, final y?) => Task.byDue(x, y),
  };
  int byValue(Deal a, Deal b) => switch ((a.lead.value, b.lead.value)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final x?, final y?) =>
      x.currency == y.currency
          ? y.minor.compareTo(x.minor)
          : x.currency.compareTo(y.currency),
  };
  return deals..sort((a, b) {
    final order = switch (sort) {
      PipelineSort.nextStep => byStep(a, b),
      PipelineSort.value => byValue(a, b),
      PipelineSort.score => b.score - a.score,
      PipelineSort.inStage => a.lead.stageAt.compareTo(b.lead.stageAt),
      PipelineSort.activity => b.activeAt.compareTo(a.activeAt),
    };
    return order != 0 ? order : byAge(a, b);
  });
}
