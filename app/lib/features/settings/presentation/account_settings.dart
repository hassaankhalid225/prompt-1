import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tapish/core/design/components/controls.dart';
import 'package:tapish/core/design/components/surfaces.dart';
import 'package:tapish/core/design/theme.dart';
import 'package:tapish/core/network/online.dart';
import 'package:tapish/core/router/router.dart';
import 'package:tapish/features/auth/presentation/auth_controller.dart';
import 'package:tapish/features/onboarding/presentation/saving_field.dart';
import 'package:tapish/features/settings/presentation/settings_page.dart';
import 'package:tapish/features/workspace/presentation/workspace_controller.dart';
import 'package:tapish/l10n/gen/app_localizations.dart';

/// SET-02: the person, not the workspace.
class AccountSettings extends ConsumerWidget {
  const AccountSettings({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = Strings.of(context);
    final c = context.colors;
    final workspace = ref.watch(myWorkspaceProvider).value;
    final online = ref.watch(onlineProvider).value ?? true;
    return SettingsPage(
      title: s.account,
      children: [
        if (!online)
          TapishBanner(title: s.needsConnection, kind: BannerKind.offline),
        if (workspace == null)
          ListSkeleton(label: s.startLoading)
        else
          SavingField(
            label: s.yourName,
            help: s.nameHelp,
            initial: workspace.accountName,
            enabled: online,
            keyboard: TextInputType.name,
            save: ref.read(myWorkspaceProvider.notifier).setAccountName,
          ),
        SettingsSection(
          title: s.email,
          children: [
            Text(
              ref.watch(accountProvider)?.email ?? '',
              style: TapishType.body.copyWith(color: c.ink),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TapishButton(
                label: s.changeEmail,
                kind: ButtonKind.secondary,
                onPressed: () => context.go(Routes.changeEmail),
              ),
            ),
          ],
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TapishButton(
            label: s.deleteAccount,
            kind: ButtonKind.ghost,
            onPressed: () => context.go(Routes.data),
          ),
        ),
      ],
    );
  }
}
