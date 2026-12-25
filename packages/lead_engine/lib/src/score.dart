import 'package:lead_engine/src/facts.dart';
import 'package:lead_engine/src/rules.dart';
import 'package:lead_engine/src/skills.dart';

/// Why a part has the points it has. The words are written by the app.
enum Reason {
  budgetAtTarget,
  budgetAboveMinimum,
  budgetBelowMinimum,
  budgetFarBelow,
  budgetNotConfirmed,
  budgetNotStated,
  budgetNoMinimum,
  budgetNotCompared,
  skillsAll,
  skillsSome,
  skillsNone,
  skillsNotStated,
  skillsNoProfile,
  clientStrong,
  clientMixed,
  clientWeak,
  clientNotStated,
  clarityClear,
  clarityPartly,
  clarityUnclear,
  clarityNoText,
  timingFresh,
  timingFair,
  timingLate,
  relationOverdue,
  relationPastClient,
  relationReferral,
  relationKnown,
  relationContactedMe,
  relationInvitedMe,
  relationPublic,
  relationNotStated,
}

class PartScore {
  const PartScore(this.part, this.weight, this.fit, this.points, this.reason);

  final ScorePart part;
  final int weight;

  /// 0 to 1000.
  final int fit;
  final int points;
  final Reason reason;

  int get lost => weight - points;
}

/// Something that keeps the score down, for "What holds this score back".
class Loss {
  const Loss(this.points, {this.part, this.flag, this.breaker});

  final int points;
  final PartScore? part;
  final RedFlag? flag;
  final DealBreaker? breaker;
}

class LeadScore {
  const LeadScore({
    required this.score,
    required this.parts,
    required this.flags,
    required this.cleared,
    required this.breakers,
    required this.beforeCap,
    required this.budget,
    required this.countedAs,
    required this.matched,
    required this.missing,
    required this.preferred,
    required this.daysLeft,
  });

  /// 0 to 100.
  final int score;
  final List<PartScore> parts;

  /// The flags that take points away.
  final List<RedFlag> flags;

  /// Flags that apply and that the user called "Not a problem".
  final List<RedFlag> cleared;
  final List<DealBreaker> breakers;
  final int beforeCap;

  /// The budget in the currency of the rules.
  final int? budget;

  /// What an unconfirmed budget was counted as, when that is less.
  final int? countedAs;
  final List<String> matched;
  final List<String> missing;

  /// The preferred keywords that were found.
  final List<String> preferred;
  final int? daysLeft;

  static const cap = 20;

  int get partsTotal => parts.fold<int>(0, (sum, part) => sum + part.points);
  int get flagsTotal => flags.fold<int>(0, (sum, flag) => sum + flag.points);
  bool get capped => breakers.isNotEmpty && beforeCap > cap;

  /// What a list row says about the score.
  Loss get top {
    if (breakers.isNotEmpty) return Loss(0, breaker: breakers.first);
    if (flags.isNotEmpty) {
      return Loss(0, flag: flags.reduce((a, b) => b.points > a.points ? b : a));
    }
    final good = [
      for (final part in parts)
        if (part.fit >= 700) part,
    ];
    final part = good.isEmpty
        ? parts.reduce((a, b) => b.lost > a.lost ? b : a)
        : good.reduce((a, b) => b.points > a.points ? b : a);
    return Loss(0, part: part);
  }

  /// The three largest losses of 3 points or more.
  List<Loss> get holdingBack {
    final all = [
      if (capped) Loss(beforeCap - cap, breaker: breakers.first),
      for (final flag in flags) Loss(flag.points, flag: flag),
      for (final part in parts) Loss(part.lost, part: part),
    ].where((loss) => loss.points >= 3).toList();
    // The sort of Dart does not keep the order of equals.
    final order = {for (final (i, loss) in all.indexed) loss: i};
    all.sort((a, b) {
      final most = b.points.compareTo(a.points);
      return most != 0 ? most : order[a]!.compareTo(order[b]!);
    });
    return all.take(3).toList();
  }
}

/// Turns an amount into another currency; null when there is no rate.
typedef Convert = int? Function(int minor, String from, String to);

int? _sameCurrencyOnly(int minor, String from, String to) =>
    from == to ? minor : null;

abstract final class Scoring {
  /// Whole numbers only, and every division rounds down, so that every device
  /// gets the same score. [today] is the day in the workspace's time zone.
  static LeadScore score(
    LeadFacts lead,
    ScoringRules rules, {
    required DateTime now,
    required DateTime today,
    List<String> mySkills = const [],
    int? typicalValue,
    Convert convert = _sameCurrencyOnly,
  }) {
    final budget = lead.budget;
    final hourly = budget?.hourly ?? false;
    final b = budget == null
        ? null
        : convert(budget.compared, budget.currency, rules.currency);
    final m = rules.minimum(hourly: hourly);
    final t = rules.target(hourly: hourly);

    var counted = b;
    if (b != null && m != null && !lead.budgetConfirmed) {
      final w = typicalValue == null || typicalValue < m ? m : typicalValue;
      if (b > w) counted = w;
    }
    final lowered = counted != b;
    final (budgetFit, budgetReason) = switch ((budget, b, m)) {
      (null, _, _) => (500, Reason.budgetNotStated),
      (_, _, null) => (500, Reason.budgetNoMinimum),
      (_, null, _) => (500, Reason.budgetNotCompared),
      _ => _budget(counted!, m!, t!),
    };

    final asked = <String>[];
    for (final skill in lead.skills) {
      if (!asked.any((other) => Skills.same(other, skill))) asked.add(skill);
    }
    bool have(String skill) => mySkills.any((mine) => Skills.same(mine, skill));
    final matched = asked.where(have).toList();
    final missing = [
      for (final skill in asked)
        if (!have(skill)) skill,
    ];
    final words = '${lead.title}\n${lead.description}\n${lead.captured}';
    final preferred = rules.preferred
        .where((word) => containsWord(words, word))
        .toList();
    final k = preferred.length > 2 ? 2 : preferred.length;
    final unknownSkills = asked.isEmpty || mySkills.isEmpty;
    final skillBase = unknownSkills
        ? 500
        : 1000 * matched.length ~/ asked.length;
    final skillFit = skillBase + 100 * k > 1000 ? 1000 : skillBase + 100 * k;
    final skillReason = asked.isEmpty
        ? Reason.skillsNotStated
        : mySkills.isEmpty
        ? Reason.skillsNoProfile
        : missing.isEmpty
        ? Reason.skillsAll
        : matched.isEmpty
        ? Reason.skillsNone
        : Reason.skillsSome;

    final (clientFit, clientReason) = _client(lead.client, convert);
    final (clarityFit, clarityReason) = _clarity(lead);

    final deadline = lead.deadline;
    final daysLeft = deadline == null
        ? null
        : DateTime.utc(
            deadline.year,
            deadline.month,
            deadline.day,
          ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
    final timingFit =
        (_age(lead.postedAt, now) +
            _deadline(daysLeft, rules.shortestNotice) +
            _applicants(lead.client.applicants)) ~/
        3;
    final timingReason = timingFit >= 800
        ? Reason.timingFresh
        : timingFit >= 400
        ? Reason.timingFair
        : Reason.timingLate;
    final (relationFit, relationReason) = _relationship(lead);

    final fits = [
      budgetFit,
      skillFit,
      clientFit,
      clarityFit,
      timingFit,
      relationFit,
    ];
    final reasons = [
      if (lowered) Reason.budgetNotConfirmed else budgetReason,
      skillReason,
      clientReason,
      clarityReason,
      timingReason,
      relationReason,
    ];
    final thousandths = [
      for (final part in ScorePart.values)
        rules.weights[part.index] * fits[part.index],
    ];
    final total = (thousandths.fold<int>(0, (a, b) => a + b) + 500) ~/ 1000;
    final points = _roundTo(total, thousandths);

    final applies = [
      for (final flag in RedFlag.values)
        if (!rules.flagsOff.contains(flag) &&
            _flagged(flag, lead, b, m, daysLeft, rules))
          flag,
    ];
    final flags = [
      for (final flag in applies)
        if (!lead.cleared.contains(flag.name)) flag,
    ];
    final breakers = [
      for (final breaker in DealBreaker.values)
        if (rules.dealBreakers.contains(breaker) &&
            _breaks(breaker, lead, rules, b, m, daysLeft, words))
          breaker,
    ];
    final before = total - flags.fold<int>(0, (sum, flag) => sum + flag.points);
    final capped = breakers.isNotEmpty && before > LeadScore.cap
        ? LeadScore.cap
        : before;
    return LeadScore(
      score: capped.clamp(0, 100),
      parts: [
        for (final part in ScorePart.values)
          PartScore(
            part,
            rules.weights[part.index],
            fits[part.index],
            points[part.index],
            reasons[part.index],
          ),
      ],
      flags: flags,
      cleared: [
        for (final flag in applies)
          if (lead.cleared.contains(flag.name)) flag,
      ],
      breakers: breakers,
      beforeCap: before,
      budget: b,
      countedAs: lowered ? counted : null,
      matched: matched,
      missing: missing,
      preferred: preferred,
      daysLeft: daysLeft,
    );
  }

  static (int, Reason) _budget(int b, int m, int t) {
    if (b >= t) return (1000, Reason.budgetAtTarget);
    if (b >= m) {
      return (600 + 400 * (b - m) ~/ (t - m), Reason.budgetAboveMinimum);
    }
    if (2 * b >= m) return (600 * (2 * b - m) ~/ m, Reason.budgetBelowMinimum);
    return (0, Reason.budgetFarBelow);
  }

  static (int, Reason) _client(ClientSignals client, Convert convert) {
    final spent = client.spent;
    final dollars = spent == null
        ? null
        : convert(spent.minor, spent.currency, 'USD');
    final rating = client.reviews == 0 ? null : client.ratingTenths;
    if (client.paymentVerified == null &&
        client.hires == null &&
        client.hireRate == null &&
        dollars == null &&
        rating == null) {
      return (500, Reason.clientNotStated);
    }
    final a = switch (client.paymentVerified) {
      null => 500,
      true => 1000,
      false => 0,
    };
    final b = (client.hireRate ?? 100) < 30
        ? 200
        : switch (client.hires) {
            null => 500,
            0 => 300,
            < 5 => 700,
            _ => 1000,
          };
    final c = switch (dollars) {
      null => 500,
      0 => 300,
      < 100000 => 600,
      < 1000000 => 800,
      _ => 1000,
    };
    final d = switch (rating) {
      null => 500,
      >= 48 => 1000,
      >= 45 => 800,
      >= 40 => 500,
      >= 30 => 200,
      _ => 0,
    };
    final fit = (300 * a + 300 * b + 200 * c + 200 * d) ~/ 1000;
    return (
      fit,
      fit >= 800
          ? Reason.clientStrong
          : fit >= 400
          ? Reason.clientMixed
          : Reason.clientWeak,
    );
  }

  /// The five signs of a clear post. Null is "not stated".
  static List<int> claritySigns(LeadFacts lead) {
    final words = wordCount(lead.text);
    return [
      if (words >= 80) 1000 else if (words >= 30) 500 else 0,
      if (lead.budget != null) 1000 else 0,
      if (lead.deadline != null || lead.timelineStated) 1000 else 0,
      if (lead.skills.isNotEmpty) 1000 else 0,
      switch (lead.deliverablesStated) {
        null => 500,
        true => 1000,
        false => 0,
      },
    ];
  }

  static (int, Reason) _clarity(LeadFacts lead) {
    if (lead.text.trim().isEmpty) return (500, Reason.clarityNoText);
    final fit = claritySigns(lead).fold<int>(0, (a, b) => a + b) ~/ 5;
    return (
      fit,
      fit >= 800
          ? Reason.clarityClear
          : fit >= 400
          ? Reason.clarityPartly
          : Reason.clarityUnclear,
    );
  }

  static int _age(DateTime? postedAt, DateTime now) {
    if (postedAt == null) return 500;
    final minutes = now.difference(postedAt).inMinutes;
    const day = 24 * 60;
    if (minutes <= day) return 1000;
    if (minutes <= 3 * day) return 700;
    if (minutes <= 7 * day) return 400;
    return minutes <= 14 * day ? 200 : 0;
  }

  static int _deadline(int? daysLeft, int notice) => switch (daysLeft) {
    null => 500,
    < 0 => 0,
    _ => daysLeft < notice ? 200 : 1000,
  };

  static int _applicants(int? applicants) => switch (applicants) {
    null => 500,
    < 5 => 1000,
    < 20 => 700,
    < 50 => 300,
    _ => 0,
  };

  static (int, Reason) _relationship(LeadFacts lead) {
    final relationship = lead.relationship;
    if (lead.linkedClient == LinkedClient.overdue) {
      return (200, Reason.relationOverdue);
    }
    if (relationship == Relationship.pastClient ||
        lead.linkedClient == LinkedClient.paidOrWon) {
      return (1000, Reason.relationPastClient);
    }
    if (relationship == Relationship.referral) {
      return (900, Reason.relationReferral);
    }
    if (lead.linkedClient == LinkedClient.noWorkYet) {
      return (800, Reason.relationKnown);
    }
    return switch (relationship) {
      Relationship.contactedMe => (700, Reason.relationContactedMe),
      Relationship.invitedMe => (600, Reason.relationInvitedMe),
      Relationship.publicPost => (300, Reason.relationPublic),
      _ => (500, Reason.relationNotStated),
    };
  }

  /// Rounds down, then gives the missing points to the largest remainders.
  static List<int> _roundTo(int total, List<int> thousandths) {
    final points = [for (final t in thousandths) t ~/ 1000];
    final order = [for (var i = 0; i < points.length; i++) i]
      ..sort((a, b) {
        final most = (thousandths[b] % 1000).compareTo(thousandths[a] % 1000);
        return most != 0 ? most : a.compareTo(b);
      });
    final missing = total - points.fold<int>(0, (a, b) => a + b);
    for (final i in order.take(missing)) {
      points[i]++;
    }
    return points;
  }

  static bool _flagged(
    RedFlag flag,
    LeadFacts lead,
    int? b,
    int? m,
    int? daysLeft,
    ScoringRules rules,
  ) => switch (flag) {
    RedFlag.freeWork => lead.flags.containsKey(TextFlag.freeWork),
    RedFlag.offMarketplace =>
      lead.marketplace != null &&
          lead.flags.containsKey(TextFlag.offMarketplace),
    RedFlag.aiInstructions => lead.flags.containsKey(TextFlag.aiInstructions),
    RedFlag.suspiciousPayment => lead.flags.containsKey(
      TextFlag.suspiciousPayment,
    ),
    RedFlag.farBelowMinimum => b != null && m != null && 2 * b < m,
    RedFlag.deadlineTooClose =>
      daysLeft != null && daysLeft >= 0 && daysLeft < rules.shortestNotice,
    RedFlag.littleDetail =>
      const {
            LeadSource.shared,
            LeadSource.pasted,
            LeadSource.email,
            LeadSource.jobBoard,
          }.contains(lead.source) &&
          const {
            null,
            Relationship.publicPost,
            Relationship.notSure,
          }.contains(lead.relationship) &&
          wordCount(lead.captured) < 30 &&
          lead.budget == null &&
          lead.skills.isEmpty,
  };

  static bool _breaks(
    DealBreaker breaker,
    LeadFacts lead,
    ScoringRules rules,
    int? b,
    int? m,
    int? daysLeft,
    String words,
  ) => switch (breaker) {
    DealBreaker.belowMinimum => b != null && m != null && b < m,
    DealBreaker.hourlyWork => lead.budget?.kind == BudgetKind.hourly,
    DealBreaker.fixedWork => lead.budget?.kind == BudgetKind.fixed,
    DealBreaker.paymentNotVerified => lead.client.paymentVerified == false,
    DealBreaker.blockedKeyword => rules.blocked.any(
      (word) => containsWord(words, word),
    ),
    DealBreaker.country => rules.countries.contains(lead.clientCountry),
    DealBreaker.freeWork => lead.flags.containsKey(TextFlag.freeWork),
    DealBreaker.deadlinePassed => daysLeft != null && daysLeft < 0,
  };

  static final _word = RegExp(r'[\p{L}\p{N}]+', unicode: true);

  static int wordCount(String text) =>
      text.split(RegExp(r'\s+')).where(_word.hasMatch).length;

  /// Whether [word], which may be a phrase, stands in [text] as a whole.
  static bool containsWord(String text, String word) {
    final clean = word.trim();
    if (clean.isEmpty) return false;
    return RegExp(
      '(?<![\\p{L}\\p{N}])${escapeWord(clean)}(?![\\p{L}\\p{N}])',
      unicode: true,
      caseSensitive: false,
    ).hasMatch(text);
  }
}
