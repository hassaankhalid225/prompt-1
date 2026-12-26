import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/choice.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/team/data/my_team.dart';
import 'package:tapish/features/team/domain/team.dart';
import 'package:tapish/features/team/presentation/team_words.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// Who a lead or a task belongs to. Nothing for someone who works alone.
class AssignField extends ConsumerWidget {
  const AssignField({required this.value, required this.onPicked, super.key});

  final String? value;

  /// Null in it is nobody.
  final ValueChanged<String?>? onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final people = ref.watch(teammatesProvider);
    if (people.isEmpty) return const SizedBox.shrink();
    final gone = people.any((p) => p.id == value)
        ? null
        : assignedName(s, ref.watch(teamProvider).value, value);
    return ChoiceField<String>(
      label: s.assignTo,
      value: value ?? '',
      options: {
        '': s.teamNobody,
        for (final p in people) p.id: personName(s, p),
        value ?? '': ?gone,
      },
      onPicked: onPicked == null
          ? null
          : (id) => onPicked!(id.isEmpty ? null : id),
    );
  }
}

/// "Mine" or "Everyone", for lists of a team.
class MineSwitch extends ConsumerWidget {
  const MineSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    if (ref.watch(teammatesProvider).isEmpty) return const SizedBox.shrink();
    return TapishSegmented<bool>(
      options: {true: s.mineOnly, false: s.everyone},
      value: ref.watch(onlyMineProvider),
      onChanged: (on) => ref.read(onlyMineProvider.notifier).set(on: on),
    );
  }
}

/// ONB-06: greets a person who has just joined.
class WelcomeCard extends ConsumerStatefulWidget {
  const WelcomeCard({super.key});

  @override
  ConsumerState<WelcomeCard> createState() => _WelcomeCardState();
}

class _WelcomeCardState extends ConsumerState<WelcomeCard> {
  /// The field stays once it was used.
  bool _asked = false;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context);
    final c = context.colors;
    final team = ref.watch(teamProvider).value;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final by = team?.welcomeBy;
    if (by == null || workspace == null) return const SizedBox.shrink();
    final online = ref.watch(onlineProvider).value ?? true;
    Text line(String text) =>
        Text(text, style: TapishType.body.copyWith(color: c.ink2));
    return Padding(
      padding: const EdgeInsets.only(bottom: TapishSpace.s4),
      child: TapishCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: TapishSpace.s2,
          children: [
            Semantics(
              header: true,
              child: Text(
                s.welcomeTo(workspace.name),
                style: TapishType.heading.copyWith(color: c.ink),
              ),
            ),
            line(s.welcomeAdded(by, team!.role.word(s))),
            line(
              team.role == MemberRole.admin ? s.welcomeAdmin : s.welcomeMember,
            ),
            if (workspace.accountName.isEmpty || _asked)
              SavingField(
                label: s.yourName,
                initial: workspace.accountName,
                enabled: online,
                keyboard: TextInputType.name,
                save: (name) {
                  _asked = true;
                  return ref
                      .read(myWorkspaceProvider.notifier)
                      .setAccountName(name);
                },
              ),
            TapishButton(
              label: s.gotIt,
              onPressed: online
                  ? () async {
                      final server = ref.read(teamServerProvider);
                      final notifier = ref.read(teamProvider.notifier);
                      await server?.closeWelcome(workspace.id);
                      await notifier.refresh();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
