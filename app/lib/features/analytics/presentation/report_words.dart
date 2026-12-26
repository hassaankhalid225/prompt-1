import 'package:lead_engine/lead_engine.dart' show LeadSource, Relationship;
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/design/theme.dart' show HeatBand;
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/features/analytics/domain/books.dart';
import 'package:tapish/features/analytics/domain/figure.dart';
import 'package:tapish/features/analytics/domain/period.dart';
import 'package:tapish/features/analytics/domain/view.dart';
import 'package:tapish/features/my_leads/presentation/lead_words.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Every number of a report, with its name and what it means.
enum Measure {
  leads,
  contacted,
  proposalStep,
  wonStep,
  open,
  won,
  lost,
  winRate, //
  replyRate,
  response,
  withinHour,
  withinDay,
  deal,
  costPerWin,
  spent,
  sent,
  viewed,
  accepted,
  declined,
  expired,
  waiting,
  viewRate,
  acceptRate,
  toView,
  toAccept,
  invoiced,
  paid,
  outstanding,
  overdue,
  notDue,
  daysToPay,
  paidLate,
  unpaid,
  hours,
  billable,
  notBillable,
  hourly,
  expected,
  done,
  undone,
  prepared,
  approved,
  skipped,
  gone,
  wait;

  (String, String) words(Strings s) => switch (this) {
    leads => (s.mLeads, s.mLeadsText),
    contacted => (s.mContacted, s.mContactedText),
    proposalStep => (s.mProposalStep, s.mProposalStepText),
    wonStep => (s.mWonStep, s.mWonStepText),
    open => (s.mOpen, s.mOpenText),
    won => (s.mWon, s.mWonText),
    lost => (s.mLost, s.mLostText),
    winRate => (s.mWinRate, s.mWinRateText),
    replyRate => (s.mReplyRate, s.mReplyRateText),
    response => (s.mResponse, s.mResponseText),
    withinHour => (s.mWithinHour, s.mWithinHourText),
    withinDay => (s.mWithinDay, s.mWithinDayText),
    deal => (s.mDeal, s.mDealText),
    costPerWin => (s.mCostPerWin, s.mCostPerWinText),
    spent => (s.mSpent, s.mSpentText),
    sent => (s.mSent, s.mSentText),
    viewed => (s.mViewed, s.mViewedText),
    accepted => (s.mAccepted, s.mAcceptedText),
    declined => (s.mDeclined, s.mDeclinedText),
    expired => (s.mExpired, s.mExpiredText),
    waiting => (s.mWaiting, s.mWaitingText),
    viewRate => (s.mViewRate, s.mViewRateText),
    acceptRate => (s.mAcceptRate, s.mAcceptRateText),
    toView => (s.mToView, s.mToViewText),
    toAccept => (s.mToAccept, s.mToAcceptText),
    invoiced => (s.mInvoiced, s.mInvoicedText),
    paid => (s.mPaid, s.mPaidText),
    outstanding => (s.mOutstanding, s.mOutstandingText),
    overdue => (s.mOverdue, s.mOverdueText),
    notDue => (s.mNotDue, s.mNotDueText),
    daysToPay => (s.mDaysToPay, s.mDaysToPayText),
    paidLate => (s.mPaidLate, s.mPaidLateText),
    unpaid => (s.mUnpaid, s.mUnpaidText),
    hours => (s.mHours, s.mHoursText),
    billable => (s.mBillable, s.mBillableText),
    notBillable => (s.mNotBillable, s.mNotBillableText),
    hourly => (s.mHourly, s.mHourlyText),
    expected => (s.mExpected, s.mExpectedText),
    done => (s.mDone, s.mDoneText),
    undone => (s.mUndone, s.mUndoneText),
    prepared => (s.mPrepared, s.mPreparedText),
    approved => (s.mApproved, s.mApprovedText),
    skipped => (s.mSkipped, s.mSkippedText),
    gone => (s.mGone, s.mGoneText),
    wait => (s.mWait, s.mWaitText),
  };
}

String reportWord(Strings s, Report report) => switch (report) {
  Report.overview => s.tabOverview,
  Report.leads => s.leads,
  Report.proposals => s.proposalsTab,
  Report.money => s.moneyPlace,
  Report.forecast => s.forecast,
  Report.time => s.tabTime,
  Report.done => s.tabAutopilot,
  Report.team => s.team,
  Report.week => s.tabWeek,
};

String rangeWord(Strings s, RangeKind kind) => switch (kind) {
  RangeKind.last7 => s.range7,
  RangeKind.last30 => s.range30,
  RangeKind.last90 => s.range90,
  RangeKind.thisMonth => s.rangeThisMonth,
  RangeKind.lastMonth => s.rangeLastMonth,
  RangeKind.thisQuarter => s.rangeQuarter,
  RangeKind.thisYear => s.rangeYear,
  RangeKind.last12Months => s.range12,
  RangeKind.allTime => s.rangeAll,
  RangeKind.custom => s.rangeCustom,
};

String compareWord(Strings s, CompareWith compare) => switch (compare) {
  CompareWith.previous => s.comparePrevious,
  CompareWith.lastYear => s.compareYear,
  CompareWith.none => s.compareNone,
};

String sourceWord(Strings s, LeadSource source) => switch (source) {
  LeadSource.email => s.sourceEmail,
  LeadSource.form => s.sourceForm,
  LeadSource.import => s.sourceImport,
  LeadSource.webhook => s.sourceWebhook,
  LeadSource.api => s.sourceApi,
  LeadSource.jobBoard => s.sourceBoard,
  _ => source.word(s),
};

/// An origin is a marketplace by its name, or how a client came.
String originWord(Strings s, String origin) => origin.isEmpty
    ? s.originNone
    : Relationship.values.asNameMap()[origin]?.word(s) ?? origin;

String groupKeyWord(Strings s, LeadGroup group, String key) => switch (group) {
  LeadGroup.source => sourceWord(s, LeadSource.values.byName(key)),
  LeadGroup.origin => originWord(s, key),
  LeadGroup.skill => key.isEmpty ? s.skillNone : key,
  LeadGroup.band => HeatBand.values.byName(key).word(s),
};

String groupWord(Strings s, LeadGroup group) => switch (group) {
  LeadGroup.source => s.groupSource,
  LeadGroup.origin => s.groupOrigin,
  LeadGroup.skill => s.groupSkill,
  LeadGroup.band => s.groupBand,
};

String doneGroupWord(Strings s, DoneGroup group) => switch (group) {
  DoneGroup.sorted => s.dgSorted,
  DoneGroup.prepared => s.dgPrepared,
  DoneGroup.sent => s.dgSent,
  DoneGroup.followUps => s.dgFollowUps,
  DoneGroup.told => s.dgTold,
  DoneGroup.failed => s.dgFailed,
};

String lateWord(Strings s, LateBy late) => switch (late) {
  LateBy.week => s.late7,
  LateBy.month => s.late30,
  LateBy.twoMonths => s.late60,
  LateBy.more => s.lateMore,
};

/// "42 min", "5 h 20 min" or "3.5 days".
String lengthWords(Strings s, Formats f, Duration time) {
  final minutes = (time.inSeconds + 30) ~/ 60;
  if (minutes < 60) return s.lengthMinutes(minutes);
  if (minutes < 48 * 60) {
    return minutes % 60 == 0
        ? s.lengthHours(minutes ~/ 60)
        : s.lengthHoursMinutes('${minutes ~/ 60}', '${minutes % 60}');
  }
  final tenths = (minutes * 10 / (24 * 60)).round();
  return s.lengthDays(
    '${f.integer(tenths ~/ 10)}${f.number.point}${tenths % 10}',
  );
}

/// "64 h 30 min": hours are not turned into days.
String hoursWords(Strings s, Formats f, Duration time) {
  final minutes = (time.inSeconds + 30) ~/ 60;
  return minutes % 60 == 0
      ? s.lengthHours(minutes ~/ 60)
      : minutes < 60
      ? s.lengthMinutes(minutes)
      : s.lengthHoursMinutes(f.integer(minutes ~/ 60), '${minutes % 60}');
}

String percentWords(Strings s, Share share) =>
    share.part.isNotEmpty && share.value < 0.005
    ? s.underOne
    : s.percentOf(share.percent);

String whyNot(Strings s, PerOne figure, {required int wins}) =>
    switch (figure.why) {
      NoRate.few => s.costFewWins(wins),
      NoRate.currencies => s.costMixed,
      NoRate.noCosts => s.costEmpty,
      NoRate.noHours => s.rateNoHours,
      NoRate.noInvoice => s.rateNoInvoice,
      null => '',
    };

/// A figure in words: the number, and a quieter line under it.
(String, String) figureWords(Strings s, Formats f, Figure figure) =>
    switch (figure) {
      Count(:final n) => (f.integer(n), ''),
      Share() when figure.enough => (
        percentWords(s, figure),
        s.partOf(f.integer(figure.part.length), f.integer(figure.of)),
      ),
      Share() => (
        s.partOf(f.integer(figure.part.length), f.integer(figure.of)),
        s.rateTooFew(figure.of),
      ),
      Typical() when figure.enough => (lengthWords(s, f, figure.value), ''),
      MeanDays() when figure.enough => (s.wholeDays(figure.value.round()), ''),
      MeanMoney() when figure.enough => (
        [
          for (final (_, money) in figure.value)
            if (money != null) f.money(money),
        ].join('\n'),
        '',
      ),
      Typical() ||
      MeanDays() ||
      MeanMoney() => ('–', s.averageTooFew(figure.refs.length)),
      Sums(:final money) => (
        money.isEmpty ? s.numberNone : money.map(f.money).join('\n'),
        '',
      ),
      Hours(:final value) => (hoursWords(s, f, value), ''),
      PerOne(:final value?) => (f.money(value), ''),
      PerOne() => ('–', whyNot(s, figure, wins: 0)),
    };

/// The same in the cell of a table.
String cellWords(Strings s, Formats f, Figure figure) => switch (figure) {
  Share() when !figure.enough => s.needsTen,
  Typical() || MeanDays() || MeanMoney() when !figure.enough => s.needsThree,
  Sums(:final money) when money.isEmpty => '–',
  PerOne(why: NoRate.few) => s.needsThree,
  PerOne(why: NoRate.currencies) => s.rateMixed,
  PerOne(why: NoRate.noHours) => s.rateNoHours,
  PerOne(why: NoRate.noInvoice) => s.rateNoInvoice,
  PerOne(why: NoRate.noCosts) => '–',
  _ => figureWords(s, f, figure).$1,
};

/// And in a file: a point for decimals, no grouping, empty for too little.
Object? fileValue(Figure figure) {
  String plain(Money m) {
    final sign = m.minor < 0 ? '-' : '';
    final digits = '${m.minor.abs()}'.padLeft(m.decimals + 1, '0');
    final at = digits.length - m.decimals;
    return m.decimals == 0
        ? '$sign$digits'
        : '$sign${digits.substring(0, at)}.${digits.substring(at)}';
  }

  String amounts(Iterable<Money> all) =>
      all.map((m) => '${plain(m)} ${m.currency}').join('; ');
  return switch (figure) {
    Count(:final n) => n,
    Share() => figure.enough ? (figure.value * 10000).round() / 10000 : null,
    Typical() => figure.enough ? figure.value.inMinutes : null,
    MeanDays() => figure.enough ? (figure.value * 10).round() / 10 : null,
    Hours(:final value) => value.inMinutes,
    Sums(:final money) => amounts(money),
    MeanMoney(:final value) => amounts([for (final (_, m) in value) ?m]),
    PerOne(:final value) => value == null ? null : amounts([value]),
  };
}

/// "up 4 (+25%)". Empty where a figure has nothing to compare.
String changeWords(Strings s, Formats f, Figure now, Figure before) {
  if (!now.enough || !before.enough) {
    return now.enough ? s.changeNoData : '';
  }
  String moved(num by, String words) => by == 0
      ? s.changeSame
      : by > 0
      ? s.changeUp(words)
      : s.changeDown(words);
  String amount(num a, num b, String Function(num by) write) {
    final by = a - b;
    if (by == 0) return s.changeSame;
    final words = write(by.abs());
    if (b == 0) return moved(by, s.changeFromZero(words));
    final share = (by * 100 / b.abs()).round();
    return moved(
      by,
      s.changeWithShare(words, '${share > 0 ? '+' : ''}${s.percentOf(share)}'),
    );
  }

  return switch ((now, before)) {
    (final Count a, final Count b) => amount(
      a.n,
      b.n,
      (by) => f.integer(by.toInt()),
    ),
    (final Share a, final Share b) => moved(
      a.percent - b.percent,
      s.changePoints((a.percent - b.percent).abs()),
    ),
    (final Typical a, final Typical b) =>
      a.value == b.value
          ? s.changeSame
          : a.value < b.value
          ? s.changeFaster(lengthWords(s, f, b.value - a.value))
          : s.changeSlower(lengthWords(s, f, a.value - b.value)),
    (final MeanDays a, final MeanDays b) => moved(
      a.value.round() - b.value.round(),
      s.wholeDays((a.value.round() - b.value.round()).abs()),
    ),
    (final Hours a, final Hours b) => amount(
      a.value.inMinutes,
      b.value.inMinutes,
      (by) => hoursWords(s, f, Duration(minutes: by.toInt())),
    ),
    (final Sums a, final Sums b) => [
      for (final money in a.money)
        amount(
          money.minor,
          b.of(money.currency),
          (by) => f.money(Money(by.toInt(), money.currency)),
        ),
    ].join('\n'),
    _ => '',
  };
}
