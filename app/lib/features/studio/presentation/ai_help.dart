import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/format/formats.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/core/sync/domain/sync_server.dart';
import 'package:tapish/features/onboarding/presentation/about_you_screen.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/studio/data/my_studio.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// The version of the words in [askForAi] that a person accepted.
const _noticeVersion = 1;

/// AI-01. Asks once before the first request, and says whether AI help is on.
Future<bool> askForAi(BuildContext context, WidgetRef ref) async {
  final workspace = ref.read(myWorkspaceProvider).value;
  if (workspace == null) return false;
  if (workspace.aiHelp) return true;
  final s = Strings.of(context);
  final yes = await showTapishDialog<bool>(
    context,
    (context) => TapishDialog(
      title: s.aiAskTitle,
      text: s.aiAskText,
      actions: [
        TapishButton(
          label: s.aiSeeWhat,
          kind: ButtonKind.ghost,
          onPressed: () {
            final router = GoRouter.of(context);
            Navigator.pop(context, false);
            router.go(Routes.ai);
          },
        ),
        TapishButton(
          label: s.notNow,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context, false),
        ),
        TapishButton(
          label: s.aiTurnOn,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ),
  );
  if (!(yes ?? false) || !context.mounted) return false;
  try {
    await _setMine(ref, on: true);
    if (!(ref.read(myWorkspaceProvider).value?.aiHelpHere ?? true)) {
      await ref.read(myWorkspaceProvider.notifier).setWorkspace({
        'ai_help': true,
      });
    }
    return true;
  } on SyncFailure {
    if (context.mounted) showTapishSnack(context, s.notSaved);
    return false;
  }
}

Future<void> _setMine(WidgetRef ref, {required bool on}) => ref
    .read(myWorkspaceProvider.notifier)
    .setPerson({'ai_help': on, if (on) 'ai_notice_version': _noticeVersion});

/// AI-02.
class AiSettings extends ConsumerWidget {
  const AiSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final f = Formats.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    final use = ref.watch(aiStateProvider);
    if (workspace == null) {
      return SettingsPage(
        title: s.aiSettings,
        children: [ListSkeleton(label: s.startLoading)],
      );
    }
    final ai = use.value;
    Widget list(String title, List<String> lines) => SettingsSection(
      title: title,
      children: [
        for (final line in lines)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TapishSpace.s2,
            children: [
              Text('·', style: TapishType.body.copyWith(color: c.ink3)),
              Expanded(
                child: Text(
                  line,
                  style: TapishType.body.copyWith(color: c.ink2),
                ),
              ),
            ],
          ),
      ],
    );
    return SettingsPage(
      title: s.aiSettings,
      text: s.aiSettingsText,
      children: [
        if (ai?.sample ?? false)
          TapishBanner(title: s.aiTestMode, text: s.aiTestModeText),
        TapishCheck(
          kind: CheckKind.toggle,
          label: s.aiForMe,
          value: workspace.aiHelpMine ?? false,
          onChanged: online
              ? (on) => on && workspace.aiHelpMine != true
                    ? askForAi(context, ref)
                    : saveTap(context, _setMine(ref, on: on))
              : null,
        ),
        TapishCheck(
          kind: CheckKind.toggle,
          label: s.aiForWorkspace,
          value: workspace.aiHelpHere,
          onChanged: online
              ? (on) => saveTap(
                  context,
                  ref.read(myWorkspaceProvider.notifier).setWorkspace({
                    'ai_help': on,
                  }),
                )
              : null,
        ),
        SettingsSection(
          title: s.aiThisMonth,
          text: ai == null ? null : s.aiResets(f.day(ai.resets.toLocal())),
          children: [
            if (!online)
              Text(s.aiOffline, style: TapishType.body.copyWith(color: c.ink2))
            else if (use.hasError)
              TapishBanner(
                kind: BannerKind.error,
                title: s.aiUseFailed,
                action: TapishButton(
                  label: s.tryAgain,
                  kind: ButtonKind.secondary,
                  onPressed: () => ref.invalidate(aiStateProvider),
                ),
              )
            else if (ai == null)
              ListSkeleton(label: s.startLoading, rows: 2)
            else
              for (final (name, kind) in [
                (s.meterDrafts, 'drafts'),
                (s.meterReadings, 'readings'),
              ])
                _Meter(name, ai.used[kind] ?? 0, ai.limits[kind] ?? 0),
          ],
        ),
        list(s.aiSent, [
          s.aiSentLead,
          s.aiSentProfile,
          s.aiSentSample,
          s.aiSentAsk,
        ]),
        list(s.aiNeverSent, [
          s.aiNeverContact,
          s.aiNeverPrivate,
          s.aiNeverPayment,
        ]),
        Text(s.aiMissed, style: TapishType.bodySm.copyWith(color: c.ink2)),
        Text(s.aiMaker, style: TapishType.bodySm.copyWith(color: c.ink2)),
      ],
    );
  }
}

class _Meter extends StatelessWidget {
  const _Meter(this.name, this.used, this.most);

  final String name;
  final int used;
  final int most;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final f = Formats.of(context);
    final share = most == 0 ? 0.0 : (used / most).clamp(0.0, 1.0);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TapishSpace.s1h,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: TapishType.body.copyWith(color: c.ink),
                ),
              ),
              Text(
                Strings.of(context).usedOf(f.integer(used), f.integer(most)),
                style: TapishType.label.copyWith(color: c.ink2),
              ),
            ],
          ),
          Container(
            height: TapishSpace.s1h,
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: c.bg2,
              border: Border.all(color: c.rule),
              borderRadius: BorderRadius.circular(TapishRadius.xs),
            ),
            child: FractionallySizedBox(
              widthFactor: share,
              child: ColoredBox(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}
