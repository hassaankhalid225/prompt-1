import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/leads/domain/lead.dart';

import '../helpers.dart';

void main() {
  final workspace = readWorkspace();
  const most = {
    ScorePart.budget: 25,
    ScorePart.skills: 25,
    ScorePart.client: 20,
    ScorePart.clarity: 10,
    ScorePart.timing: 10,
    ScorePart.relationship: 10,
  };

  test('every sample score is the sum it shows', () {
    expect(workspace.leads, hasLength(14));
    for (final lead in workspace.leads) {
      expect(lead.parts.map((p) => p.part), ScorePart.values);
      for (final p in lead.parts) {
        expect(p.points, inInclusiveRange(0, most[p.part]!));
      }
      final added = lead.parts.fold(0, (n, p) => n + p.points);
      final taken = lead.flags.fold(0, (n, f) => n + f.points);
      var total = max(0, added - taken);
      if (lead.capReason != null) total = min(20, total);
      expect(lead.score, total, reason: lead.title);
    }
  });

  test('a cleared flag takes nothing away', () {
    final cleared = [
      for (final l in workspace.leads)
        for (final f in l.flags)
          if (f.note != null) f.points,
    ];
    expect(cleared, [0]);
  });

  test('links between sample records exist', () {
    for (final a in workspace.activity) {
      expect(workspace.lead(a.leadId), isNotNull);
    }
    for (final l in workspace.leads) {
      if (l.duplicateOf case final id?) expect(workspace.lead(id), isNotNull);
    }
    expect(workspace.lead('99'), isNull);
  });

  test('bands start at 40, 60 and 80', () {
    expect([0, 39, 40, 59, 60, 79, 80, 100].map(HeatBand.of), [
      HeatBand.cold, HeatBand.cold, HeatBand.mild, HeatBand.mild, //
      HeatBand.warm, HeatBand.warm, HeatBand.hot, HeatBand.hot,
    ]);
  });

  test('search needs every word, ignores case and sorts by score', () {
    List<String> ids(String q, [HeatBand? b]) => [
      for (final l in filterLeads(workspace.leads, query: q, band: b)) l.id,
    ];
    expect(ids('').first, '12');
    expect(ids('FLUTTER clinic'), ['1']);
    expect(ids('amelia'), ['4', '11']);
    expect(ids('amelia', HeatBand.mild), ['11']);
    expect(ids('no such lead'), isEmpty);
  });
}
