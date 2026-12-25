import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lead_engine/lead_engine.dart';
import 'package:tapish/features/my_leads/data/my_leads.dart';
import 'package:tapish/features/my_leads/domain/my_lead.dart';
import 'package:tapish/features/workspace/domain/my_workspace.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';

/// What a score is worked out with, besides the lead.
@immutable
class ScoreBasis {
  const ScoreBasis(this.rules, this.skills);

  factory ScoreBasis.of(MyWorkspace? workspace) => workspace == null
      ? const ScoreBasis(ScoringRules(currency: 'USD'), [])
      : ScoreBasis(workspace.scoringRules, [
          for (final skill in workspace.all(FactKind.skill)) skill.name,
        ]);

  final ScoringRules rules;
  final List<String> skills;

  LeadScore score(MyLead lead, {DateTime? now}) {
    final time = now ?? DateTime.now();
    return Scoring.score(
      lead.facts,
      rules,
      now: time,
      today: DateTime(time.year, time.month, time.day),
      mySkills: skills,
    );
  }
}

/// The rules of the workspace and the skills of the profile.
final Provider<ScoreBasis> scoreBasisProvider = Provider<ScoreBasis>(
  (ref) => ScoreBasis.of(ref.watch(myWorkspaceProvider).value),
);

/// Scores that were worked out with the present rules.
final Provider<Map<String, (MyLead, DateTime, LeadScore)>> _keptProvider =
    Provider.autoDispose((ref) {
      ref.watch(scoreBasisProvider);
      return {};
    });

/// The score of every lead, by its id. A lead that did not change keeps its
/// score for up to an hour, so that an edit of one does not score them all.
final Provider<Map<String, LeadScore>> scoresProvider =
    Provider.autoDispose<Map<String, LeadScore>>((ref) {
      final basis = ref.watch(scoreBasisProvider);
      final kept = ref.watch(_keptProvider);
      final now = DateTime.now();
      final leads = ref.watch(myLeadsProvider).value ?? const [];
      final fresh = {
        for (final lead in leads)
          lead.id: switch (kept[lead.id]) {
            final held?
                when held.$1.sameAs(lead) &&
                    now.difference(held.$2).inMinutes < 60 =>
              held,
            _ => (lead, now, basis.score(lead, now: now)),
          },
      };
      kept
        ..clear()
        ..addAll(fresh);
      return {
        for (final MapEntry(:key, value: (_, _, score)) in fresh.entries)
          key: score,
      };
    });
