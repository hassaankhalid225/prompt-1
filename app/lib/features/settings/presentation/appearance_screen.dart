import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/platform/app_keys.dart';
import 'package:tapish/features/demo/data/demo_providers.dart';
import 'package:tapish/features/search/presentation/keys_dialog.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-03. The choice stays on this device.
class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    return SettingsPage(
      title: s.appearance,
      children: [
        SettingsSection(
          title: s.theme,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishSegmented<ThemeMode>(
                options: {
                  ThemeMode.system: s.themeSystem,
                  ThemeMode.light: s.themeLight,
                  ThemeMode.dark: s.themeDark,
                },
                value: ref.watch(demoSettingsProvider).theme,
                onChanged: ref.read(demoSettingsProvider.notifier).setTheme,
              ),
            ),
          ],
        ),
        SettingsSection(
          title: s.textSize,
          text: kIsWeb ? s.textSizeWeb : s.textSizeDevice,
          children: [
            Text(
              s.textSizeSample,
              style: TapishType.body.copyWith(color: c.ink),
            ),
          ],
        ),
        SettingsSection(
          title: s.motion,
          text: s.motionText,
          children: const [],
        ),
        if (hasKeyboard)
          SettingsSection(
            title: s.keysTitle,
            children: [
              const SingleKeysSwitch(),
              TapishButton(
                label: s.keysAll,
                kind: ButtonKind.secondary,
                onPressed: () => showKeys(context),
              ),
            ],
          ),
      ],
    );
  }
}
