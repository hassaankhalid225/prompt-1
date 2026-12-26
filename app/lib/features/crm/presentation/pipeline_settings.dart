import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/components/word_list.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/features/crm/domain/pipeline.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// PIPE-08, without added stages.
class PipelineSettings extends ConsumerWidget {
  const PipelineSettings({super.key});

  static int? _between(String text, int least, int most) {
    final n = RegExp(r'^\d{1,3}$').hasMatch(text) ? int.parse(text) : null;
    return n == null || n < least || n > most ? null : n;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    final change = ref.read(myWorkspaceProvider.notifier);
    return SettingsPage(
      title: s.pipelineSettings,
      children: [
        if (!online)
          TapishBanner(title: s.needsConnection, kind: BannerKind.offline),
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  s.chancesTitle,
                  style: TapishType.heading.copyWith(color: c.ink),
                ),
              ),
              Text(
                s.chancesText,
                style: TapishType.bodySm.copyWith(color: c.ink2),
              ),
            ],
          ),
          for (final stage in LeadStage.values)
            if (stage.isOpen)
              SavingField(
                key: ValueKey(stage),
                label: stage.word(s),
                initial: '${workspace.stageChances[stage.name] ?? ''}',
                enabled: online,
                longest: 3,
                keyboard: TextInputType.number,
                check: (text) =>
                    _between(text, 0, 100) == null ? s.chanceWrong : null,
                save: (text) => change.setChance(
                  stage.name,
                  text.isEmpty ? null : int.parse(text),
                ),
              ),
          SavingField(
            label: s.quietField,
            initial: '${workspace.quietDays}',
            enabled: online,
            longest: 2,
            keyboard: TextInputType.number,
            check: (text) =>
                _between(text, 1, 60) == null ? s.quietWrong : null,
            // Empty goes back to a week.
            save: (text) => change.setWorkspace({
              'quiet_days': text.isEmpty ? 7 : int.parse(text),
            }),
          ),
          WordList(
            title: s.ownReasons,
            addLabel: s.addReason,
            words: workspace.lostReasons,
            most: 7,
            onChanged: online
                ? (reasons) => saveTap(
                    context,
                    change.setWorkspace({'lost_reasons': reasons}),
                  )
                : null,
          ),
        ],
      ],
    );
  }
}
