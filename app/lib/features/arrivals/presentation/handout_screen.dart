import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/features/arrivals/data/my_ways.dart';
import 'package:tapish/features/arrivals/domain/ways.dart';
import 'package:tapish/features/arrivals/presentation/arrival_words.dart';
import 'package:tapish/features/billing/domain/billing.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/presentation/managers_only.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// LEAD-09: who gets the leads that arrive by themselves.
class HandoutScreen extends ConsumerWidget {
  const HandoutScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final people = ref.watch(teammatesProvider);
    return ManagersOnly(
      WayPage(
        title: s.waysHandout,
        text: s.handoutText,
        builder: (ways) {
          if (ways.plan != PlanName.team) return [PlanBanner(s.handoutPlan)];
          if (people.isEmpty) {
            return [
              Text(
                s.handoutAlone,
                style: TapishType.body.copyWith(color: context.colors.ink),
              ),
            ];
          }
          final now = ways.handout;
          final chosen = [
            for (final id in now.people)
              if (people.any((p) => p.id == id)) id,
          ];
          Future<void> set(HandoutMode mode, List<String> who) => tryWay(
            context,
            ref.read(waysProvider.notifier).handout(mode, who),
          );
          return [
            for (final (mode, label) in [
              (HandoutMode.nobody, s.handoutNobody),
              (HandoutMode.one, s.handoutOne),
              (HandoutMode.turns, s.handoutTurns),
            ])
              TapishCheck(
                kind: CheckKind.radio,
                label: label,
                value: now.mode == mode,
                onChanged: (_) => set(mode, switch (mode) {
                  HandoutMode.nobody => const [],
                  HandoutMode.one => [chosen.firstOrNull ?? people.first.id],
                  HandoutMode.turns => [for (final p in people) p.id],
                }),
              ),
            if (now.mode != HandoutMode.nobody)
              SettingsSection(
                title: s.handoutWho,
                children: [
                  for (final person in people)
                    TapishCheck(
                      kind: now.mode == HandoutMode.one
                          ? CheckKind.radio
                          : CheckKind.checkbox,
                      label: person.name,
                      value: chosen.contains(person.id),
                      onChanged: (on) {
                        final who = now.mode == HandoutMode.one
                            ? [person.id]
                            : [
                                for (final id in chosen)
                                  if (id != person.id) id,
                                if (on) person.id,
                              ];
                        if (who.isNotEmpty) unawaited(set(now.mode, who));
                      },
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}
