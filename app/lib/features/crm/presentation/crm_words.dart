import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/crm/domain/client.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/crm/domain/task.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension RepeatWords on Repeat {
  String word(Strings s) => switch (this) {
    Repeat.day => s.repeatDay,
    Repeat.weekday => s.repeatWeekday,
    Repeat.week => s.repeatWeek,
    Repeat.twoWeeks => s.repeatTwoWeeks,
    Repeat.month => s.repeatMonth,
    Repeat.year => s.repeatYear,
  };
}

extension GroupWords on TaskGroup {
  String word(Strings s) => switch (this) {
    TaskGroup.overdue => s.overdue,
    TaskGroup.today => s.today,
    TaskGroup.tomorrow => s.tomorrow,
    TaskGroup.thisWeek => s.thisWeek,
    TaskGroup.later => s.later,
    TaskGroup.noDate => s.noDate,
  };
}

extension LostWords on LostReason {
  String word(Strings s) => switch (this) {
    LostReason.price => s.lostPrice,
    LostReason.someoneElse => s.lostSomeoneElse,
    LostReason.noReply => s.lostNoReply,
    LostReason.timing => s.lostTiming,
    LostReason.notAFit => s.lostNotAFit,
    LostReason.cancelled => s.lostCancelled,
    LostReason.declinedByMe => s.lostDeclined,
    LostReason.other => s.otherReason,
  };
}

/// A stored reason is one of ours, or the workspace's own words.
String lostReasonWords(Strings s, String reason) =>
    LostReason.values.asNameMap()[reason]?.word(s) ?? reason;

extension PayWords on PayMethod {
  String word(Strings s) => switch (this) {
    PayMethod.bank => s.payBank,
    PayMethod.paypal => 'PayPal',
    PayMethod.wise => 'Wise',
    PayMethod.payoneer => 'Payoneer',
    PayMethod.link => s.payLink,
    PayMethod.cash => s.payCash,
    PayMethod.marketplace => s.payMarketplace,
    PayMethod.other => s.otherReason,
  };
}

extension SortWords on PipelineSort {
  String word(Strings s) => switch (this) {
    PipelineSort.nextStep => s.sortNextStep,
    PipelineSort.value => s.sortValue,
    PipelineSort.score => s.sortScore,
    PipelineSort.inStage => s.sortInStage,
    PipelineSort.activity => s.sortActivity,
  };
}

/// "Today", "Tomorrow" or the date.
String dayWords(Strings s, Formats f, DateTime day, DateTime now) =>
    switch (daysBetween(now, day)) {
      0 => s.today,
      1 => s.tomorrow,
      _ => f.day(day),
    };

/// A moment, with its day in words when it is near.
String momentWords(Strings s, Formats f, DateTime at, DateTime now) =>
    s.dayAtTime(dayWords(s, f, at, now), f.time(at));

String? dueWords(Strings s, Formats f, Task task, DateTime now) {
  final due = task.due;
  if (due == null) return null;
  return task.minutes == null
      ? dayWords(s, f, due, now)
      : momentWords(s, f, due, now);
}

String overdueWords(Strings s, Task task, DateTime now) =>
    s.overdueDays(daysBetween(task.day!, now));

/// Who the lead is about: the person, the company, or its title.
String clientOf(MyLead lead) => lead.clientName ?? lead.company ?? lead.title;
