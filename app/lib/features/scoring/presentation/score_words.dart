import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/core/design/components/lead_parts.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

extension PartWords on ScorePart {
  String word(Strings s) => switch (this) {
    ScorePart.budget => s.partBudget,
    ScorePart.skills => s.partSkills,
    ScorePart.client => s.partClient,
    ScorePart.clarity => s.partClarity,
    ScorePart.timing => s.partTiming,
    ScorePart.relationship => s.partRelationship,
  };
}

extension FlagWords on RedFlag {
  String word(Strings s, {String? marketplace}) => switch (this) {
    RedFlag.freeWork => s.flagFreeWork,
    RedFlag.farBelowMinimum => s.reasonBudgetFarBelow,
    RedFlag.offMarketplace =>
      marketplace == null ? s.flagOffAny : s.flagOffMarketplace(marketplace),
    RedFlag.deadlineTooClose => s.flagDeadline,
    RedFlag.littleDetail => s.flagLittle,
    RedFlag.aiInstructions => s.flagAi,
    RedFlag.suspiciousPayment => s.flagPayment,
  };

  TextFlag? get inText => TextFlag.values.asNameMap()[name];
}

extension BreakerWords on DealBreaker {
  String word(Strings s) => switch (this) {
    DealBreaker.belowMinimum => s.breakBelow,
    DealBreaker.hourlyWork => s.breakHourly,
    DealBreaker.fixedWork => s.breakFixed,
    DealBreaker.paymentNotVerified => s.breakPayment,
    DealBreaker.blockedKeyword => s.breakKeyword,
    DealBreaker.country => s.breakCountry,
    DealBreaker.freeWork => s.flagFreeWork,
    DealBreaker.deadlinePassed => s.breakPassed,
  };
}

String budgetWords(Strings s, Formats f, Budget budget) {
  final low = f.money(Money(budget.minor, budget.currency));
  final amount = budget.maxMinor == null
      ? low
      : s.amountRange(low, f.money(Money(budget.maxMinor!, budget.currency)));
  return budget.hourly ? s.anHour(amount) : amount;
}

/// The words for one score of one lead (section 4.9 of the requirements for
/// leads).
class ScoreWords {
  const ScoreWords(this.s, this.f, this.lead, this.score, this.rules);

  final Strings s;
  final Formats f;
  final LeadFacts lead;
  final LeadScore score;
  final ScoringRules rules;

  int get _asked => score.matched.length + score.missing.length;

  String short(Reason reason) => switch (reason) {
    Reason.budgetAtTarget => s.reasonBudgetAtTarget,
    Reason.budgetAboveMinimum => s.reasonBudgetAboveMinimum,
    Reason.budgetBelowMinimum => s.reasonBudgetBelowMinimum,
    Reason.budgetFarBelow => s.reasonBudgetFarBelow,
    Reason.budgetNotConfirmed => s.reasonBudgetNotConfirmed,
    Reason.budgetNotStated => s.reasonBudgetNotStated,
    Reason.budgetNoMinimum => s.reasonBudgetNoMinimum,
    Reason.budgetNotCompared => s.reasonBudgetNotCompared,
    Reason.skillsAll => s.reasonSkillsAll(_asked),
    Reason.skillsSome => s.reasonSkillsSome(score.matched.length, _asked),
    Reason.skillsNone => s.reasonSkillsNone(_asked),
    Reason.skillsNotStated => s.reasonSkillsNotStated,
    Reason.skillsNoProfile => s.reasonSkillsNoProfile,
    Reason.clientStrong => s.reasonClientStrong,
    Reason.clientMixed => s.reasonClientMixed,
    Reason.clientWeak => s.reasonClientWeak,
    Reason.clientNotStated => s.reasonClientNotStated,
    Reason.clarityClear => s.reasonClarityClear,
    Reason.clarityPartly => s.reasonClarityPartly,
    Reason.clarityUnclear => s.reasonClarityUnclear,
    Reason.clarityNoText => s.reasonClarityNoText,
    Reason.timingFresh => s.reasonTimingFresh,
    Reason.timingFair => s.reasonTimingFair,
    Reason.timingLate => s.reasonTimingLate,
    Reason.relationOverdue => s.reasonOverdue,
    Reason.relationPastClient => s.reasonPastClient,
    Reason.relationReferral => s.reasonReferral,
    Reason.relationKnown => s.reasonKnown,
    Reason.relationContactedMe => s.reasonContactedMe,
    Reason.relationInvitedMe => s.reasonInvitedMe,
    Reason.relationPublic => s.reasonPublic,
    Reason.relationNotStated => s.reasonNotStated,
  };

  String full(PartScore part) => switch (part.part) {
    ScorePart.budget => _budget(part.reason),
    ScorePart.skills => _skills(part.reason),
    ScorePart.client => _client(),
    ScorePart.clarity => _clarity(part.reason),
    ScorePart.timing => _timing(),
    ScorePart.relationship => switch (part.reason) {
      Reason.relationPublic => '${s.reasonPublic}. ${s.fullPublic}',
      Reason.relationNotStated => '${s.fullBudgetNotStated} ${s.countsHalf}',
      final reason => '${short(reason)}.',
    },
  };

  String _money(int minor) => f.money(Money(minor, rules.currency));

  String _budget(Reason reason) {
    final budget = lead.budget;
    if (budget == null) return '${s.fullBudgetNotStated} ${s.countsHalf}';
    final words = budgetWords(s, f, budget);
    String least() => _money(rules.minimum(hourly: budget.hourly)!);
    String target() => _money(rules.target(hourly: budget.hourly)!);
    final sentence = switch (reason) {
      Reason.budgetAtTarget => s.fullAtTarget(words, target()),
      Reason.budgetAboveMinimum => s.fullAboveMinimum(words, least(), target()),
      Reason.budgetBelowMinimum => s.fullBelowMinimum(words, least()),
      Reason.budgetFarBelow => s.fullFarBelow(words, least()),
      Reason.budgetNotConfirmed => s.fullNotConfirmed(
        words,
        _money(score.countedAs!),
      ),
      Reason.budgetNoMinimum =>
        '${s.fullNoMinimum(budget.hourly ? 'hourly' : 'fixed')} ${s.countsHalf}',
      _ => '${s.fullNotCompared(budget.currency)} ${s.countsHalf}',
    };
    return !lead.budgetConfirmed && reason != Reason.budgetNotConfirmed
        ? '$sentence ${s.reasonBudgetNotConfirmed}.'
        : sentence;
  }

  String _skills(Reason reason) => [
    switch (reason) {
      Reason.skillsAll => s.fullSkillsAll(score.matched.join(', ')),
      Reason.skillsSome => s.fullSkillsSome(
        score.matched.length,
        _asked,
        score.missing.join(', '),
      ),
      Reason.skillsNone => s.fullSkillsNone(score.missing.join(', ')),
      Reason.skillsNoProfile => '${s.fullNoProfile} ${s.countsHalf}',
      _ => '${s.fullBudgetNotStated} ${s.countsHalf}',
    },
    if (score.preferred.isNotEmpty)
      s.mentionsKeywords(score.preferred.join(', ')),
  ].join(' ');

  String _client() {
    final client = lead.client;
    final known = [
      if (client.paymentVerified case final verified?)
        if (verified) s.paymentVerified else s.paymentNotVerified,
      if (client.hires case final hires?) s.pastHires(hires),
      if (client.hireRate case final rate?) s.hireRateIs(rate),
      if (client.spent case final spent?)
        s.spentAbout(f.money(Money(spent.minor, spent.currency))),
      if (client.ratingTenths case final rating?)
        s.ratingIs('${rating ~/ 10}${f.number.point}${rating % 10}'),
    ];
    if (known.isEmpty) return '${s.fullBudgetNotStated} ${s.countsHalf}';
    final unknown = [
      if (client.paymentVerified == null) s.itemPayment,
      if (client.hires == null && client.hireRate == null) s.itemHires,
      if (client.spent == null) s.itemSpent,
      if (client.ratingTenths == null) s.itemRating,
    ];
    return [
      ...known,
      if (unknown.isNotEmpty) ...[
        s.notStatedList(unknown.join(', ')),
        s.eachCountsHalf,
      ],
    ].join(' ');
  }

  String _clarity(Reason reason) {
    if (reason == Reason.clarityNoText) {
      return '${s.fullNoText} ${s.countsHalf}';
    }
    final signs = Scoring.claritySigns(lead);
    final names = [
      s.itemDetail,
      s.itemBudget,
      s.itemDeadline,
      s.itemSkills,
      s.itemDeliverables,
    ];
    final has = [
      for (final (i, name) in names.indexed)
        if (signs[i] == 1000) name,
    ];
    // Half a point for the deliverables means that nothing is known of them.
    final missing = [
      for (final (i, name) in names.indexed)
        if (signs[i] < 1000 && (i != 4 || signs[i] == 0)) name,
    ];
    return [
      if (has.isNotEmpty) s.hasList(has.join(', ')),
      if (missing.isNotEmpty) s.missingList(missing.join(', ')),
    ].join(' ');
  }

  String _timing() {
    final posted = lead.postedAt;
    final deadline = lead.deadline;
    final applicants = lead.client.applicants;
    return [
      s.postedIs(
        posted == null
            ? s.notStatedWord
            : f.age(s, DateTime.now().difference(posted)),
      ),
      s.deadlineIs(deadline == null ? s.notStatedWord : f.day(deadline)),
      s.applicantsIs(applicants == null ? s.notStatedWord : '$applicants'),
      if ([posted, deadline, applicants].contains(null)) s.eachCountsHalf,
    ].join(' ');
  }

  String flag(RedFlag flag) {
    final name = flag.word(s, marketplace: lead.marketplace);
    final quote = lead.flags[flag.inText];
    if (quote != null) return s.flagQuote(name, quote);
    return switch (flag) {
      RedFlag.deadlineTooClose => s.flagDeadlineText(score.daysLeft ?? 0),
      RedFlag.farBelowMinimum => _budget(Reason.budgetFarBelow),
      _ => '$name.',
    };
  }

  /// What a list row says, and whether it speaks for or against the lead.
  (String, bool, bool) get top {
    final top = score.top;
    if (top.breaker case final breaker?) {
      return (s.dealBreakerIs(breaker.word(s)), false, true);
    }
    if (top.flag case final flag?) {
      return (flag.word(s, marketplace: lead.marketplace), false, true);
    }
    return (short(top.part!.reason), top.part!.fit >= 700, false);
  }

  List<String> get holdingBack => [
    for (final loss in score.holdingBack)
      [
        s.lostPoints(
          loss.points,
          loss.breaker != null
              ? s.dealBreakerIs(loss.breaker!.word(s))
              : loss.flag?.word(s, marketplace: lead.marketplace) ??
                    short(loss.part!.reason),
        ),
        ?_advice(loss),
      ].join(' '),
  ];

  String? _advice(Loss loss) {
    if (loss.breaker != null) return s.adviceBreaker;
    if (loss.flag != null) return s.adviceFlag;
    return switch (loss.part!.reason) {
      Reason.budgetNotStated => s.adviceBudget,
      Reason.budgetNotConfirmed => s.adviceConfirm,
      Reason.budgetNoMinimum => s.adviceMinimum,
      Reason.skillsNotStated => s.adviceSkills,
      Reason.skillsNoProfile => s.adviceProfile,
      Reason.clientNotStated => s.adviceClient,
      Reason.relationNotStated => s.adviceRelationship,
      Reason.clarityNoText => s.adviceDescription,
      _ => null,
    };
  }

  List<LedgerEntry> ledger({
    required void Function(RedFlag flag, {required bool cleared})? onFlag,
  }) => [
    for (final part in score.parts)
      LedgerEntry(
        part.part.word(s),
        full(part),
        part.points,
        value: s.pointsOf(part.points, part.weight),
      ),
    if (score.flags.isEmpty && score.cleared.isEmpty)
      LedgerEntry(s.redFlags, s.noneFound, 0),
    for (final flag in score.flags)
      LedgerEntry(
        s.redFlag,
        this.flag(flag),
        -flag.points,
        action: onFlag == null ? null : s.notProblem,
        onAction: () => onFlag!(flag, cleared: true),
      ),
    for (final flag in score.cleared)
      LedgerEntry(
        s.redFlag,
        s.flagCleared(flag.word(s, marketplace: lead.marketplace)),
        0,
        action: onFlag == null ? null : s.bringFlagBack,
        onAction: () => onFlag!(flag, cleared: false),
      ),
    for (final breaker in score.breakers)
      LedgerEntry(s.dealBreaker, breaker.word(s), 0, value: s.cappedAt),
  ];
}
