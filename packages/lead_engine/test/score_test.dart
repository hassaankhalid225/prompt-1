import 'dart:convert';
import 'dart:io';

import 'package:lead_engine/lead_engine.dart';
import 'package:test/test.dart';

final _now = DateTime.utc(2027, 1, 10, 12);
final _today = DateTime.utc(2027, 1, 10);

int? _convert(int minor, String from, String to) {
  // In twentieths of a dollar, so that no fraction is needed.
  const rates = {'USD': 20, 'EUR': 22, 'GBP': 25};
  if (from == to) return minor;
  final a = rates[from];
  final b = rates[to];
  return a == null || b == null ? null : minor * a ~/ b;
}

LeadFacts _lead(Map<String, Object?> json) {
  final budget = json['budget'] as Map<String, Object?>?;
  final client = json['client']! as Map<String, Object?>;
  final hours = json['posted_hours'] as int?;
  final deadline = json['deadline'] as String?;
  return LeadFacts(
    title: json['title']! as String,
    source: LeadSource.values.byName(json['source']! as String),
    captured: json['text']! as String,
    budget: budget == null
        ? null
        : Budget(
            budget['minor']! as int,
            budget['currency']! as String,
            maxMinor: budget['max'] as int?,
            kind: BudgetKind.values.asNameMap()[budget['kind']],
          ),
    budgetConfirmed: json['confirmed']! as bool,
    skills: (json['skills']! as List<Object?>).cast(),
    client: ClientSignals.fromJson({
      ...client,
      if (client['spent'] != null) 'spent_currency': 'USD',
    }),
    clientCountry: json['country'] as String?,
    linkedClient: LinkedClient.values.byName(json['linked']! as String),
    relationship: Relationship.values.asNameMap()[json['relationship']],
    postedAt: hours == null ? null : _now.subtract(Duration(hours: hours)),
    deadline: deadline == null ? null : DateTime.parse(deadline),
    timelineStated: json['timeline']! as bool,
    deliverablesStated: json['deliverables'] as bool?,
    marketplace: json['marketplace'] as String?,
    flags: {
      for (final flag in (json['flags']! as List<Object?>).cast<String>())
        TextFlag.values.byName(flag): 'the words',
    },
    cleared: (json['cleared']! as List<Object?>).cast<String>().toSet(),
  );
}

void main() {
  final cases = (jsonDecode(
    File('test/score_cases.json').readAsStringSync(),
  ) as List<Object?>).cast<Map<String, Object?>>();

  test('agrees with the second implementation on every case', () {
    expect(cases.length, greaterThanOrEqualTo(200));
    for (final (i, data) in cases.indexed) {
      final expected = data['expected']! as Map<String, Object?>;
      final result = Scoring.score(
        _lead(data['lead']! as Map<String, Object?>),
        ScoringRules.fromJson(data['rules']! as Map<String, Object?>),
        now: _now,
        today: _today,
        mySkills: (data['mySkills']! as List<Object?>).cast(),
        typicalValue: data['typical'] as int?,
        convert: _convert,
      );
      expect(
        [for (final p in result.parts) p.fit],
        expected['fits'],
        reason: 'fits of case $i',
      );
      expect(
        [for (final p in result.parts) p.points],
        expected['points'],
        reason: 'points of case $i',
      );
      expect(
        [for (final f in result.flags) f.name],
        expected['flags'],
        reason: 'flags of case $i',
      );
      expect(
        [for (final b in result.breakers) b.name],
        expected['breakers'],
        reason: 'case $i',
      );
      expect(result.score, expected['score'], reason: 'score of case $i');
      expect(result.partsTotal - result.flagsTotal, result.beforeCap);
    }
  });

  group('the worked example', () {
    const rules = ScoringRules(
      currency: 'USD',
      minimumFixed: 100000,
      preferred: ['mobile app'],
    );
    LeadFacts lead({
      bool confirmed = true,
      Map<TextFlag, String> flags = const {},
    }) => LeadFacts(
      title: 'A mobile app',
      source: LeadSource.pasted,
      captured: List.filled(140, 'word').join(' '),
      budget: const Budget(150000, 'USD', kind: BudgetKind.fixed),
      budgetConfirmed: confirmed,
      skills: const ['Flutter', 'Firebase', 'REST API', 'Figma'],
      client: const ClientSignals(
        paymentVerified: true,
        hires: 12,
        spent: Budget(800000, 'USD'),
        ratingTenths: 49,
        applicants: 5,
      ),
      deliverablesStated: true,
      postedAt: _now.subtract(const Duration(hours: 5)),
      relationship: Relationship.publicPost,
      flags: flags,
    );
    LeadScore score(LeadFacts lead, [ScoringRules used = rules]) =>
        Scoring.score(
          lead,
          used,
          now: _now,
          today: _today,
          mySkills: const ['Flutter', 'Firebase', 'rest-api'],
          typicalValue: 120000,
        );

    test('is 79, and 59 with a request for free work', () {
      final result = score(lead());
      expect([for (final p in result.parts) p.points], [20, 21, 19, 8, 8, 3]);
      expect(result.score, 79);
      expect(result.missing, ['Figma']);
      expect(result.top.part!.part, ScorePart.skills);
      expect(
        [for (final loss in result.holdingBack) (loss.part!.part, loss.points)],
        [
          (ScorePart.relationship, 7),
          (ScorePart.budget, 5),
          (ScorePart.skills, 4),
        ],
      );
      final free = score(lead(flags: {TextFlag.freeWork: 'an unpaid test'}));
      expect(free.score, 59);
      expect(free.top.flag, RedFlag.freeWork);
      final capped = score(
        lead(flags: {TextFlag.freeWork: 'an unpaid test'}),
        rules.copyWith(dealBreakers: {DealBreaker.freeWork}),
      );
      expect(
        (capped.score, capped.capped, capped.holdingBack.first.points),
        (20, true, 39),
      );
    });

    test("counts a stranger's number for no more than the usual value", () {
      final result = score(lead(confirmed: false));
      expect((result.score, result.countedAs), (76, 120000));
      expect(result.parts.first.reason, Reason.budgetNotConfirmed);
    });
  });

  test('a slider shares what is left in proportion', () {
    const start = ScoringRules.usualWeights;
    expect(ScoringRules.move(start, 0, 40), [40, 20, 16, 8, 8, 8]);
    expect(ScoringRules.move(start, 0, 30), [30, 24, 19, 9, 9, 9]);
    expect(ScoringRules.move(start, 0, 90, locked: {1}), [75, 25, 0, 0, 0, 0]);
    expect(ScoringRules.move([100, 0, 0, 0, 0, 0], 0, 50), [
      50,
      10,
      10,
      10,
      10,
      10,
    ]);
    expect(ScoringRules.move(start, 0, 30, locked: {1, 2, 3, 4, 5}), isNull);
  });

  test('rules survive storage, and what is missing is the usual', () {
    final rules = const ScoringRules(currency: 'EUR').copyWith(
      weights: [40, 20, 16, 8, 8, 8],
      minimumFixed: () => 50000,
      blocked: ['casino'],
      flagsOff: {RedFlag.littleDetail},
      dealBreakers: {DealBreaker.hourlyWork},
    );
    expect(ScoringRules.fromJson(rules.toJson()).toJson(), rules.toJson());
    expect(
      ScoringRules.fromJson(const {'currency': 'EUR'}).toJson(),
      const ScoringRules(currency: 'EUR').toJson(),
    );
  });
}
