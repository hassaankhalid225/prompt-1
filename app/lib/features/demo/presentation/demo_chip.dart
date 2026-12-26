import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/status.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/studio/data/demo_studio.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// DEMO-02: always on screen in the demo, always with its word.
class DemoChip extends StatelessWidget {
  const DemoChip({super.key});

  @override
  Widget build(BuildContext context) => WordChip(
    text: Strings.of(context).demo,
    spoken: Strings.of(context).demoSpoken,
    icon: TapishIcons.info,
    onPressed: () => showTapishDialog<void>(context, (_) => const _DemoMenu()),
  );
}

class _DemoMenu extends ConsumerWidget {
  const _DemoMenu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final settings = ref.read(demoSettingsProvider.notifier);
    return TapishDialog(
      title: s.demo,
      text: s.demoMenuText,
      actions: [
        TapishButton(
          label: s.goBack,
          kind: ButtonKind.secondary,
          onPressed: () => Navigator.pop(context),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.theme, style: TapishType.label.copyWith(color: c.ink)),
          TapishSegmented<ThemeMode>(
            options: {
              ThemeMode.system: s.themeSystem,
              ThemeMode.light: s.themeLight,
              ThemeMode.dark: s.themeDark,
            },
            value: ref.watch(demoSettingsProvider).theme,
            onChanged: settings.setTheme,
          ),
          const SizedBox(height: TapishSpace.s3),
          MenuRow(
            label: s.demoReset,
            icon: TapishIcons.retry,
            onPressed: () => _confirmReset(context, ref, settings),
          ),
          MenuRow(
            label: s.demoLeave,
            icon: TapishIcons.arrowStart,
            onPressed: () {
              final router = GoRouter.of(context);
              Navigator.pop(context);
              router.go(Routes.welcome);
            },
          ),
        ],
      ),
    );
  }

  /// DEMO-06.
  Future<void> _confirmReset(
    BuildContext context,
    WidgetRef ref,
    DemoSettingsNotifier settings,
  ) async {
    final s = Strings.of(context);
    final yes = await showTapishDialog<bool>(
      context,
      (context) => TapishDialog(
        title: s.demoReset,
        text: s.demoResetText,
        actions: [
          TapishButton(
            label: s.cancel,
            kind: ButtonKind.ghost,
            onPressed: () => Navigator.pop(context, false),
          ),
          TapishButton(
            label: s.demoReset,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ),
    );
    if (!(yes ?? false)) return;
    await settings.reset();
    ref.read(demoStudioProvider.notifier).reset();
    if (!context.mounted) return;
    showTapishSnack(context, s.demoResetDone);
    Navigator.pop(context);
  }
}
